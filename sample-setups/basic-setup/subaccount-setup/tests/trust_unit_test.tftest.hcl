mock_provider "btp" {}
mock_provider "random" {}
mock_provider "null" {}

variables {
  globalaccount              = "test-globalaccount"
  business_unit              = "IT"
  costcenter                 = "1234"
  region                     = "EMEA"
  subaccount_region          = "eu10"
  stage                      = "Prod"
  subaccount_contacts        = ["admin@example.com"]
  custom_indentity_provider  = "example.accounts.ondemand.com"
  auto_create_shadow_users   = false
  provision_cf_environment   = false
  provision_kyma_environment = false
}

run "production_requires_existing_shadow_users" {
  command = plan

  assert {
    condition     = btp_subaccount.self.usage == "USED_FOR_PRODUCTION" && !btp_subaccount_trust_configuration.custom_idp.auto_create_shadow_users
    error_message = "Production must honor the choice to require existing shadow users."
  }
}

run "allow_explicit_automatic_onboarding" {
  command = plan

  variables {
    auto_create_shadow_users = true
  }

  assert {
    condition     = btp_subaccount_trust_configuration.custom_idp.auto_create_shadow_users
    error_message = "Automatic onboarding must be available when explicitly selected."
  }
}

run "reject_empty_tenant" {
  command = plan

  variables {
    custom_indentity_provider = ""
  }

  expect_failures = [var.custom_indentity_provider]
}

run "reject_padded_tenant" {
  command = plan

  variables {
    custom_indentity_provider = " example.accounts.ondemand.com "
  }

  expect_failures = [var.custom_indentity_provider]
}

run "reject_embedded_whitespace" {
  command = plan

  variables {
    custom_indentity_provider = "example.accounts\u00a0.ondemand.com"
  }

  expect_failures = [var.custom_indentity_provider]
}

run "reject_control_character" {
  command = plan

  variables {
    custom_indentity_provider = "example.accounts.ondemand.com\n"
  }

  expect_failures = [var.custom_indentity_provider]
}

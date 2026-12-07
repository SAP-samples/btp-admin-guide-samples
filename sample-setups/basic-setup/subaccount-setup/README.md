# Setup of a Subaccount

## Assumptions

- We assume a basic setup of a subaccount is executed by your organization's SAP BTP administrator team, Platform Engineering Team, or Center of Expertise. For details, see [Building Teams](https://help.sap.com/docs/btp/btp-admin-guide/building-teams?locale=en-US&version=Cloud#platform-engineering-team-center-of-excellence).
- We assume that the responsibility of the Platform Engineering Team is restricted to a basic setup of a subaccount, excluding creation of app subscriptions or service instances.

## Design Decisions

To keep the Terraform state files clearly separated, the setup is done per subaccount, that is, per development stage.

## Subaccount Setup

Before running this sample, read [State Storage and Team Use](../../README.md#state-storage-and-team-use). Terraform uses local state by default; configure a protected remote backend before shared or production use.

The setup of the subaccount comprises the following steps:

1. The setup of a subaccount following the naming conventions and labeling strategy of your company.
2. The trust configuration to a custom IdP is configured by default.
3. Depending on the development stage, default entitlements are added. In addition, the requesting team can add project-specific entitlements ("à la carte entitlements").
4. Optionally, a Cloud Foundry Environment is created.

### Naming Conventions and Labels

The naming conventions and labels are centralized in the module [sap-btp-naming-conventions-subaccount](../../modules/sap-btp-naming-conventions-subaccount/README.md). The input variables (see [variables.tf](./variables.tf)) define the names and labels.

For contact visibility, updates, removal, and retention, see [Operational Contact Labels](../../README.md#operational-contact-labels).

### Validations for Geographies and SAP BTP Regions

You can include the geographical region in your naming conventions. To ensure that this region fits to the subaccount region, the [variables.tf](./variables.tf) file validates if the region of the subaccount is part of the geographical region. The geographical regions are defined as local variables in the [main.tf](main.tf) file.

### Custom Identity Provider Trust

This sample establishes trust with the Identity Authentication tenant specified by `custom_indentity_provider` for every stage, including `Prod`. The existing variable spelling is retained for compatibility. The platform team must approve the tenant and control this value through protected configuration or an independently enforced policy when project teams supply other inputs to a privileged Terraform apply.

Set the required Boolean input `auto_create_shadow_users` explicitly:

- `false`: Users must already have a shadow user before they can log in through this trust. Arrange shadow-user provisioning before onboarding users.
- `true`: Shadow users can be created on login, subject to the IdP's authentication and access policies. Choose this only when automatic onboarding is intended.

For example, to require pre-provisioned shadow users:

```hcl
auto_create_shadow_users = false
```

Existing callers must supply this new input. Setting it to `true` preserves the previous behavior; setting it to `false` prevents automatic creation of new shadow users and does not remove existing users or their role assignments.

The sample keeps `available_for_user_logon = true` so users can select the corporate IdP during login. Setting this attribute to `false` only hides that login option; applications can still select the trust using its origin key. It is not a switch to disable authentication through the trust.

Shadow-user creation enables authentication, not authorization: it does not itself grant application roles or administrative privileges. Review IdP access policies and role assignments separately before using the sample in production.

The tenant input rejects null, empty values, whitespace, and control characters. These checks catch input mistakes; they do not verify tenant ownership or organizational approval. The SAP BTP API validates the tenant when establishing trust. See the [trust resource documentation](https://registry.terraform.io/providers/SAP/btp/latest/docs/resources/subaccount_trust_configuration) for the provider's behavior.

### Setup of Entitlements

The setup of entitlements is split into two files:

- The default entitlements that are defined per development stage and sourced from the module (see [SAP BTP - Default Subaccount Entitlements](../../modules/sap-btp-subaccount-default-entitlements/README.md)).
- Optional additional entitlements, depending on project-specific requirements. These entitlements are defined in the [variables.tf](./variables.tf) file

The configuration merges the two files and adds the entitlements to the subaccount.

For easier provisioning of entitlements, we use the Terraform community module [SAP BTP Entitlements Management with Terraform Module: sap-btp-entitlements](https://registry.terraform.io/modules/aydin-ozcan/sap-btp-entitlements/btp/latest).

### Setup of SAP BTP, Cloud Foundry Runtime

The setup of a Cloud Foundry runtime is optional. The caller can decide if a Cloud Foundry runtime is required or not, for example, when setting up a shared subaccount. The Boolean variable is `provision_cf_environment` in the [variables.tf](./variables.tf) file.

The setup is configured in the corresponding module [`sap-btp-environment/cloudfoundry`](../../modules/sap-btp-environment/cloudfoundry/README.md).

### Setup of SAP BTP, Kyma Runtime

The setup of a Kyma runtime is optional. The caller can decide if a Kyma runtime is required or not, for example, when setting up a shared subaccount. The Boolean variable is `provision_kyma_environment` in the [variables.tf](./variables.tf) file.

If the Kyma runtime is requested, provide at least one approved identity-provider username in `kyma_administrators` in [variables.tf](./variables.tf). Omitted or `null` values are treated as an empty list, which is accepted only when Kyma provisioning is disabled. The Kyma module rejects null, empty, whitespace-containing, or control-character-containing usernames.

Every listed identity receives cluster-administrator privileges. These input checks do not verify that an account exists or is approved. In delegated `.tfvars` workflows, the platform team must control this list through protected configuration or an independently enforced policy; do not let project teams choose administrators for an apply performed with privileged credentials. See the module's [administrator guidance](../../modules/sap-btp-environment/kyma/README.md#cluster-administrators).

The setup is configured in the corresponding module [`sap-btp-environment/kyma`](../../modules/sap-btp-environment/kyma/README.md).

### Output

The output defined in the [outputs.tf](./outputs.tf) file returns the main information relevant for the development team, such as:

- A link to the subaccount
- If a Cloud Foundry runtime is created, the ID of the Cloud Foundry org
- If a Cloud Foundry runtime is created, the API endpoint of the Cloud Foundry environment
- If a Kyma runtime is created, the URL to the Kyma dashboard
- If a Kyma runtime is created, the URL to the Kubeconfig file for the Kyma runtime

## SAP BTP Administrator's Guide - References

- [Setting Up Your Account Model](https://help.sap.com/docs/btp/btp-admin-guide/setting-up-your-account-model)
- [Naming and Directory Templates](https://help.sap.com/docs/btp/btp-admin-guide/naming-directory-templates)
- [Setting Up Authentication](https://help.sap.com/docs/btp/btp-admin-guide/setting-up-authentication)
- [Cloud Foundry, Kyma, or Both?](https://help.sap.com/docs/btp/btp-admin-guide/cloudfoundry-kyma-or-both)

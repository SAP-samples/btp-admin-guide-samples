variable "subaccount_id" {
  type        = string
  description = "ID of the subaccount where the Kyma runtime is created."
}

variable "instance_name" {
  type        = string
  description = "Name of the Kyma runtime instance."

  validation {
    condition     = can(regex("^[a-zA-Z0-9_\\-\\.]{1,32}$", var.instance_name))
    error_message = "Please provide a valid instance name (^[a-zA-Z0-9_\\-\\.]{1,32})."
  }
}

variable "plan_name" {
  type        = string
  description = <<-EOT
     Desired service plan for the Kyma runtime instance.
     If not provided it will be set to the default value of the region.
     EOT
  default     = null
}

variable "kyma_administrators" {
  description = "Approved identity-provider usernames to be assigned as cluster administrators. Provide at least one username without whitespace or control characters."
  type        = list(string)
  default     = []
  nullable    = false

  validation {
    condition     = length(var.kyma_administrators) > 0
    error_message = "Provide at least one approved Kyma cluster administrator."
  }

  validation {
    condition = alltrue([
      for administrator in var.kyma_administrators :
      can(regex("^[^\\s\\p{Z}\\p{Cc}]+$", administrator))
    ])
    error_message = "Kyma administrator usernames must be non-null, non-empty strings without whitespace or control characters."
  }
}

variable "oidc" {
  description = "Custom OpenID Connect IdP configuration to authenticate users in your Kyma runtime."
  type = object({
    # the HTTPS URL of the OpenID issuer
    issuer_url = string

    # the client ID for the OpenID client
    client_id = string

    #the name of a custom OpenID Connect claim for specifying user groups
    groups_claim = string

    # a non-empty set of supported asymmetric token-signing algorithms
    signing_algs = set(string)

    # null or empty uses the upstream default; "-" is rejected because it disables prefixing
    username_prefix = string

    # the name of a custom OpenID Connect claim for specifying a username
    username_claim = string
  })
  default = null

  validation {
    condition     = var.oidc == null ? true : can(regex("^https://[^/\\s?#@]+(/[^\\s?#]*)?$", var.oidc.issuer_url))
    error_message = "OIDC issuer_url must be an HTTPS URL with a non-empty host and no credentials, whitespace, query, or fragment."
  }

  validation {
    condition = var.oidc == null ? true : try(
      length(var.oidc.signing_algs) > 0 && alltrue([
        for algorithm in var.oidc.signing_algs :
        contains(["RS256", "RS384", "RS512", "ES256", "ES384", "ES512", "PS256", "PS384", "PS512"], algorithm)
      ]),
      false
    )
    error_message = "OIDC signing_algs must be a non-empty set containing only RS256, RS384, RS512, ES256, ES384, ES512, PS256, PS384, or PS512."
  }

  validation {
    condition     = var.oidc == null ? true : var.oidc.username_prefix != "-"
    error_message = "OIDC username_prefix must not be \"-\" because it disables issuer prefixing and can cause cross-IdP username collisions."
  }
}

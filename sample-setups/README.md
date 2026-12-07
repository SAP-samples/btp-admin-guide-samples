# Terraform Samples for SAP BTP Administrator's Guide

## Paradigms

We follow the paradigms of a simple and clear Terraform configuration as laid out in [Simple, Clear, Maintainable](https://rosesecurity.dev/2024/11/24/terraform-proverbs.html); especially:

- Clear is better than clever.
- Modules should be reusable, not rigid.
- Outputs are for sharing.
- Labels are free; use them liberally.
- Descriptions are for users.
- Use positive variable names to avoid double negatives.
- Name with underscores, not dashes.
- Using locals makes code descriptive and maintainable.

It's important to avoid a monolithic Terraform state (*"Terralith"*). Because of that, we don't provide a single Terraform configuration for a complete SAP BTP account. Instead, we split the setup in configurations that are provisioned and managed separately.

## Overview

The basic setup showcases the setup of directories and subaccounts as given in this overview:

![Overview Basic Setup](../assets/basic-setup-overview.png)

## Setup of Directories

The folder `basic-setup/directory-setup` contains the setup of directories as a structuring element for the subaccounts. For details, see [README.md](./basic-setup/directory-setup/README.md).

## Setup of Subaccounts

The folder `basic-setup/subaccount-setup` contains the setup of subaccounts. For details, see the [README.md](./basic-setup/subaccount-setup/README.md) file.

## State Storage and Team Use

The runnable samples do not select a backend, so Terraform uses its local backend by default. Backend selection and provisioning belong to the consuming organization and are configured in the root configuration, not in reusable modules.

Local Terraform state is a plaintext file. These samples can store account identifiers, contact-email labels, and environment URLs in state. Treat state, saved plans, and backups as sensitive data. `.gitignore` prevents ordinary accidental commits; it provides no encryption or access control. Marking a value `sensitive` redacts its display but does not encrypt or remove it from state.

The [local backend](https://developer.hashicorp.com/terraform/language/backend/local) locks the state file using operating-system APIs and creates local backups. This does not coordinate separate state copies on different machines or provide a managed recovery policy. For local evaluation, use an access-restricted working directory on an encrypted device and protect backups as well.

Before shared or production use:

- Configure an organization-approved remote backend with encryption at rest and in transit, restricted read/write access, supported and enabled state locking, and versioning or recoverable backups. Remote storage alone does not guarantee these controls; follow the selected backend's documentation.
- Give the directory setup and each subaccount/stage their own state key or workspace. All operators and CI jobs managing the same resources must use the same backend and state location. Keep locking enabled.
- Restrict state writes to trusted operators and automation. State influences planning and is not an authorization boundary; protect BTP credentials separately and review plans before applying.

Configure the backend before the first apply and run `terraform init`. If local state already exists, stop concurrent runs, make a protected backup, add the backend configuration, and run `terraform init -migrate-state`. Verify the migrated state and review the next plan before resuming operations. Handle remaining local state, plans, and backups according to your organization's retention policy.

See [backend configuration](https://developer.hashicorp.com/terraform/language/backend), [state locking](https://developer.hashicorp.com/terraform/language/state/locking), and [sensitive data in state](https://developer.hashicorp.com/terraform/language/state/sensitive-data).

### Operational Contact Labels

The `directory_contacts` and `subaccount_contacts` inputs identify the people or teams responsible for an account. Maintaining these labels through Terraform makes contact changes repeatable and reviewable, including removing outdated contacts without deleting the directory or subaccount.

- Use approved business contact addresses and prefer shared team addresses where suitable. Labels are account metadata visible according to SAP BTP permissions; only include information appropriate for that audience.
- Keep the contact lists current. To replace or remove an address, update the corresponding input, review the Terraform plan, and apply the change. Editing the input alone does not update BTP.
- Contact labels also persist in Terraform state. Apply the state protection guidance above and your organization's retention and deletion policy to input files, saved plans, state versions, backups, and any repository or log history containing contacts. Updating a label does not erase historical copies.
- Use reviewed configuration changes and deployment records for traceability. These do not capture every manual BTP change; configure and verify the relevant BTP and backend audit controls according to your organization's requirements.

## Provider Dependency Integrity

The runnable configurations in `basic-setup/directory-setup` and `basic-setup/subaccount-setup` include committed `.terraform.lock.hcl` files. Keep these files when copying a sample: they select exact provider versions and record package checksums for all providers used by the configuration, including those required by child modules. Normal initialization reuses these selections; version constraints alone do not provide checksum protection.

Run the following in the chosen sample directory to reject missing or incompatible provider selections and verify downloads against the recorded checksums:

```bash
terraform init -lockfile=readonly
terraform validate
```

For an intentional provider update, run `terraform init -upgrade` without BTP credentials, review the selected versions and checksum changes, validate the configuration, and commit the updated lockfile with any constraint changes. Do not delete the lockfile to resolve checksum errors; investigate the package source instead. Initialization downloads providers; commands such as `validate`, `plan`, and `apply` execute provider code. Supply BTP credentials only when needed, with the permissions required for the operation.

Reusable modules declare provider sources and minimum compatible versions. Terraform uses the calling root configuration's lockfile, so consumers using these modules in another configuration must generate, review, and commit their own root lockfile.

Provider locks do not lock remote module contents or establish that a newly selected provider is safe. Review community modules and dependency updates before using them with privileged credentials.

## Modules

We want to keep our Terraform configuration as simple and concise as possible. To achieve this we encapsulate reusable parts of the setup in [modules](https://developer.hashicorp.com/terraform/language/modules). This allows us to reuse the modules in different setups and to keep the configuration DRY (*Don't repeat yourself*). A benefit of this approach is that we can centrally manage governance topics like naming conventions and labeling strategies for all setups.

You find the modules in the folder "modules". Learn about the modules and their usage in their respective `README` files.

### Naming Conventions and Labeling

Consistent naming conventions are one import aspect when provisioning and managing your SAP BTP account. Our samples follow the [Naming Conventions for SAP BTP Accounts](https://help.sap.com/docs/btp/btp-admin-guide/naming-conventions-for-sap-btp-accounts).

To ensure consistent naming of your resources, we encapsulate the guidelines in a dedicated module. Besides the naming, we also include the labels that can be attached to some resources on SAP BTP.

We have created one module for the level of the [directory](./modules/sap-btp-naming-conventions-directory/README.md) and one for the level of the [subaccount](./modules/sap-btp-naming-conventions-subaccount/README.md).

### Directory Setup

The module [base-directory-setup](./modules/base-directory-setup/README.md) is used to create the directories. It combines the corresponding module containing the naming and labeling conventions for a directory, and calls the Terraform resource [btp_directory](https://registry.terraform.io/providers/SAP/btp/latest/docs/resources/directory).

### Subaccount Setup

The reusable parts of the subaccount setup are:

- The module [SAP BTP - Default Subaccount Entitlements](./modules/sap-btp-subaccount-default-entitlements/README.md) encapsulates the default entitlements for SAP BTP subaccounts. It distinguishes between the different development stages of the environment (Dev, Test, Prod, Shared) and provides the default data of entitlements for each stage. The entitlement is executed in the configuration of the [basic setup of the subaccount](./basic-setup/directory-setup/README.md)
- The creation of the different SAP BTP environments are encapsulated in modules for [Cloud Foundry](./modules/sap-btp-environment/cloudfoundry/README.md) and [Kyma](./modules/sap-btp-environment/kyma/README.md).

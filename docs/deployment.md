# Azure Functions Deployment

## Blueprint deployment

Copy `inputs-AZURE-FUNCTION-ENV.yaml` into the environment's application configuration. The existing provider-specific Blueprint job selects this module and supplies `release_name`, `settings`, and the prepared `artifact`.

Pin the repository root, for example `git::https://github.com/cloudopsworks/terraform-module-azurerm-function-app-deploy.git?ref=<approved-release>`. Use the existing target directory, backend key, release identity, and provider configuration when switching from the earlier application-deploy repository. This source move does not add a Terraform module nesting level or rename existing resources.

The caller must stage absolute application artifact paths, configure the backend and providers, and give the deployment identity only the needed permissions. Do not commit credentials or sensitive settings.

## Prerequisites and ownership

Use `service_plan_name` and `identity_name` for existing resources in the app resource group. Set `service_plan_resource_group` or `identity_resource_group` if a resource is in a different group in the same subscription. The corresponding `_id` fields are alternatives to names; set `storage_identity_client_id` when using `identity_id`. A named identity supplies its client ID automatically. Name lookups require read access to the selected plan and identity.

For ZIP deployments, provision a private package storage container. Enable `storage_use_azuread = true` on the AzureRM provider, grant the deployment principal **Storage Blob Data Contributor** at the package scope, and grant the workload's user-assigned identity **Storage Blob Data Reader**. The application uses an identity-authenticated Blob URL, never a long-lived SAS. Ensure network access for the runner and the app. Updates replace the package Blob by content hash; redeploy an earlier build from the artifact store to roll back.

Functions ZIP uses Functions v4 on **Dedicated or Elastic Premium Linux**, not Flex Consumption or a Linux Consumption runtime. The user-assigned identity needs host storage permissions independently of its package container permissions. See [Microsoft's identity-based AzureWebJobsStorage role guidance](https://learn.microsoft.com/azure/azure-functions/functions-reference#connecting-to-host-storage-with-an-identity) and grant workload-trigger-specific access separately. Configure the Functions runtime using the module's `runtime` keys instead of overriding reserved app settings. After a successful apply, Blueprint calls the ARM **Sync Function Triggers** action on the function app's `id`. A standalone caller must also sync on initial deployment and when the external ZIP URL changes; authorize `Microsoft.Web/sites/syncfunctiontriggers/action`.

## Standalone Terragrunt

Blueprint consumers should not scaffold a second deployment. To generate a separate Terragrunt unit in an existing platform hierarchy, run:

```sh
terragrunt scaffold 'github.com/cloudopsworks/terraform-module-azurerm-function-app-deploy?ref=<approved-release>'
```

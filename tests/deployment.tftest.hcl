##
# (c) 2021-2026
#     Cloud Ops Works LLC - https://cloudops.works/
#     Find us on:
#       GitHub: https://github.com/cloudopsworks
#     Distributed Under Apache v2.0 License

mock_provider "azurerm" {}

run "functions_package" {
  command = plan

  variables {
    release_name = "example-release"
    settings = {
      resource_group                 = "deploy-rg"
      location                       = "eastus"
      service_plan_id                = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/deploy-rg/providers/Microsoft.Web/serverFarms/example-plan"
      identity_id                    = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/deploy-rg/providers/Microsoft.ManagedIdentity/userAssignedIdentities/example"
      storage_account_name           = "examplehost"
      storage_identity_client_id     = "00000000-0000-0000-0000-000000000002"
      package_storage_account_name   = "exampleartifact"
      package_storage_container_name = "release-packages"
      runtime                        = { node_version = "22" }
    }
    artifact = { package_path = abspath("tests/fixtures/package.zip") }
  }

  assert {
    condition     = azurerm_storage_blob.package[0].name == "example-release/${filesha256("tests/fixtures/package.zip")}.zip"
    error_message = "Function ZIP must be content-addressed."
  }

  assert {
    condition     = azurerm_linux_function_app.this.storage_uses_managed_identity && azurerm_linux_function_app.this.https_only
    error_message = "Functions must use identity-based host storage and HTTPS."
  }
}

run "functions_without_package" {
  command = plan

  variables {
    release_name = "example-release"
    settings = {
      resource_group                 = "deploy-rg"
      location                       = "eastus"
      service_plan_id                = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/deploy-rg/providers/Microsoft.Web/serverFarms/example-plan"
      identity_id                    = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/deploy-rg/providers/Microsoft.ManagedIdentity/userAssignedIdentities/example"
      storage_account_name           = "examplehost"
      storage_identity_client_id     = "00000000-0000-0000-0000-000000000002"
      package_storage_account_name   = "exampleartifact"
      package_storage_container_name = "release-packages"
      runtime                        = { node_version = "22" }
    }
  }

  expect_failures = [azurerm_linux_function_app.this]
}

run "function_app_named_plan_and_identity" {
  command = plan

  variables {
    release_name = "example-release"
    settings = {
      resource_group          = "deploy-rg"
      location                = "eastus"
      service_plan_name       = "example-plan"
      identity_name           = "example"
      identity_resource_group = "identity-rg"
      storage_account_name    = "examplehost"

      package_storage_account_name   = "exampleartifact"
      package_storage_container_name = "release-packages"
      runtime                        = { node_version = "22" }
    }
    artifact = { package_path = abspath("tests/fixtures/package.zip") }
  }

  override_data {
    target = data.azurerm_service_plan.service_plan
    values = { id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/deploy-rg/providers/Microsoft.Web/serverFarms/example-plan" }
  }

  override_data {
    target = data.azurerm_user_assigned_identity.identity
    values = { id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/identity-rg/providers/Microsoft.ManagedIdentity/userAssignedIdentities/example", client_id = "00000000-0000-0000-0000-000000000002" }
  }

  assert {
    condition     = data.azurerm_service_plan.service_plan[0].resource_group_name == "deploy-rg" && azurerm_linux_function_app.this.service_plan_id == "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/deploy-rg/providers/Microsoft.Web/serverFarms/example-plan"
    error_message = "Resolve the named service plan in the app resource group."
  }

  assert {
    condition     = data.azurerm_user_assigned_identity.identity[0].resource_group_name == "identity-rg" && azurerm_linux_function_app.this.key_vault_reference_identity_id == "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/identity-rg/providers/Microsoft.ManagedIdentity/userAssignedIdentities/example" && one(azurerm_linux_function_app.this.identity[0].identity_ids) == "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/identity-rg/providers/Microsoft.ManagedIdentity/userAssignedIdentities/example"
    error_message = "Resolve and attach the named identity from its own resource group."
  }

  assert {
    condition     = azurerm_linux_function_app.this.app_settings["AzureWebJobsStorage__clientId"] == "00000000-0000-0000-0000-000000000002" && azurerm_linux_function_app.this.app_settings["WEBSITE_RUN_FROM_PACKAGE_BLOB_MI_RESOURCE_ID"] == "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/identity-rg/providers/Microsoft.ManagedIdentity/userAssignedIdentities/example"
    error_message = "Use the named identity for Function host storage and package access."
  }
}

run "function_app_id_requires_storage_client_id" {
  command = plan

  variables {
    release_name = "example-release"
    settings = {
      resource_group       = "deploy-rg"
      location             = "eastus"
      service_plan_id      = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/deploy-rg/providers/Microsoft.Web/serverFarms/example-plan"
      identity_id          = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/deploy-rg/providers/Microsoft.ManagedIdentity/userAssignedIdentities/example"
      storage_account_name = "examplehost"

      package_storage_account_name   = "exampleartifact"
      package_storage_container_name = "release-packages"
      runtime                        = { node_version = "22" }
    }
    artifact = { package_path = abspath("tests/fixtures/package.zip") }
  }

  expect_failures = [var.settings]
}

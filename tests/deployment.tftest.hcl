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

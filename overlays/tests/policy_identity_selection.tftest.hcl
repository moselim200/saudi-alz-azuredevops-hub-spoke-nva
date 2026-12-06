mock_provider "alz" {}
mock_provider "azurerm" {}
mock_provider "azurerm" {
  alias = "connectivity"
}
mock_provider "azurerm" {
  alias = "management"
}
mock_provider "azapi" {}
mock_provider "azapi" {
  alias = "connectivity"
}
mock_provider "local" {}
mock_provider "random" {}
mock_provider "time" {}

override_module {
  target = module.config.module.regions
  outputs = {
    regions_by_name = {
      saudiarabiaeast = {
        geo_code   = null
        short_name = "sae"
      }
    }
  }
}

variables {
  root_parent_management_group_id = "00000000-0000-0000-0000-000000000001"
  subscription_ids = {
    management   = "00000000-0000-0000-0000-000000000002"
    identity     = "00000000-0000-0000-0000-000000000004"
    connectivity = "00000000-0000-0000-0000-000000000003"
    security     = "00000000-0000-0000-0000-000000000005"
  }
  management_groups_enabled = false
  connectivity_type         = "none"
  enable_telemetry          = false
}

run "policy_identity_selection" {
  command = plan

  assert {
    condition     = module.config.outputs.management_group_settings.location == var.management_group_settings.location
    error_message = "The customer's policy identity region must survive real starter templating unchanged."
  }
  assert {
    condition = (
      jsondecode(local.policy_default_values.resource_group_location).value == "saudiarabiaeast" &&
      jsondecode(local.policy_default_values.private_dns_zone_region).value == "saudiarabiaeast" &&
      var.starter_locations == tolist(["saudiarabiaeast"])
    )
    error_message = "Selecting a policy identity region must not relocate policy-created resources or the Saudi workload region."
  }
}

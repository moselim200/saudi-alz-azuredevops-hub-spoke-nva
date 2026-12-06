locals {
  region_selection_errors = compact([
    try(can(regex("^[a-z][a-z0-9]+$", var.management_group_settings.location)), false) ? "" : "Set management_group_settings.location to a canonical Azure region name, for example uaenorth or northeurope"
  ])
}

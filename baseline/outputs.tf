output "long_lived_workspace_names" {
  description = "All long-lived workspace names"
  value = concat(
    [for v in tfe_workspace.layer0 : v.name],
    [for v in tfe_workspace.layer1 : v.name],
    [for v in tfe_workspace.layer2 : v.name],
  )
}

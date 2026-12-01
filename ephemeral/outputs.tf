output "active_mrs" {
  description = "MR numbers currently active (from the list)"
  value       = [for e in local.active : e.mr_number]
}

output "workspaces" {
  description = "All ephemeral workspace names managed by this state"
  value = concat(
    [for k, v in tfe_workspace.mr : v.name],
    [for k, v in tfe_workspace.mr_layer2 : v.name],
  )
}

output "mr_workspaces" {
  description = "Ephemeral workspace names created for this MR"
  value       = [for v in tfe_workspace.mr : v.name]
}

output "layer1_workspace" {
  value = "${local.mr_env}-layer1"
}

output "layer2_workspace" {
  value = "${local.mr_env}-layer2"
}

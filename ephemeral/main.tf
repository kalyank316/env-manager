terraform {
  required_version = ">= 1.5"

  required_providers {
    tfe = {
      source  = "hashicorp/tfe"
      version = "~> 0.58"
    }
  }

  # Single meta-state workspace. Every MR that is active lives in
  # active-environments.yaml; this config reconciles TFC workspaces
  # against that list. Removing an entry destroys its workspaces.
  cloud {
    hostname     = "app.eu.terraform.io"
    organization = "kalyankumar316"
    workspaces {
      name = "meta-ephemeral"
    }
  }
}

provider "tfe" {
  hostname = "app.eu.terraform.io"
}

data "tfe_project" "default" {
  name         = "default-project"
  organization = var.tfc_org
}

# ===========================================================================
# THE LIST — single source of truth for active ephemeral environments
# ===========================================================================
# The MR workflow appends an entry when an MR opens and removes it when
# the MR closes, then applies this config. TFC ends up matching the list.

locals {
  active = yamldecode(file("${path.module}/active-environments.yaml")).environments

  # mr_number → entry
  by_mr = { for e in local.active : e.mr_number => e }
}

# ===========================================================================
# EPHEMERAL MR WORKSPACES (the meta-workspace showcase)
#   Creates:  dev-mr{N}-layer1  +  dev-mr{N}-layer2
#   Built on the shared dev-layer0 (injected as layer0_env = "dev")
# ===========================================================================

resource "tfe_workspace" "mr" {
  for_each = local.by_mr

  name           = "dev-mr${each.key}-layer1"
  organization   = var.tfc_org
  project_id     = data.tfe_project.default.id
  description    = "Ephemeral layer1 for MR ${each.key} (${each.value.branch} @ ${each.value.repo}) — ${var.ttl_hours}h TTL"
  auto_apply     = true
  execution_mode = "local"

  auto_destroy_at = timeadd(each.value.created_at, "${var.ttl_hours}h")

  tag_names = ["layer1", "env:dev-mr${each.key}", "lifetime:${var.ttl_hours}h", "mr:${each.key}"]

  lifecycle {
    ignore_changes = [terraform_version]
  }
}

resource "tfe_workspace" "mr_layer2" {
  for_each = local.by_mr

  name           = "dev-mr${each.key}-layer2"
  organization   = var.tfc_org
  project_id     = data.tfe_project.default.id
  description    = "Ephemeral layer2 for MR ${each.key} (${each.value.branch} @ ${each.value.repo}) — ${var.ttl_hours}h TTL"
  auto_apply     = true
  execution_mode = "local"

  auto_destroy_at = timeadd(each.value.created_at, "${var.ttl_hours}h")

  tag_names = ["layer2", "env:dev-mr${each.key}", "lifetime:${var.ttl_hours}h", "mr:${each.key}"]

  lifecycle {
    ignore_changes = [terraform_version]
  }
}

# Identity variables injected into every ephemeral workspace
resource "tfe_variable" "mr_env" {
  for_each = local.by_mr

  key          = "env"
  value        = "dev-mr${each.key}"
  category     = "terraform"
  workspace_id = tfe_workspace.mr[each.key].id
  description  = "Ephemeral environment identity"
}

resource "tfe_variable" "mr_env_layer2" {
  for_each = local.by_mr

  key          = "env"
  value        = "dev-mr${each.key}"
  category     = "terraform"
  workspace_id = tfe_workspace.mr_layer2[each.key].id
  description  = "Ephemeral environment identity"
}

resource "tfe_variable" "mr_layer0_env" {
  for_each = local.by_mr

  key          = "layer0_env"
  value        = "dev"
  category     = "terraform"
  workspace_id = tfe_workspace.mr[each.key].id
  description  = "MR envs always build on the shared dev-layer0"
}

resource "tfe_variable" "mr_layer0_env_layer2" {
  for_each = local.by_mr

  key          = "layer0_env"
  value        = "dev"
  category     = "terraform"
  workspace_id = tfe_workspace.mr_layer2[each.key].id
  description  = "MR envs always build on the shared dev-layer0"
}

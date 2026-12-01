terraform {
  required_version = ">= 1.5"

  required_providers {
    tfe = {
      source  = "hashicorp/tfe"
      version = "~> 0.58"
    }
  }

  # Per-MR meta state: the CI workflow runs
  #   terraform workspace select meta-mr{N} || terraform workspace new meta-mr{N}
  # so each MR's ephemeral workspace records live in their own state,
  # and concurrent MRs never fight over one state.
  cloud {
    hostname     = "app.eu.terraform.io"
    organization = "kalyankumar316"
    workspaces {
      tags = ["meta-ephemeral"]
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
# EPHEMERAL MR WORKSPACES (the meta-workspace showcase)
#   Creates:  dev-mr{N}-layer1  +  dev-mr{N}-layer2
#   Built on the shared dev-layer0 (injected as layer0_env = "dev")
#   auto_destroy_at = now + ttl
# ===========================================================================

locals {
  mr_env    = "dev-mr${var.mr_number}"
  mr_layers = { for l in ["layer1", "layer2"] : l => "${local.mr_env}-${l}" }
}

resource "tfe_workspace" "mr" {
  for_each = local.mr_layers

  name           = each.value
  organization   = var.tfc_org
  project_id     = data.tfe_project.default.id
  description    = "Ephemeral ${each.key} for MR ${var.mr_number} (branch: ${var.mr_branch}) — ${var.ttl_hours}h TTL"
  auto_apply     = true
  execution_mode = "local"

  # Native TFC auto-destroy (fires when remote execution is available;
  # the MR-close workflow is the primary teardown path meanwhile)
  auto_destroy_at = timeadd(timestamp(), "${var.ttl_hours}h")

  tag_names = [each.key, "env:${local.mr_env}", "lifetime:${var.ttl_hours}h", "mr:${var.mr_number}"]

  lifecycle {
    ignore_changes = [terraform_version]
  }
}

resource "tfe_variable" "mr_env" {
  for_each = tfe_workspace.mr

  key          = "env"
  value        = local.mr_env
  category     = "terraform"
  workspace_id = each.value.id
  description  = "Ephemeral environment identity"
}

resource "tfe_variable" "mr_layer0_env" {
  for_each = tfe_workspace.mr

  key          = "layer0_env"
  value        = "dev"
  category     = "terraform"
  workspace_id = each.value.id
  description  = "MR envs always build on the shared dev-layer0"
}

resource "tfe_variable" "mr_lifetime" {
  for_each = tfe_workspace.mr

  key          = "lifetime"
  value        = "${var.ttl_hours}h"
  category     = "terraform"
  workspace_id = each.value.id
  description  = "Ephemeral lifetime tag"
}

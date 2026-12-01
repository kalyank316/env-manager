terraform {
  required_version = ">= 1.5"

  required_providers {
    tfe = {
      source  = "hashicorp/tfe"
      version = "~> 0.58"
    }
  }

  # State for the baseline inventory lives in TFC workspace meta-baseline
  # (local execution). First run: `terraform workspace new meta-baseline`
  cloud {
    hostname     = "app.eu.terraform.io"
    organization = "kalyankumar316"
    workspaces {
      tags = ["meta-baseline"]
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
# LONG-LIVED WORKSPACE INVENTORY
#   prod / nft / qa : layer0 + layer1 + layer2 (all permanent)
#   dev             : layer0 only (layer1+2 exist only per-MR)
# ===========================================================================

locals {
  long_lived_envs = ["prod", "nft", "qa"]
  all_layer0_envs = ["prod", "nft", "qa", "dev"]
}

resource "tfe_workspace" "layer0" {
  for_each = toset(local.all_layer0_envs)

  name           = "${each.key}-layer0"
  organization   = var.tfc_org
  project_id     = data.tfe_project.default.id
  description    = "Foundation network for ${each.key} — permanent"
  auto_apply     = false
  execution_mode = "local"

  tag_names = ["layer0", "env:${each.key}", "lifetime:permanent"]

  lifecycle {
    ignore_changes = [terraform_version]
  }
}

resource "tfe_workspace" "layer1" {
  for_each = toset(local.long_lived_envs)

  name           = "${each.key}-layer1"
  organization   = var.tfc_org
  project_id     = data.tfe_project.default.id
  description    = "Platform layer for ${each.key} — permanent"
  auto_apply     = false
  execution_mode = "local"

  tag_names = ["layer1", "env:${each.key}", "lifetime:permanent"]

  lifecycle {
    ignore_changes = [terraform_version]
  }
}

resource "tfe_workspace" "layer2" {
  for_each = toset(local.long_lived_envs)

  name           = "${each.key}-layer2"
  organization   = var.tfc_org
  project_id     = data.tfe_project.default.id
  description    = "App layer for ${each.key} — permanent"
  auto_apply     = false
  execution_mode = "local"

  tag_names = ["layer2", "env:${each.key}", "lifetime:permanent"]

  lifecycle {
    ignore_changes = [terraform_version]
  }
}

# Identity variables injected into every workspace
resource "tfe_variable" "env" {
  for_each = merge(
    { for k, v in tfe_workspace.layer0 : k => v },
    { for k, v in tfe_workspace.layer1 : k => v },
    { for k, v in tfe_workspace.layer2 : k => v },
  )

  key          = "env"
  value        = each.key
  category     = "terraform"
  workspace_id = each.value.id
  description  = "Environment identity"
}

resource "tfe_variable" "vpc_cidr" {
  for_each = tfe_workspace.layer0

  key          = "vpc_cidr"
  value        = var.vpc_cidrs[each.key]
  category     = "terraform"
  workspace_id = each.value.id
  description  = "VPC CIDR for this environment"
}

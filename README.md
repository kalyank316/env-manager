# env-manager

Meta-workspace orchestrator. Terraform managing Terraform Cloud workspaces.

## Structure

- `baseline/` — long-lived workspace inventory (applied once, manually)
  - prod/nft/qa: layer0 + layer1 + layer2 (permanent)
  - dev: layer0 only (shared foundation for all MR environments)
- `ephemeral/` — per-MR workspace creation (applied by CI on each MR)
  - creates `dev-mr{N}-layer1` + `dev-mr{N}-layer2` with 24h TTL
  - each MR uses its own meta state workspace `meta-mr{N}` in TFC

## Apply baseline (first time)

```bash
cd baseline
terraform init
terraform workspace new meta-baseline
terraform apply
```

## How the MR flow works

1. MR opened on layer1-platform or layer2-app
2. GitHub Actions checks out env-manager, applies `ephemeral/` with
   `mr_number` — two workspaces appear in TFC
3. The same workflow then runs the layer1/layer2 code with
   `terraform workspace select dev-mr{N}-layer1/2` — state lands in TFC
4. MR closed → workflow destroys resources, then deletes the workspaces

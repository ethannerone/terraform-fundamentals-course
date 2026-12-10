# Lesson 11: Multi-environment patterns

**Start:** `lesson-11-start` · **End:** `lesson-11-end`

## Goal

Run the same code as two environments, `dev` and `prod`, with different sizes and networks, fully separate state, and a promotion path in CI where prod only changes after dev succeeds and a person approves.

## What changes

| File | Change |
|---|---|
| `envs/dev.tfvars`, `envs/prod.tfvars` (new) | What differs between environments: CIDRs, instance size, number of subnets |
| `envs/dev.s3.tfbackend`, `envs/prod.s3.tfbackend` (new) | One state key per environment |
| `backend.tf` | `key` moves out to the per-environment files |
| `.gitignore` | `envs/*.tfvars` are allowed: they hold no secrets and must be reviewed |
| `.github/workflows/terraform.yml` | Plans both environments on every PR. Applies dev, then prod after approval of the `production` environment. Runs the root tests against each `envs/*.tfvars`. |
| `bootstrap/github_oidc.tf` | The CI role also trusts the `production` environment |

## The three common patterns

| Pattern | How | Good | Bad |
|---|---|---|---|
| **Workspaces** | `terraform workspace new prod`. One backend, state stored per workspace. | Built in, zero files | Same backend and credentials for every environment. It's invisible which workspace you're in, so `apply` lands in the wrong one. Differences hide in `terraform.workspace` conditionals. |
| **Variable files + backend files** (this course) | One root module. `envs/<env>.tfvars` and `envs/<env>.s3.tfbackend`. | One copy of the code, so environments can't drift apart. Differences are explicit and reviewed. | Every command needs the right two flags. A shared root means you can't easily pin prod to an older module version. |
| **Directory per environment** | `live/dev/main.tf` and `live/prod/main.tf`, each calling shared modules | Full isolation, and per-environment module versions (`?ref=v1.2` in prod, `v1.3` in dev) | Duplicated wiring that drifts apart. Tools like Terragrunt exist to manage it. |

HashiCorp's own guidance warns against CLI workspaces for environments that need separate credentials or access control. We use pattern 2 because it keeps a single root module while making each environment's differences a reviewed file. Pattern 3 is where many teams end up at scale.

## Concepts

**What belongs in `envs/*.tfvars`?** Only what *should* differ: sizes, counts, CIDRs, feature flags. If you find yourself copying the same value into every file, it belongs in a variable default instead.

**Separate state is non-negotiable.** Dev and prod in one state file means a bad dev apply can destroy prod, and anyone with dev access has prod's state, secrets included. Here each environment has its own key. For stronger isolation, use a separate bucket or even a separate AWS account per environment, with the CI role in each.

**Switching environments locally.** The backend can't change per command, so you re-initialise:

```bash
terraform init -reconfigure -backend-config=backend.hcl -backend-config=envs/prod.s3.tfbackend
terraform plan -var-file=envs/prod.tfvars
```

`-reconfigure` tells Terraform to forget the previous backend settings without offering to copy state across. Copying dev's state into prod's key is exactly the accident you want to avoid. Check the `deployed_to` output on every plan.

**Promotion in CI.** The `apply` job runs a matrix `[dev, prod]` one at a time (`max-parallel: 1`). Dev uses the `sandbox` environment and prod uses `production`. Give `production` its own required reviewers, and if dev fails, `fail-fast` cancels prod.

## Walkthrough

```bash
git checkout lesson-11-start

# dev: same state key as lessons 4-10, so if you have lesson 10 applied this is a no-op plan
terraform init -reconfigure -backend-config=backend.hcl -backend-config=envs/dev.s3.tfbackend
terraform plan -var-file=envs/dev.tfvars

# prod: empty state, so everything is new
terraform init -reconfigure -backend-config=backend.hcl -backend-config=envs/prod.s3.tfbackend
terraform plan -var-file=envs/prod.tfvars      # three subnets, t3.small, 10.1.0.0/16
terraform apply -var-file=envs/prod.tfvars
terraform destroy -var-file=envs/prod.tfvars   # don't leave "prod" running in a sandbox
```

For CI, re-apply `bootstrap/` so the role trusts `production`, then create the `production` environment in GitHub with a reviewer.

## Tradeoffs to discuss

- **Dev keeps the old state key** (`terraform-fundamentals/terraform.tfstate`) while prod gets `terraform-fundamentals/prod/...`. That's inconsistent, but it means nobody following the course has to migrate state. Moving dev to `.../dev/...` is a good exercise: copy the object in S3, point the backend file at the new key, `init -reconfigure`, and run `plan` to confirm no changes.
- **Same account for both environments.** It's fine for learning. In real life, separate accounts give separate blast radius, separate billing and separate permissions, and the AWS provider's `assume_role` block picks the account per environment.
- **"prod" is a `t3.small` in a sandbox.** The point is the mechanics. A real prod would add private subnets, a load balancer across all three AZs, and more. Course 2 builds that.

## Exercises

1. Add `staging` (`envs/staging.tfvars`, `envs/staging.s3.tfbackend`, CIDR `10.2.0.0/16`) and add it to the CI matrices between dev and prod.
2. Run `terraform workspace new scratch` and `terraform plan -var-file=envs/dev.tfvars`. Where would the state go? Delete the workspace afterwards (`terraform workspace select default && terraform workspace delete scratch`).
3. Change `environment = "prod"` to `"production"` in `envs/prod.tfvars`. Which check catches it, locally and in CI?

## Next

[Lesson 12: debugging drift & state corruption + wrap-up](12-drift-and-wrap-up.md)

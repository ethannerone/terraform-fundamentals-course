# Lesson 12: Debugging drift & state corruption + wrap-up

**Start:** `lesson-12-start` · **End:** `lesson-12-end`

## Goal

Find out when the real world and your state disagree, decide which one is right, and recover when the state itself goes wrong. Then look back at what you built.

## What changes

| File | Change |
|---|---|
| `.github/workflows/drift.yml` (new) | A nightly `plan -refresh-only -detailed-exitcode` per environment. It fails when AWS changed outside Terraform. |
| `bootstrap/github_oidc.tf` | A second, **read-only** CI role for the drift job |
| `modules/web/main.tf` | `ignore_changes = [ami]`: a new Amazon Linux release no longer replaces the server |

## Drift: when AWS and the state disagree

Someone edits a security group in the console, an autoscaler changes a count, or a script adds a tag. Now AWS has different values from what your state recorded. That's **drift**.

**See it without changing anything:**

```bash
terraform plan -refresh-only
```

A normal `plan` mixes two things together: what changed in AWS, and what your code wants to change. `-refresh-only` shows only the first. For each drifted attribute you have three choices:

| Choice | When | How |
|---|---|---|
| **Revert** to the code | The change was a mistake or an unapproved hotfix | `terraform apply`: Terraform puts the code's value back |
| **Adopt** the change | It was right, and the code should say so | Edit the code to match, then `plan` until it shows no changes |
| **Accept** the change into state only | Terraform should record it but not manage it (e.g. a tag owned by another tool) | `terraform apply -refresh-only` to update state, plus `ignore_changes` on that attribute |

**The nightly drift job** runs the refresh-only plan for dev and prod. `-detailed-exitcode` turns the result into an exit code: `0` = clean, `2` = drift, which fails the job and puts the diff in the run summary. It uses its own `ReadOnlyAccess` role, trusted only for the `master` branch. A nightly job has no human approving it, so it should never be able to change anything.

**`ignore_changes`: drift on purpose.** Since lesson 7, every new Amazon Linux AMI made `plan` want to replace the web server. That's not drift (it's the code's data source changing), but it's the same kind of problem: a change nobody asked for. `ignore_changes = [ami]` means Terraform sets the AMI at creation and leaves it alone afterwards. To roll to the new image deliberately:

```bash
terraform apply -replace=module.web.aws_instance.this -var-file=envs/dev.tfvars
```

Use `ignore_changes` sparingly. Every ignored attribute is one Terraform no longer protects.

## When the state is wrong

| Symptom | Cause | Fix |
|---|---|---|
| `Error acquiring the state lock` and nobody is running Terraform | A crashed run left its `.tflock` | Make sure nobody *is* running (check CI), then `terraform force-unlock <LOCK_ID>`, using the ID from the error |
| `plan` wants to create something that already exists | It was created outside Terraform, or the state entry was lost | **Import it** with an `import` block (below) |
| `plan` wants to destroy something you want to keep but stop managing | Moving it to another configuration, or handing it to another team | A `removed` block with `lifecycle { destroy = false }` |
| The state file is corrupt, or a bad apply wrote nonsense | Rare: interrupted writes, manual edits, bugs | **Restore a previous version** from the versioned S3 bucket (lesson 4) |

**Import blocks** (Terraform 1.5+) are reviewable code, like `moved` blocks. They replace the old one-off `terraform import` command:

```hcl
import {
  to = module.web.aws_security_group.this
  id = "sg-0123456789abcdef0"
}
```

Run `plan` and it shows `import` alongside any differences. `terraform plan -generate-config-out=generated.tf` can even write the resource block for an unmanaged resource. Once applied, delete the `import` block.

**Removed blocks** stop managing a resource without destroying it:

```hcl
removed {
  from = module.web.aws_instance.this
  lifecycle {
    destroy = false
  }
}
```

**Restoring a state version** is a last resort. Do it carefully:

```bash
# 1. Stop all runs (pause CI). Keep a copy of the current state, even if it's bad.
terraform state pull > broken.tfstate

# 2. Find a good version in the bucket
aws s3api list-object-versions --bucket yourname-tf-fundamentals-state \
  --prefix terraform-fundamentals/terraform.tfstate --query 'Versions[].[VersionId,LastModified]'
aws s3api get-object --bucket yourname-tf-fundamentals-state \
  --key terraform-fundamentals/terraform.tfstate --version-id <VERSION_ID> good.tfstate

# 3. Push it back. Terraform refuses if the serial is lower than the current one, which is a safety check.
#    Only add -force once you're sure.
terraform state push good.tfstate

# 4. Plan with refresh to see how far reality has moved since that version, and reconcile.
terraform plan
```

Never edit state JSON by hand when a command or a block can do the job. `state mv` → `moved`, `state rm` → `removed`, `import` command → `import` block. The blocks get reviewed, and the commands don't.

## Walkthrough

```bash
git checkout lesson-12-start
terraform init -reconfigure -backend-config=backend.hcl -backend-config=envs/dev.s3.tfbackend
terraform apply -var-file=envs/dev.tfvars

# Make drift: add a tag in the console (EC2 → Instances → your web server → Tags), then:
terraform plan -refresh-only -var-file=envs/dev.tfvars
terraform apply -var-file=envs/dev.tfvars       # revert it
terraform destroy -var-file=envs/dev.tfvars
```

For the nightly job, re-apply `bootstrap/` and set the `AWS_DRIFT_ROLE_ARN` repository variable. Then run **Actions → drift → Run workflow** to try it immediately.

## Course wrap-up

Starting from one hardcoded VPC, you built:

- a **network module** and a **web server module**, composed in a root module by outputs alone
- **remote state** in a versioned, encrypted S3 bucket with native locking
- **refactors without destruction**, using `moved` blocks that survive two layers of reorganisation
- **data sources, preconditions, postconditions and checks** that fail fast with clear messages
- **13 Terraform tests and 10 policy tests**, all running in seconds with no AWS account
- a **CI/CD pipeline**: lint, test, policy-checked plans on PRs, and approved promotion from dev to prod with OIDC instead of keys
- **nightly drift detection** with a read-only role

Every lesson's `git diff lesson-NN-start lesson-NN-end` is worth re-reading now that you know where it was heading.

**Next in the series:** *Deploying Vibely to AWS with Terraform* takes these patterns to a real application: private subnets, a load balancer, a database and containers.

## Exercises

1. Remove `ignore_changes = [ami]`, plan against an instance created a few weeks ago, and read the replacement. Put it back.
2. Use an `import` block to bring a security group you created by hand in the console under Terraform's management. Then remove it again with a `removed` block that keeps it.
3. Make the drift job open a GitHub issue instead of only failing. Hint: `gh issue create` in a step with `permissions: issues: write`.

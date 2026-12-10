# Lesson 3: Variables, outputs, and locals

**Start:** `lesson-03-start` · **End:** `lesson-03-end`

## Goal

Take the hardcoded values out of lesson 2. Inputs become **variables**, repeated expressions become **locals**, and the values other people need become **outputs**.

## What changes

| File | Change |
|---|---|
| `variables.tf` (new) | `aws_region`, `project_name`, `environment`, `vpc_cidr`, `public_subnet_cidr`, `availability_zone`, each with a description, a type, a default, and validation where it helps |
| `outputs.tf` (new) | `vpc_id`, `vpc_cidr`, `public_subnet_id` |
| `main.tf` | A `locals` block with `name_prefix`. Names and CIDRs read from variables. |
| `providers.tf` | `region = var.aws_region`, plus an `Environment` default tag |
| `example.tfvars` (new) | Every variable with its default, ready to copy |

## Concepts

**Variables are the module's inputs.** Always give each one a `description` and a `type`. The type catches mistakes at `plan` time instead of halfway through an apply.

**Validation fails fast with a useful message:**

```hcl
validation {
  condition     = contains(["dev", "staging", "prod"], var.environment)
  error_message = "environment must be one of: dev, staging, prod."
}
```

Try `terraform plan -var environment=qa`. It fails before Terraform calls AWS.

**Where values come from**, from lowest to highest priority:

1. The `default` in `variables.tf`
2. `terraform.tfvars` and `*.auto.tfvars`, loaded automatically
3. `-var-file=...` on the command line
4. `-var name=value` on the command line
5. `TF_VAR_name` environment variables (lowest of the explicit ones, above defaults; see the [docs](https://developer.hashicorp.com/terraform/language/values/variables#variable-definition-precedence) for the exact order)

`.gitignore` excludes `*.tfvars` because real ones often end up holding secrets. `example.tfvars` is the one allowed exception: copy it to `terraform.tfvars` and edit it there.

**Locals are named expressions.** `local.name_prefix` is computed once from two variables and used everywhere a name is needed. Use a local when the *same expression* repeats. Use a variable when a *caller* should be able to change it.

**Outputs are the module's return values.** After `apply`, run `terraform output` or `terraform output -raw vpc_id`. Outputs are also how lesson 5's module passes IDs back to the configuration that calls it.

## Walkthrough

```bash
git checkout lesson-03-start
cp example.tfvars terraform.tfvars
terraform plan                                   # same plan as lesson 2, but the names now include "-dev"
terraform plan -var environment=staging          # every Name tag changes, no replacements
terraform plan -var vpc_cidr=not-a-cidr          # validation error, nothing reaches AWS
terraform apply
terraform output
terraform destroy
```

If you applied lesson 2 and didn't destroy it, this plan renames everything in place. Tags are updatable, so the plan shows `~` and no replacements.

## Tradeoffs to discuss

- **Defaults on everything** make the code easy to run but hide decisions. A variable with no default forces the caller to choose, which is right for things like account-specific IDs. Lesson 6 adds one on purpose.
- **`public_subnet_cidr` isn't checked against `vpc_cidr`.** A subnet outside the VPC fails at apply, not at plan. Cross-variable validation is possible in Terraform 1.9 and later, but a precondition on the resource (lesson 10) is clearer.
- **`Environment` lives in `default_tags`, which only works because the root module owns the provider.** Modules (lesson 5) must not configure providers, so they inherit these tags for free.

## Exercises

1. Add a `validation` to `availability_zone` that requires it to start with `var.aws_region`. Hint: `startswith()`.
2. Add an output called `name_prefix`. Why might another team want it?
3. Set `TF_VAR_environment=prod` in your shell and run `plan`. Then add `-var environment=dev`. Which one wins?

## Next

[Lesson 4: state management deep dive](04-state.md)

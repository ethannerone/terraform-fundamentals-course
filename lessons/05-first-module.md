# Lesson 5: Writing your first reusable module

**Start:** `lesson-05-start` · **End:** `lesson-05-end`

## Goal

Extract the network into `modules/vpc` so it can be reused, and do it without destroying a single resource.

## What changes

| File | Change |
|---|---|
| `modules/vpc/` (new) | `versions.tf`, `variables.tf`, `main.tf`, `outputs.tf`: the VPC, internet gateway, subnets, route table and associations |
| `main.tf` | One `module "vpc"` block replaces the five resources, plus `moved` blocks for each one |
| `outputs.tf` | Root outputs now pass the module's outputs through |

## Concepts

**Every folder of `.tf` files is a module.** The one you run `terraform` in is the *root module*. `module "vpc" { source = "./modules/vpc" }` calls a *child module*. The call gives the child its inputs, and the child hands back its outputs as `module.vpc.<output>`.

**A module's interface is its variables and outputs.** Callers shouldn't need to read `main.tf`. Design that interface deliberately:

- **Inputs** describe *what* you want (`cidr_block`, `public_subnets`, `name_prefix`), not how to build it.
- **Outputs** are what other code will need (`vpc_id`, `public_subnet_ids`, `internet_gateway_id`). Lesson 6's web server needs exactly these.
- The module takes `name_prefix` rather than `project_name` + `environment`. That keeps naming policy in the root module, where the decision belongs.

**Modules don't configure providers.** `modules/vpc/versions.tf` says *which* provider it needs, and its version constraint is a floor (`>= 6.0`), not a pin. The root module configures the region and credentials and pins the exact version through the lock file. A module with its own `provider` block can't be used with `for_each`, and it fights the caller over settings. The resources inside also inherit the root's `default_tags`, so the module only sets `Name`.

**Resource names inside a module.** When a module creates exactly one of something, a common convention is to call it `this` (`aws_vpc.this`). Inside the module there's nothing to distinguish it from, and `main` would only mean something from outside.

**Moving resources into a module.** The new addresses are `module.vpc.aws_vpc.this` and so on. Without `moved` blocks, the plan would destroy the whole network and build it again. With them, Terraform moves the state entries instead. The lesson 4 blocks stay: Terraform follows the chain, so someone still on lesson 3's state goes `aws_subnet.public_a → aws_subnet.public["a"] → module.vpc.aws_subnet.public["a"]` in one apply.

## Walkthrough

```bash
git checkout lesson-05-start
# write modules/vpc/, then replace the resources in main.tf with the module call
terraform init        # required: Terraform has to register the new module
terraform plan
```

Coming from lesson 4's applied state, the plan should be:

```
# aws_vpc.main has moved to module.vpc.aws_vpc.this
# aws_subnet.public["a"] has moved to module.vpc.aws_subnet.public["a"]
...
Plan: 0 to add, 0 to change, 0 to destroy.
```

(If something drifted, a resource may also show an in-place update with a `(moved from ...)` note, but the plan must show **0 to destroy**.) If you see `must be replaced` on the VPC, a `moved` block is missing or has a typo. Stop and fix it before you apply.

The course checks this without AWS: a state file with lesson 3 and lesson 4 addresses is planned against this code with credentials skipped, and both come out with nothing destroyed.

## Tradeoffs to discuss

- **When to make a module.** "Will I create this pattern more than once, with different inputs?" If yes, make a module. A module wrapping a single resource with the same arguments adds indirection and gives you nothing. This VPC qualifies: lesson 11 creates one per environment.
- **Local path versus registry versus git source.** `./modules/vpc` is the simplest and versions together with the root. Lesson 6 shows pinning a module to a git tag when other repos want to use it.
- **Why not the community `terraform-aws-modules/vpc` module?** In production you probably should use it: it's battle-tested and covers NAT, IPv6, flow logs and more. Here, writing our own is the point of the lesson.
- **The `moved` blocks pile up.** That's fine for a course. For a module shared across many states, keep them for at least one major version, then remove them in a release note.

## Exercises

1. Add a `tags` input (`map(string)`, default `{}`) to the module and merge it into each resource's tags with `merge()`. Is that better than relying on `default_tags`?
2. Call the module twice in `main.tf` with different `name_prefix` and `cidr_block` values. Plan, look, then remove the second call.
3. Delete one `moved` block and run `plan`. Read exactly what Terraform would destroy.

## Next

[Lesson 6: module composition & versioning](06-module-composition.md)

# Lesson 6: Module composition & versioning

**Start:** `lesson-06-start` · **End:** `lesson-06-end`

## Goal

Add a second module, a small nginx web server, and connect it to the VPC module using only outputs and inputs. Then learn how to version a module so other repositories can depend on it safely.

## What changes

| File | Change |
|---|---|
| `modules/web/` (new) | A security group with separate HTTP ingress and all-egress rule resources, plus an EC2 instance that installs nginx at boot and requires IMDSv2 |
| `main.tf` | `module "web"` takes `vpc_id` and a subnet ID from `module.vpc` |
| `variables.tf` | `web_ami_id` (required, no default) and `web_instance_type` |
| `outputs.tf` | `web_url` |

Cost: one `t3.micro` running while you work through the lesson. That's cents per hour, and it's free-tier eligible in many accounts. Destroy it when you're done.

## Concepts

**Composition means modules connected by data.** The root module is the only place that knows both modules exist:

```hcl
module "web" {
  source    = "./modules/web"
  vpc_id    = module.vpc.vpc_id
  subnet_id = module.vpc.public_subnet_ids["a"]
  ...
}
```

`modules/web` doesn't reach into `modules/vpc`, and it doesn't look the VPC up by name. That keeps each module testable alone (lesson 8), and it lets you hand the web module a VPC built some other way.

**Flat composition beats nesting.** You could call `modules/vpc` from *inside* `modules/web`. Don't. Nested modules hide resources, make outputs harder to reach, and couple the modules' lifecycles. Keep the tree one level deep where you can, and let the root module do the wiring.

**Separate security group rule resources.** `aws_vpc_security_group_ingress_rule` and `aws_vpc_security_group_egress_rule` give each rule its own ID, description and tags, and adding a rule never rewrites the others. The provider docs recommend them over inline `ingress {}` blocks. Mixing the two styles on one group causes the rules to fight each other on every apply.

**Versioning a module.** Our modules live next to the root and version with it. When another repository wants `modules/vpc`, point at a *tag*, never at a branch:

```hcl
module "vpc" {
  source = "git::https://github.com/ethannerone/terraform-fundamentals-course.git//modules/vpc?ref=lesson-06-end"
  ...
}
```

- `//modules/vpc` selects a subdirectory of the repo.
- `?ref=` pins a tag (or a commit SHA). A branch moves under you. A tag doesn't, unless someone deliberately re-tags.
- Modules published to a registry use `version = "~> 1.2"` instead of `?ref`. Follow semantic versioning: a renamed variable or a removed output is a **major** version bump.

**Version constraints in two places.** A module says what it *can* work with (`aws >= 6.0`). The root picks what it *will* use (`~> 6.0` plus the lock file). If modules pinned exact versions, two modules pinning different exact versions could never be used together.

## Walkthrough

```bash
git checkout lesson-06-start
aws ssm get-parameter --name /aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64 \
  --query Parameter.Value --output text           # copy the ami-... into terraform.tfvars as web_ami_id
terraform init                                    # registers modules/web
terraform plan                                    # 5 to add: SG, 2 rules, instance (+ nothing touched in module.vpc)
terraform apply
curl "$(terraform output -raw web_url)"           # wait ~1 minute for nginx to install
terraform destroy
```

## Tradeoffs to discuss

- **`web_ami_id` has no default, on purpose.** AMI IDs differ per region and AWS publishes new ones regularly, so any default would be wrong somewhere and out of date everywhere. But making every user look up an AMI by hand is clumsy. Lesson 7 replaces this variable with a data source, and that brings a new tradeoff of its own.
- **`allowed_http_cidrs` defaults to the whole internet.** That's fine for a public demo page. It's wrong for an admin interface. A secure default would be `[]`, so the caller has to choose. Which default fits a *module*?
- **There's no SSH rule and no key pair.** Use EC2 Instance Connect or SSM Session Manager if you need a shell. Lesson 10 adds a policy that blocks opening port 22 to the internet.
- **Is there a hidden ordering bug?** The instance installs nginx at boot, which needs the internet gateway *route*. Nothing in `module "web"` references the route table association. Look at what Terraform would create in parallel. Lesson 7 is about the dependency graph.

## Exercises

1. Add an `allowed_http_cidrs` variable to the root module and pass it through. Restrict it to your own IP (`curl -s https://checkip.amazonaws.com`) and confirm the page still loads for you.
2. Change `subnet_id` to `module.vpc.public_subnet_ids["b"]`. What does the plan do to the instance, and why?
3. In a scratch directory, write a root module that uses `modules/vpc` from GitHub with `?ref=lesson-06-end`, and run `terraform init` to watch it download.

## Next

[Lesson 7: data sources & the dependency graph](07-data-sources.md)

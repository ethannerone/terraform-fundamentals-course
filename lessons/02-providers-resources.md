# Lesson 2: Terraform fundamentals: providers, resources, plan/apply

**Start:** `lesson-02-start` · **End:** `lesson-02-end`

## Goal

Write your first Terraform configuration: a VPC with one public subnet. Then take it through the core loop: `init → plan → apply → destroy`.

## What you'll build

```
VPC 10.0.0.0/16
├── Internet gateway
├── Public subnet 10.0.1.0/24 (us-east-1a)
└── Route table: 0.0.0.0/0 → internet gateway, associated with the subnet
```

The VPC itself costs nothing. Later lessons put a small web server in this network.

## Concepts

**Provider.** A plugin that knows how to talk to one API. `providers.tf` does two things:

- The `terraform` block declares *which* provider we need (`hashicorp/aws`) and which versions are acceptable. `~> 6.0` means "any 6.x, never 7.0", because major versions can break you.
- The `provider "aws"` block *configures* it: the region, and `default_tags`, which stamps `ManagedBy` and `Course` onto every resource the provider creates.

**Resource.** `resource "<TYPE>" "<NAME>"` declares one piece of infrastructure. Its *address* is `TYPE.NAME`, for example `aws_vpc.main`. The name is yours. It never appears in AWS.

**References build the order.** `vpc_id = aws_vpc.main.id` does two things: it passes the VPC's ID along, and it tells Terraform the subnet depends on the VPC. You never write "create the VPC first". Terraform works out the order from the references.

**The lock file.** `terraform init` writes `.terraform.lock.hcl` with the exact provider version and its checksums. **Commit it**, so everyone and CI run the same provider build. The starter `.gitignore` ignored it, and this lesson fixes that. Because lesson authors and students use different machines, the lock file holds hashes for several platforms:

```bash
terraform providers lock -platform=linux_amd64 -platform=darwin_arm64 \
  -platform=darwin_amd64 -platform=windows_amd64
```

## Walkthrough

```bash
export AWS_PROFILE=tf-course
terraform init          # downloads the AWS provider into .terraform/
terraform fmt           # canonical formatting; run it before every commit
terraform validate      # catches typos and type errors without calling AWS
terraform plan          # shows what would change: "5 to add, 0 to change, 0 to destroy"
terraform apply         # shows the plan again, then asks for "yes"
```

Read the plan before you type `yes`. The symbols matter:

| Symbol | Meaning |
|---|---|
| `+` | create |
| `~` | update in place |
| `-/+` | destroy and re-create (replacement) — the one to watch for |
| `-` | destroy |

After apply, look at what you built:

```bash
terraform state list                 # the five resources Terraform now tracks
terraform state show aws_vpc.main    # every attribute, including the real VPC ID
```

Then change something harmless. Set the VPC's `Name` tag to `tf-fundamentals-vpc-v2`, run `terraform plan`, and notice it's a `~` update, not a replacement. Finally, clean up:

```bash
terraform destroy
```

## Tradeoffs to discuss

- **The region and AZ are hardcoded** (`us-east-1`, `us-east-1a`). That's fine for a first file, but it's wrong for anything reusable. Lesson 3 moves them into variables, and lesson 7 checks the AZ against what AWS reports.
- **The names repeat `tf-fundamentals-`** in four places. That repetition is the reason lesson 3 adds locals.
- **The inline `route {}` block versus a separate `aws_route` resource.** Inline is easier to read. Separate resources are better when other configurations also add routes to the same table. Inline suits us here, but don't mix the two styles on one table.

## Exercises

1. Run `terraform plan` after changing `cidr_block` on the subnet. Why is it a replacement and not an update?
2. Delete the internet gateway in the AWS console, then run `terraform plan`. What does Terraform want to do? (This is *drift*, the subject of lesson 12.)
3. Run `terraform graph | dot -Tsvg > graph.svg` (needs Graphviz) and find the edge from the subnet to the VPC.

## Next

[Lesson 3: variables, outputs, and locals](03-variables-outputs-locals.md)

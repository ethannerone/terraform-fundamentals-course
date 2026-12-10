# Lesson 7: Data sources & the dependency graph

**Start:** `lesson-07-start` · **End:** `lesson-07-end`

## Goal

Let Terraform *read* facts from AWS instead of you hardcoding them, and learn how Terraform decides what runs in what order. Along the way, fix a real ordering bug from lesson 6.

## What changes

| File | Change |
|---|---|
| `main.tf` | `data "aws_ami" "al2023"` replaces the `web_ami_id` variable. `aws_caller_identity` and `aws_region` added. |
| `variables.tf`, `example.tfvars` | `web_ami_id` removed |
| `modules/vpc/main.tf` | `data "aws_availability_zones"` and a `precondition` checking each subnet's AZ |
| `modules/vpc/outputs.tf` | `public_subnet_ids` now reads through the route table associations |
| `outputs.tf` | `deployed_to` (account / region) and `web_ami` |

If your `terraform.tfvars` still sets `web_ami_id`, delete that line. Terraform warns about values for undeclared variables.

## Concepts

**Data sources read, resources manage.** `data "aws_ami" "al2023"` asks AWS for the newest Amazon Linux 2023 image owned by Amazon. Terraform never creates, changes or deletes what a data source finds. Reference it as `data.aws_ami.al2023.id`.

Data sources are read during `plan`, so a plan shows the real values when it can. A data source whose arguments depend on something not yet created is read during apply instead.

**Three data sources worth knowing on day one:**

| Data source | Use |
|---|---|
| `aws_caller_identity` | Which account you're about to change. `deployed_to` shows it on every plan. If it isn't your sandbox, stop. |
| `aws_region` | The provider's region, without passing a variable around. (AWS provider v6 calls the attribute `region`. Older examples use `name`.) |
| `aws_availability_zones` | The AZs this account can use in this region. |

**Preconditions check assumptions before AWS is called:**

```hcl
lifecycle {
  precondition {
    condition     = contains(data.aws_availability_zones.available.names, each.value.az)
    error_message = "Subnet \"a\" uses AZ us-west-2a, which is not available here. ..."
  }
}
```

Set `aws_region = "us-west-2"` but leave the AZs at `us-east-1a` and `us-east-1b`. Lesson 4 would have failed halfway through `apply` with a cryptic API error. Now the plan fails with a clear message.

**The dependency graph.** Terraform builds a graph from references and walks it in parallel, up to 10 operations at once by default. Look at it:

```bash
terraform graph | dot -Tsvg > graph.svg      # needs Graphviz
```

An edge exists **only** where one block references another. That's where lesson 6's bug was hiding:

```
aws_instance.this → subnet_id → aws_subnet.public["a"]
aws_route_table_association.public["a"] → aws_subnet.public["a"]
```

The instance and the association both wait for the subnet, but *not for each other*. Terraform could launch the instance before the subnet's route to the internet exists. Then `dnf install nginx` fails at boot, and the page never comes up. That's a race that happens *sometimes*, which is the worst kind of bug.

**The fix: let the data carry the dependency.** The VPC module now outputs subnet IDs read *through* the associations:

```hcl
value = { for key, assoc in aws_route_table_association.public : key => assoc.subnet_id }
```

It's the same IDs, but anything using them now waits for the associations, and the associations wait for the route table, which holds the internet gateway route. No `depends_on` needed.

**Why not `depends_on = [module.vpc]` on the web module?** It works, but it's coarse. It makes *everything* in the web module wait for *everything* in the VPC module, and it defers the module's data sources to apply time, which makes plans show more `(known after apply)`. Use `depends_on` only for dependencies that no attribute can express, such as an IAM policy that must exist before a service uses it.

## Walkthrough

```bash
git checkout lesson-07-start
terraform plan
terraform output deployed_to          # after apply; or read it in the plan's Outputs section
terraform apply
terraform graph | dot -Tsvg > graph.svg
terraform plan -var 'aws_region=us-west-2'   # watch the precondition fail
terraform destroy
```

## Tradeoffs to discuss

- **`most_recent = true` means the AMI changes under you.** When Amazon publishes a new image, the next `plan` wants to **replace** the web server, even though nobody changed the code. For a stateless demo server, that's arguably good: you're always patched. For anything stateful, it's a nasty surprise. The options are to pin a specific AMI (lesson 6's approach), to ignore AMI changes on the instance, or to roll AMIs deliberately. Lesson 12 deals with this.
- **Data sources need permissions and network access at plan time.** A plan now fails without AWS credentials. Lesson 8's tests avoid that with a mocked provider.
- **Lookups that match more than one thing.** Our AMI filter works with `most_recent`, but a data source like `aws_vpc` *errors* if two VPCs match. Filter on something unique, or pass IDs through outputs as we do between modules.

## Exercises

1. Add a `data "aws_ami"` lookup for the arm64 image and switch the instance to `t4g.micro`. What else has to change?
2. Remove the precondition and plan with a bad AZ. Compare the error you get at apply time with the precondition's message.
3. Find the `aws_route_table_association` edges in `graph.svg`, before and after this lesson's output change.

## Next

[Lesson 8: testing Terraform](08-testing.md)

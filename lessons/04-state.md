# Lesson 4: State management deep dive

**Start:** `lesson-04-start` · **End:** `lesson-04-end`

## Goal

Understand what the state file is, move it from your laptop to S3 with locking, and refactor resources without destroying them.

## What changes

| File | Change |
|---|---|
| `bootstrap/` (new) | A small separate configuration that creates the S3 state bucket: versioned, encrypted, no public access, `prevent_destroy` |
| `backend.tf` (new) | S3 backend with `use_lockfile = true`. The bucket name comes from `backend.hcl`. |
| `backend.hcl.example` (new) | Template for the gitignored `backend.hcl` |
| `variables.tf` | `public_subnet_cidr` and `availability_zone` replaced by a `public_subnets` map, so there are now two subnets |
| `main.tf` | Subnets and route table associations use `for_each`. Two `moved` blocks. |
| `outputs.tf` | `public_subnet_id` becomes `public_subnet_ids` (a map) |

## Concepts

**State is Terraform's memory.** `terraform.tfstate` maps each address in your code (`aws_vpc.main`) to a real object (`vpc-0abc...`), with every attribute Terraform last saw. Without it, Terraform can't tell "create" from "already exists". The state file:

- holds **secrets in plain text** (database passwords, keys). Never commit it. `.gitignore` already excludes it.
- must be **shared** when more than one person or a CI job runs Terraform.
- must be **locked** while someone applies, or two applies can corrupt it.

**Remote state in S3.** The backend block moves state to a bucket. `use_lockfile = true` makes Terraform write a `.tflock` object next to the state while it works. That's S3 native locking, added in Terraform 1.10. Older guides use a DynamoDB table for locking, which is now deprecated.

**The chicken-and-egg problem.** The bucket can't hold the state of the configuration that creates it. `bootstrap/` is a separate configuration with *local* state. You apply it once and keep its `terraform.tfstate` safe, or import the bucket again later if you lose it (lesson 12).

**Partial backend configuration.** Backend blocks can't use variables. Instead, the committed `backend.tf` holds what's the same for everyone (`key`, `encrypt`, `use_lockfile`), and each person passes their own bucket at init time with `-backend-config=backend.hcl`.

**`for_each` over a map.** Every subnet gets a stable address from its key: `aws_subnet.public["a"]`, `aws_subnet.public["b"]`. Removing `"a"` later touches only that subnet. With `count`, the addresses are `[0]` and `[1]`. Removing the first element shifts every later one, and Terraform replaces them all. Prefer `for_each` for anything that isn't truly interchangeable.

**`moved` blocks are refactoring without destruction.** Changing `aws_subnet.public_a` to `aws_subnet.public["a"]` changes the address. Without help, Terraform plans to destroy the old subnet and create a new one. The `moved` block tells Terraform it's the same object, so it updates the state instead.

## Walkthrough

```bash
# 1. Create the state bucket (once)
cd bootstrap
terraform init
terraform apply -var state_bucket_name=yourname-tf-fundamentals-state
cd ..

# 2. Point the main configuration at it
cp backend.hcl.example backend.hcl        # set bucket = "yourname-tf-fundamentals-state"
terraform init -backend-config=backend.hcl
```

If you still have local state from lesson 3, `init` asks: *"Do you want to copy existing state to the new backend?"* Answer `yes`. Then:

```bash
terraform plan
```

If you applied lesson 3, the plan shows the two moves, one new subnet (`b`), and one new association, and nothing destroyed:

```
# aws_subnet.public_a has moved to aws_subnet.public["a"]
Plan: 2 to add, 0 to change, 0 to destroy.
```

Comment out the `moved` blocks and plan again to see what you'd have lost: the old subnet destroyed and re-created.

Useful state commands to try:

```bash
terraform state list
terraform state show 'aws_subnet.public["b"]'
terraform state pull > /tmp/state.json   # read-only copy to inspect; never edit and push it back casually
aws s3api list-object-versions --bucket yourname-tf-fundamentals-state --prefix terraform-fundamentals/
```

Run `apply` in two terminals at once. The second one waits on the lock and then fails with `Error acquiring the state lock`. That's the lock doing its job.

## Tradeoffs to discuss

- **`terraform state mv` versus `moved` blocks.** `state mv` is a one-off command that only fixes *your* state, and nobody reviews it. A `moved` block is code: it goes through review, and it fixes every copy of the state (every environment, every teammate) on their next apply. Prefer `moved`. When can you delete the blocks? Once every state that had the old address has been applied, which is hard to know for a shared module. Lesson 5 keeps them around.
- **The bootstrap state is local.** It's tiny and rarely changes, but it's one more file to keep. An alternative is creating the bucket by hand or with the CLI. That's simpler, but then the bucket's settings aren't in code.
- **One bucket, one key per configuration.** Lesson 11 adds a key per environment. Some teams prefer one bucket per environment or per account for stronger isolation.

## Exercises

1. Remove `b` from `public_subnets`, run `plan`, and confirm only `b`'s two resources are destroyed. Put it back.
2. In `bootstrap/`, try `terraform destroy`. What stops you, and why is that good?
3. Find the previous version of your state file in the S3 console. Lesson 12 restores from one.

## Next

[Lesson 5: writing your first reusable module](05-first-module.md)

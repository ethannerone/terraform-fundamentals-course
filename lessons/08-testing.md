# Lesson 8: Testing Terraform

**Start:** `lesson-08-start` · **End:** `lesson-08-end`

## Goal

Write automated tests that prove the modules do what their interfaces promise, and run them in about a second with no AWS account, using Terraform's built-in `terraform test` and mocked providers.

## What changes

| File | Change |
|---|---|
| `tests/vpc.tftest.hcl` (new) | 4 tests for `modules/vpc`: one subnet per entry, routing, AZ precondition, CIDR validation |
| `tests/web.tftest.hcl` (new) | 3 tests for `modules/web`: IMDSv2, port 80 only, one rule per CIDR, AMI validation |
| `tests/root.tftest.hcl` (new) | 4 tests for the root: module wiring, outputs, naming, input validation |

## Concepts

**The testing ladder**, from cheapest to most realistic:

| Check | Catches | Needs AWS? |
|---|---|---|
| `terraform fmt -check` | Formatting | No |
| `terraform validate` | Syntax, types, bad references | No |
| `terraform test` with **mocks** | Logic: counts, names, wiring, validation, preconditions | **No** |
| `terraform test` with the **real provider** | The API accepts it, and it really works | Yes, and it creates (then destroys) real resources |
| Policy checks on a plan (lesson 10) | Organisation rules | A plan, so yes |

This lesson covers the mocked rung, which gives you the most value per second.

**Anatomy of a test file:**

```hcl
mock_provider "aws" {}            # every aws resource and data source returns fake values

variables { name_prefix = "test" } # inputs shared by every run block

run "creates_one_subnet_per_entry" {
  module { source = "./modules/vpc" }   # test a child module directly (omit to test the root)

  assert {
    condition     = length(aws_subnet.public) == 2
    error_message = "Expected one subnet per entry in public_subnets."
  }
}
```

- Each `run` block is a `plan` or an `apply` (the default). With a mock provider, `apply` is free and fills in computed values such as IDs, so assertions can use them.
- Run blocks execute in order and share state. Each file starts fresh and is destroyed at the end.
- `expect_failures = [var.cidr_block]` turns "this input is rejected" into a passing test. Test that bad input fails, not only that good input works.

**Mocks generate random values, so override what your logic depends on.** A mocked `aws_availability_zones` returns an empty list, and our AZ precondition would reject everything. `override_data` pins it:

```hcl
mock_provider "aws" {
  override_data {
    target = module.vpc.data.aws_availability_zones.available
    values = { names = ["us-east-1a", "us-east-1b", "us-east-1c"] }
  }
}
```

The target is an address relative to the configuration under test. Inside a `module {}` run it's `data.aws_availability_zones.available`. From the root it's `module.vpc.data...`.

**What mocks can't tell you.** They don't know that `t3.micro` exists, that a CIDR overlaps another VPC, or that your IAM user lacks a permission. That's what an occasional real-provider test run is for, in a sandbox account: remove `mock_provider` from a copy of the test file and run it with credentials.

## Walkthrough

```bash
git checkout lesson-08-start
terraform init -backend=false   # tests don't use the backend; this also installs the modules tests call
terraform test
```

```
tests/root.tftest.hcl... pass
tests/vpc.tftest.hcl... pass
tests/web.tftest.hcl... pass
Success! 11 passed, 0 failed.
```

Now prove the tests can fail. In `modules/web/main.tf`, change `http_tokens = "required"` to `"optional"` and run `terraform test` again. `web_server_defaults` fails with *"The instance must require IMDSv2."* Put it back. When this course was written, the tests were checked this way: weakening the IMDSv2 setting and the AZ precondition each made a test fail.

Run one file, or show more detail:

```bash
terraform test -filter=tests/web.tftest.hcl
terraform test -verbose          # prints the plan/state for each run
```

## Tradeoffs to discuss

- **What's worth testing?** Not that Terraform sets `cidr_block` to what you passed. That's testing Terraform. Test *your* logic: `for_each` keys, naming rules, conditional resources, validation and preconditions, and output shapes other code relies on.
- **`keys(output.public_subnet_ids) == ["a", "b"]` is a contract test.** Lesson 6 indexes `["a"]`, so if the output's shape changes, the root breaks. The test catches it in the module first.
- **Mocks versus real infrastructure.** Real-provider tests catch more, but they cost money, take minutes, and can leak resources when a test crashes. A sensible split: mocks on every commit, real tests nightly or before a release.
- **Terratest** (Go) predates `terraform test` and can do more, such as making HTTP requests to the deployed server. It also means a second language and toolchain. Start native and reach for Terratest when you need it.

## Exercises

1. Add a test that `allowed_http_cidrs = []` creates no ingress rules.
2. Add a run with `public_subnets = {}` and `expect_failures`. Which validation fires?
3. Write a test asserting that `web_url` starts with `http://`. Is it a useful test? Why or why not?

## Next

[Lesson 9: CI/CD for Terraform](09-ci-cd.md)

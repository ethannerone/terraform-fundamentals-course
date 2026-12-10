# Lesson 10: Policy as code

**Start:** `lesson-10-start` · **End:** `lesson-10-end`

## Goal

Turn "we don't do that here" into checks that run automatically: Terraform's own conditions inside modules, and organisation-wide rules evaluated against every plan with Open Policy Agent (OPA) and conftest.

## What changes

| File | Change |
|---|---|
| `policy/terraform.rego` (new) | Four rules: no SSH/RDP from the internet, IMDSv2 required, an instance type allowlist, a `Name` tag on everything |
| `policy/terraform_test.rego` (new) | 10 unit tests for those rules |
| `modules/web/main.tf` | A `postcondition`: the instance must get a public IP |
| `main.tf` | A `check` block that warns when the AMI found is over 90 days old |
| `tests/*.tftest.hcl` | Tests for the postcondition and the check |
| `.github/workflows/terraform.yml` | `conftest verify` in `check`. `plan` and `apply` both run `conftest test` on the real plan, and `apply` applies exactly the plan that passed. |

## Two layers of policy

| | Terraform conditions | Policy engine (OPA/conftest, Sentinel) |
|---|---|---|
| Lives in | The module | A separate `policy/` repo or folder, owned by platform/security |
| Knows about | That module's inputs and resources | The whole plan, across all modules |
| Good for | "This module only works if…" | "Nobody in this organisation may…" |
| Example here | The instance needs a public IP | No SSH from `0.0.0.0/0`, anywhere |

You've already used most of Terraform's built-in tools. Here's the whole set:

| Tool | When it runs | On failure |
|---|---|---|
| `validation` on a variable (lesson 3) | Plan, against inputs | Error |
| `precondition` (lesson 7) | Before a resource is planned or applied | Error |
| `postcondition` (this lesson) | After a resource is planned or applied, against `self` | Error |
| `check` block (this lesson) | End of plan and apply | **Warning only** |

The `check` block is the gentle one. An old AMI is worth knowing about, but not worth blocking a deploy over.

## Concepts

**OPA reads the plan as JSON.** `terraform show -json tfplan` produces `resource_changes`: every resource with its `actions` (`create`, `update`, `delete`) and its `after` values. A Rego rule is a query over that JSON:

```rego
deny contains msg if {
	some rc in changes
	rc.type == "aws_instance"
	not imdsv2_required(rc.change.after)
	msg := sprintf("%s: set metadata_options { http_tokens = \"required\" } (IMDSv2).", [rc.address])
}
```

Read it as: *for some change `rc` where the type is `aws_instance` and IMDSv2 isn't required, produce this message.* `conftest test` fails if `deny` holds any messages.

**Why check the plan and not the HCL?** The plan is what will *actually happen*, after variables, modules, `for_each` and defaults are resolved. A rule on HCL text misses a port opened through a variable. A rule on the plan doesn't.

**Policies need tests too.** `policy/terraform_test.rego` feeds hand-written plan fragments to the rules: SSH from the internet is denied, SSH from a `/32` is allowed, deletes are ignored. Run `conftest verify -p policy`. A policy with no tests either blocks good changes or lets bad ones through, and you only find out which in production.

**Sentinel.** HCP Terraform and Terraform Enterprise run [Sentinel](https://developer.hashicorp.com/sentinel) policies natively, with *advisory*, *soft-mandatory* (overridable) and *hard-mandatory* enforcement levels. The ideas are the same: rules over the plan, tested with mocks. If your organisation runs HCP Terraform, use Sentinel there. OPA is used here because it's free, runs anywhere, and also checks Kubernetes, Dockerfiles and more. HCP Terraform supports OPA policy sets too.

## Walkthrough

```bash
git checkout lesson-10-start
conftest verify -p policy                       # policy unit tests: 10 passed
terraform test                                  # 13 passed, including the postcondition and check

terraform plan -out=tfplan
terraform show -json tfplan > plan.json
conftest test plan.json -p policy               # passes
```

Now break a rule. Add an SSH rule to `modules/web/main.tf`:

```hcl
resource "aws_vpc_security_group_ingress_rule" "ssh" {
  security_group_id = aws_security_group.this.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "tcp"
  from_port         = 22
  to_port           = 22
  tags              = { Name = "ssh" }
}
```

Plan, convert to JSON, and run `conftest test` again:

```
FAIL - plan.json - main - module.web.aws_vpc_security_group_ingress_rule.ssh: SSH/RDP must not be open to 0.0.0.0/0. ...
```

In CI, this fails the `plan` job on the pull request, so it never gets near `master`. Remove the rule.

## Tradeoffs to discuss

- **Where policies live.** Here they're in the same repo, so whoever changes the infrastructure can also change the rules. Real organisations keep policies in a separate repo owned by the security or platform team and pull them in during CI (`conftest pull`).
- **Hard failure or warning?** Every rule here is `deny`. conftest also supports `warn`. Use `warn` while rolling out a new rule, so teams can fix things before it starts blocking.
- **The tag rule is strict.** It requires a `Name` on *every* taggable resource, including security group rules. Is that useful or noise? Policies that people find pointless train them to look for loopholes.
- **The allowlist hardcodes instance types.** A rule like "no instance over $X/month" would be better, but it needs pricing data. Tools like Infracost can feed cost estimates into the same policy step.

## Exercises

1. Write a rule that requires every S3 bucket to have a matching `aws_s3_bucket_public_access_block`, plus tests for it. Run it against a plan of `bootstrap/`.
2. Change the instance type rule from `deny` to `warn` and see how `conftest test` output changes.
3. Make the `check` block fail by overriding `creation_date` in a test (see `warns_about_an_old_ami`). Then run a real `plan` with a deliberately old AMI filter. Where does the warning appear?

## Next

[Lesson 11: multi-environment patterns](11-multi-environment.md)

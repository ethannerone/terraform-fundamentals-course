# Lesson 9: CI/CD for Terraform

**Start:** `lesson-09-start` · **End:** `lesson-09-end`

## Goal

Make GitHub run the checks from lessons 2–8 on every change, show a plan on every pull request, and apply merged changes after a human approves. All of it without storing a single AWS key in GitHub.

## What changes

| File | Change |
|---|---|
| `.github/workflows/terraform.yml` (new) | Three jobs: `check` (always), `plan` (pull requests), `apply` (pushes to `master`, approval required) |
| `.tflint.hcl` (new) | tflint with the Terraform and AWS rule sets |
| `bootstrap/github_oidc.tf` (new) | GitHub's OIDC identity provider and a role only this repo can assume |
| `bootstrap/variables.tf`, `outputs.tf` | `github_repository` input, `github_actions_role_arn` output |

## The pipeline

```
push / PR ──► check: fmt · validate · tflint · terraform test      (no AWS, every time)
                │
                ├─ PR ────► plan  (OIDC → AWS, plan into the job summary)
                │
                └─ master ► apply (waits for approval on the "sandbox" environment, then applies)
```

`plan` and `apply` skip themselves until you set the repository variables below. A fork of this course gets a green `check` job with no setup at all.

## Concepts

**Fail fast, cheapest first.** `check` needs no credentials and finishes in under a minute. Formatting and test failures should never cost you an AWS API call or a reviewer's attention.

**tflint catches what `validate` can't.** `validate` checks that the code is *well-formed*. tflint checks that it's *sensible*: unused variables, deprecated syntax, and with the AWS rule set, values AWS would reject, such as `instance_type = "t3.mircro"`. Run it locally the same way CI does:

```bash
tflint --init && tflint --recursive
```

**OIDC instead of access keys.** The old way was to create an IAM user, put its keys into GitHub secrets, and hope they never leak or need rotating. The modern way:

1. AWS trusts GitHub's OIDC issuer (`token.actions.githubusercontent.com`). That's `aws_iam_openid_connect_provider` in `bootstrap/`.
2. A job with `permissions: id-token: write` asks GitHub for a signed token describing *exactly* who it is, for example `repo:you/terraform-fundamentals-course:pull_request`.
3. `aws-actions/configure-aws-credentials` swaps that token for credentials that expire within the hour.
4. The role's trust policy decides which tokens are accepted. Ours accepts only two subjects: pull requests in *this* repository, and jobs running in *this* repository's `sandbox` environment.

**Approval gates with environments.** The `apply` job declares `environment: sandbox`. In the repository settings, give that environment *required reviewers*, and every apply then waits for a human to click Approve. The `:environment:sandbox` subject in the trust policy means code that bypasses the environment can't assume the role at all.

**Never run two applies at once.** `concurrency: terraform-apply` with `cancel-in-progress: false` queues applies. Cancelling an apply halfway leaves half-made changes, and the state lock keeps two from running together anyway. The concurrency setting turns that error into a polite queue.

## Walkthrough

```bash
# 1. Create the CI role (needs IAM permissions in your sandbox account)
cd bootstrap
terraform apply \
  -var state_bucket_name=yourname-tf-fundamentals-state \
  -var github_repository=you/terraform-fundamentals-course
terraform output github_actions_role_arn
cd ..
```

2. In GitHub, open **Settings → Secrets and variables → Actions → Variables** and add:

   | Variable | Value |
   |---|---|
   | `AWS_ROLE_ARN` | the output above |
   | `AWS_REGION` | `us-east-1` |
   | `TF_STATE_BUCKET` | your state bucket name |

   These are *variables*, not secrets. None of them is sensitive, and that's the point of OIDC.

3. Under **Settings → Environments**, create `sandbox` and add yourself as a required reviewer.
4. Open a pull request that changes a tag. Watch `check`, then `plan`, and read the plan in the run summary.
5. Merge it. `apply` waits for your approval, then applies.

## Tradeoffs to discuss

- **`PowerUserAccess` is too broad for anything real.** It's acceptable in a throwaway sandbox account where the blast radius is the sandbox. In a real account, write a policy for exactly the services this configuration manages (EC2, VPC, S3 state), and consider separate plan (read-only) and apply roles.
- **Re-plan at apply time or apply the reviewed plan?** We plan again on `master`, so what's applied can differ from what the PR showed if something changed in between. Saving the PR's plan file and applying exactly that is stricter, but a saved plan goes stale quickly. Many teams use HCP Terraform or Atlantis to manage this.
- **`plan -lock=false` on pull requests** stops PR plans from blocking each other or a running apply. The cost is that a PR plan might read state mid-apply. That's acceptable for a preview, and never acceptable for an apply.
- **Pin versions everywhere.** The workflow pins Terraform `1.17.3`, tflint `v0.66.0` and the AWS rule set `0.50.0`, so CI doesn't break when a tool releases. The actions are pinned to major tags (`@v7`). Pinning to a commit SHA is stricter still, and supply-chain-conscious teams do that.

## Exercises

1. Break the formatting of `main.tf` (add spaces before an `=`), push a branch, and watch `check` fail at the first step.
2. Add `instance_type = "t3.mircro"` as the default in `modules/web/variables.tf` and run `tflint --recursive`. What does it say?
3. Read the trust policy in the IAM console. Then try to assume the role from your laptop with `aws sts assume-role`. Why does it fail?

## Next

[Lesson 10: policy as code](10-policy-as-code.md)

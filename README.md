# Terraform Fundamentals with Claude Code

Companion repo for the YouTube course **Terraform Fundamentals with Claude Code** — Course 1 of a four-part series (Terraform Fundamentals → Deploying Vibely to AWS with Terraform → Vault Fundamentals → Securing Vibely in Production with Vault).

Every lesson also has a written guide in [`lessons/`](lessons/), so the course works as a self-paced text course too.

This repo is a single, evolving sandbox project. Instead of a separate folder per lesson, the same Terraform configuration grows lesson over lesson, and every lesson's starting and ending state is marked with a git tag so you can jump to exactly where a video begins or ends.

## What you build

```
modules/vpc   VPC, public subnets across AZs, internet gateway, routing
modules/web   nginx on EC2 (IMDSv2, no SSH), security group rules
bootstrap/    versioned + encrypted S3 state bucket, GitHub OIDC roles
envs/         dev and prod: one root module, separate state
tests/        13 terraform tests on a mocked AWS provider (no account needed)
policy/       OPA/conftest rules on the plan, with their own unit tests
.github/      lint → test → policy-checked plan on PRs → approved dev → prod; nightly drift check
```

Try it without an AWS account:

```bash
terraform init -backend=false && terraform test
```

## Cloud provider

This course uses **AWS** as the sandbox provider throughout — on purpose. Course 2 deploys a real app (Vibely) to AWS, so everything you learn here transfers directly instead of needing to re-learn a different provider's quirks later.

## How to follow along

Each lesson has a `lesson-NN-start` and `lesson-NN-end` tag.

```bash
git fetch --tags
git checkout lesson-03-start   # see the repo exactly as the video begins
git checkout lesson-03-end     # see the finished result
```

## Lesson index

| # | Lesson | Tags |
|---|---|---|
| 1 | [Course & environment setup](lessons/01-course-setup.md) | `lesson-01-start` / `lesson-01-end` |
| 2 | [Terraform fundamentals: providers, resources, plan/apply](lessons/02-providers-resources.md) | `lesson-02-start` / `lesson-02-end` |
| 3 | [Variables, outputs, and locals](lessons/03-variables-outputs-locals.md) | `lesson-03-start` / `lesson-03-end` |
| 4 | [State management deep dive](lessons/04-state.md) | `lesson-04-start` / `lesson-04-end` |
| 5 | [Writing your first reusable module](lessons/05-first-module.md) | `lesson-05-start` / `lesson-05-end` |
| 6 | [Module composition & versioning](lessons/06-module-composition.md) | `lesson-06-start` / `lesson-06-end` |
| 7 | [Data sources & the dependency graph](lessons/07-data-sources.md) | `lesson-07-start` / `lesson-07-end` |
| 8 | [Testing Terraform](lessons/08-testing.md) | `lesson-08-start` / `lesson-08-end` |
| 9 | [CI/CD for Terraform](lessons/09-ci-cd.md) | `lesson-09-start` / `lesson-09-end` |
| 10 | [Policy as code](lessons/10-policy-as-code.md) | `lesson-10-start` / `lesson-10-end` |
| 11 | [Multi-environment patterns](lessons/11-multi-environment.md) | `lesson-11-start` / `lesson-11-end` |
| 12 | [Debugging drift & state corruption + wrap-up](lessons/12-drift-and-wrap-up.md) | `lesson-12-start` / `lesson-12-end` |

Each lesson has a written guide in [`lessons/`](lessons/). Tags are added lesson by lesson as the course is produced.

## Requirements

- [Terraform](https://developer.hashicorp.com/terraform/install) 1.10 or newer
- An AWS account with a dedicated sandbox/learning IAM user (do not use root credentials or a production AWS account)
- [Claude Code](https://claude.com/claude-code)
- Optional, for lessons 7–10: [Graphviz](https://graphviz.org/) (`terraform graph`), [tflint](https://github.com/terraform-linters/tflint), [conftest](https://www.conftest.dev/)

## Working with Claude Code in this repo

See [`CLAUDE.md`](./CLAUDE.md) for the conventions Claude Code follows in this project — path structure, naming, and how lessons are tagged. This file is itself covered on screen in Lesson 1.

## License

MIT — see [`LICENSE`](./LICENSE). Use any of this code freely in your own projects.

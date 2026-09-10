# Terraform Fundamentals with Claude Code

Companion repo for the YouTube course **Terraform Fundamentals with Claude Code** — Course 1 of a four-part series (Terraform Fundamentals → Deploying Vibely to AWS with Terraform → Vault Fundamentals → Securing Vibely in Production with Vault).

This repo is a single, evolving sandbox project. Instead of a separate folder per lesson, the same Terraform configuration grows lesson over lesson, and every lesson's starting and ending state is marked with a git tag so you can jump to exactly where a video begins or ends.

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
|---|--------|------|
| 1 | Course & environment setup | `lesson-01-start` / `lesson-01-end` |
| 2 | Terraform fundamentals: providers, resources, plan/apply | — |
| 3 | Variables, outputs, and locals | — |
| 4 | State management deep dive | — |
| 5 | Writing your first reusable module | — |
| 6 | Module composition & versioning | — |
| 7 | Data sources & the dependency graph | — |
| 8 | Testing Terraform | — |
| 9 | CI/CD for Terraform | — |
| 10 | Policy as code | — |
| 11 | Multi-environment patterns | — |
| 12 | Debugging drift & state corruption + wrap-up | — |

Tags are added lesson by lesson as the course is produced.

## Requirements

- [Terraform](https://developer.hashicorp.com/terraform/install) (latest stable)
- An AWS account with a dedicated sandbox/learning IAM user (do not use root credentials or a production AWS account)
- [Claude Code](https://claude.com/claude-code)

## Working with Claude Code in this repo

See [`CLAUDE.md`](./CLAUDE.md) for the conventions Claude Code follows in this project — path structure, naming, and how lessons are tagged. This file is itself covered on screen in Lesson 1.

## License

MIT — see [`LICENSE`](./LICENSE). Use any of this code freely in your own projects.

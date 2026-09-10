# Project conventions for Claude Code

This file is read by Claude Code at the start of every session in this repo. It exists so Claude Code (and any viewer following along) understands the conventions here without re-explaining them every lesson. This file itself is shown on screen and explained in Lesson 1 — it's as much a teaching artifact as it is configuration.

## What this repo is

A single, evolving Terraform sandbox built over the course of "Terraform Fundamentals with Claude Code." It is not a collection of separate lesson folders — it's one project that grows in place, lesson by lesson, with git tags marking each lesson's start/end state.

## Cloud provider

AWS only. Use the `aws` Terraform provider. Do not introduce other providers unless a lesson explicitly calls for it (none do in this course).

## Conventions Claude Code should follow here

- **Never hardcode credentials, account IDs, or ARNs.** Use variables, and reference the AWS profile via the `AWS_PROFILE` environment variable — never inline access keys anywhere, including in examples or comments.
- **Prefer explicit over clever.** This is teaching code recorded on camera. Favor readable, conventional Terraform over terse or advanced syntax tricks, even when a shorter version exists. A viewer needs to follow the "why," not just the "what."
- **Every resource needs a `Name` tag** (and `ManagedBy = "terraform"`, `Course = "terraform-fundamentals"`) so sandbox resources are easy to identify and safe to tear down later.
- **Match the lesson's scope.** When asked to build something for "this lesson," only build what that lesson covers — don't pre-build features from a later lesson, even if it seems more "complete." Half of this course's teaching value is watching a design evolve incrementally.
- **When producing something imperfect or debatable, don't self-correct silently.** Leave room for on-camera critique — flag tradeoffs in a comment or in your response rather than picking one silently, so there's something real to review together.
- **File layout stays flat and conventional** at the repo root: `providers.tf`, `variables.tf`, `outputs.tf`, `main.tf`, and a `modules/` directory once lesson 5 introduces modules. Don't introduce a different structure (e.g. `environments/`, `stacks/`) unless a specific lesson calls for it.

## Lesson tagging

After each lesson is recorded and the repo reflects its finished state, tag it:

```bash
git tag lesson-NN-end
git tag lesson-(NN+1)-start   # identical commit, marks where the next lesson begins
git push --tags
```

## Commit style

Plain, descriptive commit messages tied to the lesson, e.g. `lesson-05: extract vpc module`. No AI-attribution footers in commit messages — keep the repo history clean and readable for viewers who clone it.

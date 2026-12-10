# Lesson 1: Course & environment setup

**Start:** `lesson-01-start` · **End:** `lesson-01-end`

## Goal

Get a working toolchain and a safe AWS sandbox before writing any Terraform, and understand how this repo is organised.

## 1. Install the tools

| Tool | Why | Check |
|---|---|---|
| [Terraform](https://developer.hashicorp.com/terraform/install) 1.10 or newer | Everything in the course. 1.10 adds S3 native state locking (lesson 4). | `terraform version` |
| [AWS CLI v2](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html) | Creating credentials profiles and poking at what Terraform built | `aws --version` |
| [Claude Code](https://claude.com/claude-code) | Pair-programming partner for every lesson | `claude --version` |
| git | Moving between lesson tags | `git --version` |

## 2. Make a sandbox AWS identity

Never follow a course with root credentials or a production account.

1. Use a dedicated AWS account if you can (AWS Organizations makes a new one free). Otherwise, a fresh account used only for learning.
2. In IAM Identity Center (preferred) or IAM, create a user for this course. `PowerUserAccess` is enough for lessons 2–8; lesson 9 also needs IAM permissions to create a GitHub OIDC role.
3. Configure a named profile and select it with an environment variable:

   ```bash
   aws configure sso --profile tf-course     # or: aws configure --profile tf-course
   export AWS_PROFILE=tf-course
   aws sts get-caller-identity               # proves the profile works
   ```

Terraform's AWS provider reads `AWS_PROFILE` on its own. That is why no file in this repo ever contains a key, an account ID, or a profile name.

4. Set a billing alarm or an AWS Budget of a few dollars. Every lesson ends with `terraform destroy`, but a forgotten instance still costs money.

## 3. How this repo works

- **One project that grows.** There is no `lesson-03/` folder. The same files at the repo root change lesson by lesson.
- **Tags mark every lesson.** `git checkout lesson-05-start` shows the repo exactly as lesson 5 begins. `lesson-05-end` shows the finished result. `git diff lesson-05-start lesson-05-end` is the whole lesson in one view.
- **`CLAUDE.md` is the contract with Claude Code.** It tells Claude Code the conventions: AWS only, no hardcoded credentials, a `Name` tag on every resource, stay inside the current lesson's scope, and flag tradeoffs instead of silently picking one. Read it now. It is short.

## 4. Try it

```bash
git clone https://github.com/ethannerone/terraform-fundamentals-course.git
cd terraform-fundamentals-course
git fetch --tags
git tag                      # every lesson's start and end
git checkout lesson-02-start
claude                       # start Claude Code in the repo; it reads CLAUDE.md automatically
```

Ask Claude Code: *"Summarise the conventions in CLAUDE.md and tell me what lesson 2 will build."* If it names the conventions back to you, the setup is done.

## Next

[Lesson 2: providers, resources, plan/apply](02-providers-resources.md)

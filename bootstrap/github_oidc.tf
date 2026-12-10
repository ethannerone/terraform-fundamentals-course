# Lets GitHub Actions in one repository assume an AWS role with short-lived credentials.
# No AWS access keys are stored in GitHub. Skipped unless github_repository is set.

resource "aws_iam_openid_connect_provider" "github" {
  count = var.github_repository == null ? 0 : 1

  url            = "https://token.actions.githubusercontent.com"
  client_id_list = ["sts.amazonaws.com"]

  tags = {
    Name = "github-actions"
  }
}

data "aws_iam_policy_document" "github_trust" {
  count = var.github_repository == null ? 0 : 1

  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.github[0].arn]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    # Only pull request plans and jobs in the "sandbox" (dev) or "production" (prod, lesson 11)
    # environments, from this one repository.
    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:sub"
      values = [
        "repo:${var.github_repository}:pull_request",
        "repo:${var.github_repository}:environment:sandbox",
        "repo:${var.github_repository}:environment:production",
      ]
    }
  }
}

resource "aws_iam_role" "github_actions" {
  count = var.github_repository == null ? 0 : 1

  name               = "tf-fundamentals-github-actions"
  assume_role_policy = data.aws_iam_policy_document.github_trust[0].json

  tags = {
    Name = "tf-fundamentals-github-actions"
  }
}

# Broad on purpose for a sandbox account: everything except IAM and account management.
# Scope this down for anything real (see lesson 9, "Tradeoffs").
resource "aws_iam_role_policy_attachment" "github_actions_power_user" {
  count = var.github_repository == null ? 0 : 1

  role       = aws_iam_role.github_actions[0].name
  policy_arn = "arn:aws:iam::aws:policy/PowerUserAccess"
}

# Read-only role for the nightly drift check (lesson 12). It can be assumed by workflows
# running on the default branch, which is safe because it can't change anything.
data "aws_iam_policy_document" "github_drift_trust" {
  count = var.github_repository == null ? 0 : 1

  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.github[0].arn]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:sub"
      values   = ["repo:${var.github_repository}:ref:refs/heads/master"]
    }
  }
}

resource "aws_iam_role" "github_drift" {
  count = var.github_repository == null ? 0 : 1

  name               = "tf-fundamentals-github-drift"
  assume_role_policy = data.aws_iam_policy_document.github_drift_trust[0].json

  tags = {
    Name = "tf-fundamentals-github-drift"
  }
}

resource "aws_iam_role_policy_attachment" "github_drift_read_only" {
  count = var.github_repository == null ? 0 : 1

  role       = aws_iam_role.github_drift[0].name
  policy_arn = "arn:aws:iam::aws:policy/ReadOnlyAccess"
}

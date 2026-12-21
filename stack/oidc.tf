resource "aws_iam_openid_connect_provider" "github" {
  url            = "https://token.actions.githubusercontent.com"
  client_id_list = ["sts.amazonaws.com"]
}

data "aws_iam_policy_document" "ci_plan_trust" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.github.arn]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringLike"
      variable = "token.actions.githubusercontent.com:sub"
      values   = ["repo:${var.github_repo}:*"]
    }
  }
}

resource "aws_iam_role" "ci_plan" {
  name               = "smol-ivan-infra-ci-plan"
  assume_role_policy = data.aws_iam_policy_document.ci_plan_trust.json
}

resource "aws_iam_role_policy_attachment" "ci_plan_read_only" {
  role       = aws_iam_role.ci_plan.name
  policy_arn = "arn:aws:iam::aws:policy/ReadOnlyAccess"
}

locals {
  state_object_arn = "arn:aws:s3:::${local.state_bucket_name}/${var.state_key}"
  lockfile_arn     = "${local.state_object_arn}.tflock"
}

# Terraform's S3 lockfile: the plan job must create and delete it.
data "aws_iam_policy_document" "ci_plan_lock" {
  statement {
    sid       = "WriteStateLockfile"
    effect    = "Allow"
    actions   = ["s3:PutObject", "s3:DeleteObject"]
    resources = [local.lockfile_arn]
  }
}

resource "aws_iam_role_policy" "ci_plan_lock" {
  name   = "state-lockfile"
  role   = aws_iam_role.ci_plan.id
  policy = data.aws_iam_policy_document.ci_plan_lock.json
}

# Other apps keep plaintext secrets in their state files. ReadOnlyAccess would
# let this role read them, so explicit denies take precedence.
data "aws_iam_policy_document" "ci_plan_deny" {
  statement {
    sid           = "DenyReadingOtherStates"
    effect        = "Deny"
    actions       = ["s3:GetObject"]
    not_resources = [local.state_object_arn, local.lockfile_arn]
  }

  statement {
    sid       = "DenyReadingSecrets"
    effect    = "Deny"
    actions   = ["secretsmanager:GetSecretValue"]
    resources = ["*"]
  }

  statement {
    sid    = "DenySSMOutsideShared"
    effect = "Deny"
    actions = [
      "ssm:GetParameter",
      "ssm:GetParameters",
      "ssm:GetParametersByPath",
    ]
    not_resources = ["arn:aws:ssm:*:${local.account_id}:parameter/shared/*"]
  }
}

resource "aws_iam_role_policy" "ci_plan_deny" {
  name   = "deny-sensitive-reads"
  role   = aws_iam_role.ci_plan.id
  policy = data.aws_iam_policy_document.ci_plan_deny.json
}

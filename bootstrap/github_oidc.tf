# Le dice a AWS que confie en los tokens que firma GitHub Actions.
resource "aws_iam_openid_connect_provider" "github" {
  url            = "https://token.actions.githubusercontent.com"
  client_id_list = ["sts.amazonaws.com"]
}

# Dos roles: un pull request solo puede leer; solo main puede cambiar AWS.
# "sub" identifica que repositorio y que evento pide entrar.
locals {
  pipeline_roles = {
    plan  = "repo:${var.github_repository}:pull_request"
    apply = "repo:${var.github_repository}:ref:refs/heads/main"
  }
}

# Politica de confianza: QUIEN puede asumir cada rol.
data "aws_iam_policy_document" "trust" {
  for_each = local.pipeline_roles

  statement {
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
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:sub"
      values   = [each.value]
    }
  }
}

# El nombre empieza con "github-" a proposito: el pipeline solo administra
# roles "infant-care-log-*", asi que no puede darse mas permisos a si mismo.
resource "aws_iam_role" "pipeline" {
  for_each = local.pipeline_roles

  name               = "github-${var.project}-${each.key}"
  assume_role_policy = data.aws_iam_policy_document.trust[each.key].json
}

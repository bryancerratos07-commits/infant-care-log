# Politicas de permisos: QUE puede hacer cada rol una vez dentro.
# Casi todo se limita a recursos cuyo nombre empieza con el del proyecto.
locals {
  account = data.aws_caller_identity.current.account_id

  function_arn  = "arn:aws:lambda:${var.region}:${local.account}:function:${var.project}-*"
  table_arn     = "arn:aws:dynamodb:${var.region}:${local.account}:table/${var.project}-*"
  parameter_arn = "arn:aws:ssm:${var.region}:${local.account}:parameter/${var.project}/*"
  log_group_arn = "arn:aws:logs:${var.region}:${local.account}:log-group:/aws/lambda/${var.project}-*"
  app_role_arn  = "arn:aws:iam::${local.account}:role/${var.project}-*"
  budget_arn    = "arn:aws:budgets::${local.account}:budget/${var.project}-*"

  state_key = "infra/terraform.tfstate"
}

# Lectura: la usan los dos roles, porque "apply" tambien compara antes de cambiar.
data "aws_iam_policy_document" "read" {
  statement {
    sid       = "ListStateBucket"
    actions   = ["s3:ListBucket"]
    resources = [aws_s3_bucket.state.arn]
  }

  statement {
    sid       = "ReadState"
    actions   = ["s3:GetObject"]
    resources = ["${aws_s3_bucket.state.arn}/${local.state_key}"]
  }

  # No incluye dynamodb:GetItem, Query ni Scan: el pipeline ve la
  # configuracion de la tabla, nunca los datos del bebe.
  statement {
    sid = "ReadProjectResources"
    actions = [
      "lambda:Get*",
      "lambda:List*",
      "dynamodb:Describe*",
      "dynamodb:ListTagsOfResource",
      "ssm:GetParameter",
      "ssm:GetParameters",
      "ssm:ListTagsForResource",
      "logs:ListTagsForResource",
      "iam:GetRole",
      "iam:GetRolePolicy",
      "iam:ListRolePolicies",
      "iam:ListAttachedRolePolicies",
      "iam:ListInstanceProfilesForRole",
      "budgets:ViewBudget",
      "budgets:ListTagsForResource",
    ]
    resources = [
      local.function_arn,
      local.table_arn,
      local.parameter_arn,
      local.log_group_arn,
      local.app_role_arn,
      local.budget_arn,
    ]
  }

  # AWS no permite limitar estas dos acciones a un recurso concreto.
  statement {
    sid       = "ListOnly"
    actions   = ["ssm:DescribeParameters", "logs:DescribeLogGroups"]
    resources = ["*"]
  }
}

# Escritura: solo para el rol "apply".
data "aws_iam_policy_document" "write" {
  statement {
    sid       = "WriteState"
    actions   = ["s3:PutObject"]
    resources = ["${aws_s3_bucket.state.arn}/${local.state_key}"]
  }

  # El bloqueo es un archivo .tflock que se crea al empezar y se borra al final.
  statement {
    sid       = "LockState"
    actions   = ["s3:GetObject", "s3:PutObject", "s3:DeleteObject"]
    resources = ["${aws_s3_bucket.state.arn}/${local.state_key}.tflock"]
  }

  statement {
    sid = "ManageFunction"
    actions = [
      "lambda:CreateFunction",
      "lambda:DeleteFunction",
      "lambda:UpdateFunctionCode",
      "lambda:UpdateFunctionConfiguration",
      "lambda:PutFunctionConcurrency",
      "lambda:DeleteFunctionConcurrency",
      "lambda:CreateFunctionUrlConfig",
      "lambda:UpdateFunctionUrlConfig",
      "lambda:DeleteFunctionUrlConfig",
      "lambda:AddPermission",
      "lambda:RemovePermission",
      "lambda:TagResource",
      "lambda:UntagResource",
    ]
    resources = [local.function_arn]
  }

  statement {
    sid = "ManageTable"
    actions = [
      "dynamodb:CreateTable",
      "dynamodb:UpdateTable",
      "dynamodb:DeleteTable",
      "dynamodb:UpdateContinuousBackups",
      "dynamodb:UpdateTimeToLive",
      "dynamodb:TagResource",
      "dynamodb:UntagResource",
    ]
    resources = [local.table_arn]
  }

  statement {
    sid = "ManageParameters"
    actions = [
      "ssm:PutParameter",
      "ssm:DeleteParameter",
      "ssm:AddTagsToResource",
      "ssm:RemoveTagsFromResource",
    ]
    resources = [local.parameter_arn]
  }

  statement {
    sid = "ManageLogs"
    actions = [
      "logs:CreateLogGroup",
      "logs:DeleteLogGroup",
      "logs:PutRetentionPolicy",
      "logs:DeleteRetentionPolicy",
      "logs:TagResource",
      "logs:UntagResource",
    ]
    resources = [local.log_group_arn]
  }

  statement {
    sid = "ManageAppRole"
    actions = [
      "iam:CreateRole",
      "iam:DeleteRole",
      "iam:UpdateRole",
      "iam:UpdateAssumeRolePolicy",
      "iam:PutRolePolicy",
      "iam:DeleteRolePolicy",
      "iam:TagRole",
      "iam:UntagRole",
    ]
    resources = [local.app_role_arn]
  }

  # Permite entregar el rol de la aplicacion a Lambda, y a ningun otro servicio.
  statement {
    sid       = "PassAppRoleToLambda"
    actions   = ["iam:PassRole"]
    resources = [local.app_role_arn]

    condition {
      test     = "StringEquals"
      variable = "iam:PassedToService"
      values   = ["lambda.amazonaws.com"]
    }
  }

  statement {
    sid = "ManageBudget"
    actions = [
      "budgets:ModifyBudget",
      "budgets:TagResource",
      "budgets:UntagResource",
    ]
    resources = [local.budget_arn]
  }
}

resource "aws_iam_role_policy" "read" {
  for_each = aws_iam_role.pipeline

  name   = "read"
  role   = each.value.id
  policy = data.aws_iam_policy_document.read.json
}

resource "aws_iam_role_policy" "write" {
  name   = "write"
  role   = aws_iam_role.pipeline["apply"].id
  policy = data.aws_iam_policy_document.write.json
}

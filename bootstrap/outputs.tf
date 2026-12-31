# Valores que se copian a las variables de GitHub Actions. No son secretos.
output "state_bucket" {
  value = aws_s3_bucket.state.bucket
}

output "plan_role_arn" {
  value = aws_iam_role.pipeline["plan"].arn
}

output "apply_role_arn" {
  value = aws_iam_role.pipeline["apply"].arn
}

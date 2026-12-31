# Datos de la cuenta con la que iniciaste sesion (se usa su ID de 12 digitos).
data "aws_caller_identity" "current" {}

# Bucket para el estado de infra/. Los nombres de S3 son unicos en todo el
# mundo; agregar el ID de la cuenta evita choques.
resource "aws_s3_bucket" "state" {
  bucket = "${var.project}-tfstate-${data.aws_caller_identity.current.account_id}"

  # Terraform se niega a borrar el bucket: perder el estado es muy costoso.
  lifecycle {
    prevent_destroy = true
  }
}

# Guarda versiones anteriores para recuperar un estado danado.
resource "aws_s3_bucket_versioning" "state" {
  bucket = aws_s3_bucket.state.id

  versioning_configuration {
    status = "Enabled"
  }
}

# Borra versiones viejas a los 30 dias para que no se acumule almacenamiento.
resource "aws_s3_bucket_lifecycle_configuration" "state" {
  bucket     = aws_s3_bucket.state.id
  depends_on = [aws_s3_bucket_versioning.state]

  rule {
    id     = "expire-old-versions"
    status = "Enabled"

    filter {}

    noncurrent_version_expiration {
      noncurrent_days = 30
    }
  }
}

# Impide que el bucket se haga publico, incluso por error.
resource "aws_s3_bucket_public_access_block" "state" {
  bucket = aws_s3_bucket.state.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

terraform {
  # 1.11 es la primera version donde el bloqueo nativo de S3 es estable.
  required_version = ">= 1.11"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }

  # Sin bloque "backend": este stack crea el bucket del estado, asi que su
  # propio estado no puede vivir ahi todavia. Se guarda en tu laptop.
}

provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Project   = var.project
      ManagedBy = "terraform"
    }
  }
}

variable "region" {
  description = "Unica region de AWS que usa el proyecto."
  type        = string
  default     = "us-east-1"
}

variable "project" {
  description = "Prefijo del nombre de todos los recursos."
  type        = string
  default     = "infant-care-log"
}

variable "github_repository" {
  description = "Repositorio como lo escribe GitHub en el token OIDC: DUENO@ID/REPO@ID."
  type        = string
  default     = "bryancerratos07-commits@333455570/infant-care-log@1514068487"
}

variable "project_id" {
  description = "ID del proyecto de Google Cloud"
  type        = string
}

variable "region" {
  description = "Region donde se despliega todo"
  type        = string
  default     = "us-central1"
}

variable "db_tier" {
  description = "Tamano de la instancia de Cloud SQL (el mas pequeno para un ejercicio)"
  type        = string
  default     = "db-f1-micro"
}

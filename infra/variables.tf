variable "aws_account_id" {
  description = "Cuenta AWS donde se aprovisiona el ambiente."
  type        = string
  nullable    = false

  validation {
    condition     = can(regex("^[0-9]{12}$", var.aws_account_id))
    error_message = "Indica los 12 dígitos de la cuenta AWS."
  }
}

variable "environment" {
  description = "Ambiente de este estado Terraform. El diario de Ohio se aprovisiona en prod."
  type        = string
  nullable    = false

  validation {
    condition     = contains(["prod", "test"], var.environment)
    error_message = "Selecciona prod o test."
  }
}

variable "project" {
  description = "Prefijo de nombres y etiqueta Project."
  type        = string
  nullable    = false

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,30}[a-z0-9]$", var.project))
    error_message = "Usa de 3 a 32 caracteres en minúsculas, números o guiones, empezando por una letra y terminando en letra o número."
  }
}

variable "owner" {
  description = "Equipo responsable para la etiqueta Owner."
  type        = string
  nullable    = false
}

variable "cost_center" {
  description = "Centro de costos para la etiqueta CostCenter."
  type        = string
  nullable    = false
}

variable "assets_bucket_name" {
  description = "Nombre globalmente único del bucket privado S3 de este ambiente."
  type        = string
  nullable    = false
}

variable "cognito_callback_urls" {
  description = "URLs HTTPS aprobadas para el retorno del cliente de Cognito."
  type        = list(string)
  nullable    = false

  validation {
    condition = length(var.cognito_callback_urls) > 0 && alltrue([
      for url in var.cognito_callback_urls : can(regex("^https://[^ /]+(/[^ ]*)?$", url))
    ])
    error_message = "Indica al menos una URL de retorno HTTPS."
  }
}

variable "lambda_packages" {
  description = "Rutas de los ZIP locales y sus handlers, producidos por la aplicación."
  type = object({
    api      = object({ filename = string, handler = string })
    pago     = object({ filename = string, handler = string })
    hacienda = object({ filename = string, handler = string })
    nike     = object({ filename = string, handler = string })
    gatorade = object({ filename = string, handler = string })
  })
  nullable = false
}

variable "web_acl_arn" {
  description = "ARN del WAFv2 existente con ámbito CLOUDFRONT, aportado por Nike."
  type        = string
  nullable    = false
}

variable "logging_bucket_domain" {
  description = "Dominio del bucket existente para la entrega estándar legacy de CloudFront."
  type        = string
  nullable    = false
}

variable "cloudfront_distribution_id" {
  description = "ID emitido por esta distribución para concederle kms:Decrypt. Se incorpora después de crear CloudFront."
  type        = string
  default     = null

  validation {
    condition     = var.cloudfront_distribution_id == null || can(regex("^[A-Z0-9]+$", var.cloudfront_distribution_id))
    error_message = "Especifica el ID de la distribución CloudFront del ambiente."
  }
}

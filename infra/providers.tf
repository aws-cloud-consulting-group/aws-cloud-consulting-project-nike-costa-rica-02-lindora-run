provider "aws" {
  region              = local.primary_region
  allowed_account_ids = [var.aws_account_id]
}

provider "aws" {
  alias               = "recovery"
  region              = local.recovery_region
  allowed_account_ids = [var.aws_account_id]
}

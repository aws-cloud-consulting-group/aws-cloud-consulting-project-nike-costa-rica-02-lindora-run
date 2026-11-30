locals {
  primary_region  = "us-east-1"
  recovery_region = "us-east-2"
  production      = var.environment == "prod"
  prefix          = "${var.project}-${var.environment}"
  account_root    = "arn:aws:iam::${var.aws_account_id}:root"

  tags = {
    Project     = var.project
    Environment = var.environment
    Owner       = var.owner
    CostCenter  = var.cost_center
  }

  connectors = toset(["pago", "hacienda", "nike", "gatorade"])
  functions  = setunion(["api"], local.connectors)
  function_names = {
    for name in local.functions : name => "${local.prefix}-${name}"
  }
  lambda_log_names = {
    for name, function_name in local.function_names : name => "/aws/lambda/${function_name}"
  }

  api_name              = "${local.prefix}-runner-api"
  api_log_name          = "/aws/apigateway/${local.api_name}/default"
  logs_arn_prefix       = "arn:aws:logs:${local.primary_region}:${var.aws_account_id}:log-group:"
  assets_arn            = "arn:aws:s3:::${var.assets_bucket_name}"
  primary_tables        = { state = "${local.prefix}-state", journal = "${local.prefix}-journal" }
  recovery_table        = "${local.prefix}-journal-recovery"
  recovery_table_config = local.production ? { journal = local.recovery_table } : {}

  # Los nombres de los consumidores se conocen antes de crear la clave.
  key_admin = {
    Sid       = "DelegateKeyAdministration"
    Effect    = "Allow"
    Principal = { AWS = local.account_root }
    Action = [
      "kms:CancelKeyDeletion", "kms:DescribeKey", "kms:DisableKey*", "kms:EnableKey*",
      "kms:Get*", "kms:List*", "kms:PutKeyPolicy", "kms:ScheduleKeyDeletion",
      "kms:TagResource", "kms:UntagResource", "kms:UpdateKeyDescription",
    ]
    Resource = "*"
  }

  dynamodb_key_usage = {
    for region, tables in {
      (local.primary_region)  = values(local.primary_tables)
      (local.recovery_region) = [local.recovery_table]
      } : region => [
      {
        Sid       = "DelegateDynamoDBKeyUsage"
        Effect    = "Allow"
        Principal = { AWS = local.account_root }
        Action    = ["kms:Encrypt", "kms:Decrypt", "kms:ReEncrypt*", "kms:GenerateDataKey*"]
        Resource  = "*"
        Condition = {
          StringEquals = {
            "kms:ViaService"                                  = "dynamodb.${region}.amazonaws.com"
            "kms:EncryptionContext:aws:dynamodb:tableName"    = tables
            "kms:EncryptionContext:aws:dynamodb:subscriberId" = var.aws_account_id
          }
        }
      },
      {
        Sid       = "DelegateDynamoDBGrants"
        Effect    = "Allow"
        Principal = { AWS = local.account_root }
        Action    = "kms:CreateGrant"
        Resource  = "*"
        Condition = {
          StringEquals = { "kms:ViaService" = "dynamodb.${region}.amazonaws.com" }
          Bool         = { "kms:GrantIsForAWSResource" = "true" }
        }
      },
    ]
  }

  primary_key_usage = [
    {
      Sid       = "AllowRegionalLogs"
      Effect    = "Allow"
      Principal = { Service = "logs.${local.primary_region}.amazonaws.com" }
      Action    = ["kms:Encrypt", "kms:Decrypt", "kms:ReEncrypt*", "kms:GenerateDataKey*", "kms:DescribeKey"]
      Resource  = "*"
      Condition = {
        ArnEquals = {
          "kms:EncryptionContext:aws:logs:arn" = [
            for name in concat(values(local.lambda_log_names), [local.api_log_name]) : "${local.logs_arn_prefix}${name}"
          ]
        }
      }
    },
    {
      Sid       = "DelegateAssetsKeyUsage"
      Effect    = "Allow"
      Principal = { AWS = local.account_root }
      Action    = ["kms:Decrypt", "kms:GenerateDataKey"]
      Resource  = "*"
      Condition = {
        StringEquals = { "kms:ViaService" = "s3.${local.primary_region}.amazonaws.com" }
        ArnLike      = { "kms:EncryptionContext:aws:s3:arn" = [local.assets_arn, "${local.assets_arn}/*"] }
      }
    },
    {
      Sid       = "DelegateQueueKeyUsage"
      Effect    = "Allow"
      Principal = { AWS = local.account_root }
      Action    = ["kms:Decrypt", "kms:GenerateDataKey"]
      Resource  = "*"
      Condition = {
        StringEquals = { "kms:ViaService" = "sqs.${local.primary_region}.amazonaws.com" }
      }
    },
  ]

  cloudfront_key_usage = var.cloudfront_distribution_id == null ? [] : [
    {
      Sid       = "AllowCloudFrontOriginDecrypt"
      Effect    = "Allow"
      Principal = { Service = "cloudfront.amazonaws.com" }
      Action    = "kms:Decrypt"
      Resource  = "*"
      Condition = {
        StringEquals = {
          "AWS:SourceArn" = "arn:aws:cloudfront::${var.aws_account_id}:distribution/${var.cloudfront_distribution_id}"
        }
      }
    },
  ]
}

module "keys" {
  source = "git::https://github.com/marcor0311/aws-cloud-consultant-baseline-modules.git//aws/kms?ref=eb5613c604ac7ff7de47a23abf8431f338f63cd8"

  alias_name              = "alias/${local.prefix}-regional"
  description             = "Cifrado regional de ${local.prefix}"
  deletion_window_in_days = 30
  policy_json = jsonencode({
    Version = "2012-10-17"
    Statement = concat(
      [local.key_admin],
      local.primary_key_usage,
      local.dynamodb_key_usage[local.primary_region],
      local.cloudfront_key_usage,
    )
  })
  tags = local.tags
}

module "recovery_key" {
  source   = "git::https://github.com/marcor0311/aws-cloud-consultant-baseline-modules.git//aws/kms?ref=eb5613c604ac7ff7de47a23abf8431f338f63cd8"
  for_each = local.recovery_table_config

  providers = { aws = aws.recovery }

  alias_name              = "alias/${local.prefix}-recovery"
  description             = "Cifrado del diario de recuperacion de ${local.prefix}"
  deletion_window_in_days = 30
  policy_json = jsonencode({
    Version   = "2012-10-17"
    Statement = concat([local.key_admin], local.dynamodb_key_usage[local.recovery_region])
  })
  tags = local.tags
}

module "assets" {
  source = "git::https://github.com/marcor0311/aws-cloud-consultant-baseline-modules.git//aws/s3?ref=eb5613c604ac7ff7de47a23abf8431f338f63cd8"

  bucket_name        = var.assets_bucket_name
  kms_key_arn        = module.keys.key_arn
  versioning_enabled = true
  tags               = local.tags
}

module "edge_web" {
  source = "git::https://github.com/marcor0311/aws-cloud-consultant-baseline-modules.git//aws/cloudfront?ref=eb5613c604ac7ff7de47a23abf8431f338f63cd8"

  origin_domain_name    = module.assets.bucket_regional_domain_name
  origin_bucket_arn     = module.assets.bucket_arn
  web_acl_arn           = var.web_acl_arn
  logging_bucket_domain = var.logging_bucket_domain
  price_class           = "PriceClass_All"
  tags                  = local.tags

  depends_on = [module.assets]
}

module "identity" {
  source = "git::https://github.com/marcor0311/aws-cloud-consultant-baseline-modules.git//aws/cognito?ref=eb5613c604ac7ff7de47a23abf8431f338f63cd8"

  name                = "${local.prefix}-identity"
  callback_urls       = var.cognito_callback_urls
  mfa                 = "OPTIONAL"
  self_sign_up        = true
  deletion_protection = true
  tags                = local.tags
}

module "state_store" {
  source   = "git::https://github.com/marcor0311/aws-cloud-consultant-baseline-modules.git//aws/dynamodb?ref=eb5613c604ac7ff7de47a23abf8431f338f63cd8"
  for_each = local.primary_tables

  table_name                  = each.value
  partition_key               = { name = "recordId", type = "S" }
  sort_key                    = null
  billing_mode                = "PAY_PER_REQUEST"
  deletion_protection_enabled = true
  kms_key_arn                 = module.keys.key_arn
  tags                        = local.tags
}

module "recovery_journal" {
  source   = "git::https://github.com/marcor0311/aws-cloud-consultant-baseline-modules.git//aws/dynamodb?ref=eb5613c604ac7ff7de47a23abf8431f338f63cd8"
  for_each = local.recovery_table_config

  providers = { aws = aws.recovery }

  table_name                  = each.value
  partition_key               = { name = "recordId", type = "S" }
  sort_key                    = null
  billing_mode                = "PAY_PER_REQUEST"
  deletion_protection_enabled = true
  kms_key_arn                 = module.recovery_key[each.key].key_arn
  tags                        = local.tags
}

module "queues" {
  source   = "git::https://github.com/marcor0311/aws-cloud-consultant-baseline-modules.git//aws/sqs?ref=eb5613c604ac7ff7de47a23abf8431f338f63cd8"
  for_each = local.connectors

  name                       = "${local.prefix}-${each.key}"
  visibility_timeout_seconds = 180
  max_receive_count          = 5
  kms_key_arn                = module.keys.key_arn
  tags                       = local.tags
}

module "app_logs" {
  source   = "git::https://github.com/marcor0311/aws-cloud-consultant-baseline-modules.git//aws/cloudwatch-logs?ref=eb5613c604ac7ff7de47a23abf8431f338f63cd8"
  for_each = local.lambda_log_names

  name              = each.value
  retention_in_days = 30
  kms_key_arn       = module.keys.key_arn
  tags              = local.tags
}

module "roles" {
  source   = "git::https://github.com/marcor0311/aws-cloud-consultant-baseline-modules.git//aws/iam?ref=eb5613c604ac7ff7de47a23abf8431f338f63cd8"
  for_each = local.function_names

  role_name      = each.value
  queue_arns     = [module.queues[each.key == "api" ? "pago" : each.key].queue_arn]
  log_group_arns = [module.app_logs[each.key].log_group_arn]
  dynamodb_table_arns = each.key == "api" ? concat(
    [for table in values(module.state_store) : table.table_arn],
    [for table in values(module.recovery_journal) : table.table_arn],
  ) : [module.state_store["state"].table_arn]
  kms_key_arns   = [module.keys.key_arn]
  s3_object_arns = []
  tags           = local.tags
}

module "api_compute" {
  source = "git::https://github.com/marcor0311/aws-cloud-consultant-baseline-modules.git//aws/lambda?ref=eb5613c604ac7ff7de47a23abf8431f338f63cd8"

  function_name  = local.function_names["api"]
  filename       = var.lambda_packages.api.filename
  handler        = var.lambda_packages.api.handler
  runtime        = "python3.12"
  memory_size    = 512
  timeout        = 10
  role_arn       = module.roles["api"].role_arn
  log_group_name = module.app_logs["api"].log_group_name
  environment_variables = merge(
    {
      STATE_TABLE_NAME   = module.state_store["state"].table_name
      JOURNAL_TABLE_NAME = module.state_store["journal"].table_name
    },
    local.production ? {
      RECOVERY_JOURNAL_TABLE_NAME = module.recovery_journal["journal"].table_name
      RECOVERY_REGION             = local.recovery_region
    } : {},
  )
  tags = local.tags
}

module "runner_api" {
  source = "git::https://github.com/marcor0311/aws-cloud-consultant-baseline-modules.git//aws/api-gateway?ref=eb5613c604ac7ff7de47a23abf8431f338f63cd8"

  name                 = local.api_name
  lambda_function_arn  = module.api_compute.function_arn
  routes               = ["POST /inscripciones", "POST /pagos"]
  authorization_type   = "JWT"
  authorization_scopes = []
  jwt = {
    issuer   = module.identity.issuer_url
    audience = [module.identity.client_id]
  }
  access_log_retention_days = 30
  log_kms_key_arn           = module.keys.key_arn
  tags                      = local.tags
}

module "integration_workers" {
  source   = "git::https://github.com/marcor0311/aws-cloud-consultant-baseline-modules.git//aws/lambda?ref=eb5613c604ac7ff7de47a23abf8431f338f63cd8"
  for_each = local.connectors

  function_name  = local.function_names[each.key]
  filename       = var.lambda_packages[each.key].filename
  handler        = var.lambda_packages[each.key].handler
  runtime        = "python3.12"
  memory_size    = 512
  timeout        = 25
  role_arn       = module.roles[each.key].role_arn
  log_group_name = module.app_logs[each.key].log_group_name
  environment_variables = {
    QUEUE_URL        = module.queues[each.key].queue_url
    STATE_TABLE_NAME = module.state_store["state"].table_name
  }
  tags = local.tags
}

module "integration_workflow" {
  source = "git::https://github.com/marcor0311/aws-cloud-consultant-baseline-modules.git//aws/step-functions?ref=eb5613c604ac7ff7de47a23abf8431f338f63cd8"

  name                 = "${local.prefix}-integration"
  lambda_function_arns = [for worker in values(module.integration_workers) : worker.function_arn]
  log_level            = "ERROR"
  log_retention_days   = 30
  definition = jsonencode({
    StartAt        = "SeleccionarConector"
    TimeoutSeconds = 100
    States = merge({
      SeleccionarConector = {
        Type = "Choice"
        Choices = [
          for connector in sort(tolist(local.connectors)) : {
            Variable     = "$.connector"
            StringEquals = connector
            Next         = "Sondear-${connector}"
          }
        ]
        Default = "ConectorNoValido"
      }
      ConectorNoValido = { Type = "Fail", Error = "InvalidConnector" }
      VerificarResultado = {
        Type = "Choice"
        Choices = [{
          Variable     = "$.status"
          StringEquals = "OK"
          Next         = "Completado"
        }]
        Default = "FalloDeSondeo"
      }
      Completado    = { Type = "Pass", Result = { status = "OK" }, End = true }
      FalloDeSondeo = { Type = "Fail", Error = "ConnectorPollingFailed" }
      },
      {
        for connector, worker in module.integration_workers : "Sondear-${connector}" => {
          Type           = "Task"
          Resource       = "arn:aws:states:::lambda:invoke"
          TimeoutSeconds = 30
          Parameters     = { FunctionName = worker.function_arn, Payload = {} }
          ResultSelector = { "status.$" = "$.Payload.status" }
          Next           = "VerificarResultado"
          Retry = [{
            ErrorEquals = [
              "Lambda.ServiceException", "Lambda.AWSLambdaException",
              "Lambda.SdkClientException", "Lambda.TooManyRequestsException",
            ]
            IntervalSeconds = 2
            BackoffRate     = 2
            MaxAttempts     = 2
          }]
        }
      },
    )
  })
  tags = local.tags
}

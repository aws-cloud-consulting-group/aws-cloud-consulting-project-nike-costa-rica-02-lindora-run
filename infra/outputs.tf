output "api_endpoint" {
  description = "URL base del API HTTP regional."
  value       = module.runner_api.api_endpoint
}

output "identity" {
  description = "Configuración pública de Cognito para el cliente web."
  value = {
    user_pool_id = module.identity.user_pool_id
    client_id    = module.identity.client_id
    issuer_url   = module.identity.issuer_url
  }
}

output "edge_web" {
  description = "Distribución HTTPS, bucket privado y declaración de acceso OAC requerida en su política."
  value = {
    distribution_id         = module.edge_web.distribution_id
    url                     = "https://${module.edge_web.domain_name}/index.html"
    assets_bucket           = module.assets.bucket_id
    origin_policy_statement = module.edge_web.origin_policy_statement
  }
}

output "state_store" {
  description = "Tablas por región. El diario de Ohio aparece en producción."
  value = {
    (local.primary_region) = {
      for id, table in module.state_store : id => { name = table.table_name, arn = table.table_arn }
    }
    (local.recovery_region) = {
      for id, table in module.recovery_journal : id => { name = table.table_name, arn = table.table_arn }
    }
  }
}

output "queues" {
  description = "Colas fuente y DLQ por conector, para operación y diagnóstico."
  value = {
    for connector, queue in module.queues : connector => {
      queue_url = queue.queue_url
      queue_arn = queue.queue_arn
      dlq_url   = queue.dead_letter_queue_url
      dlq_arn   = queue.dead_letter_queue_arn
    }
  }
}

output "integration_workflow_arn" {
  description = "ARN para iniciar ejecuciones asistidas de Step Functions con un operador autorizado."
  value       = module.integration_workflow.state_machine_arn
}

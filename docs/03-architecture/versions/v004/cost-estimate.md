# Estimación inicial de costos — aws-cloud-consulting-project-nike-costa-rica-02-lindora-run

- Presupuesto: 3000.00 USD por mes
- Región: `us-east-1`

El precio en USD lo calcula FinOps con AWS Pricing; aquí se fijan los volúmenes de uso que lo determinan.

## Supuestos de consumo

| Recurso | Métrica | Cantidad | Unidad |
| --- | --- | --- | --- |
| assets | storage | 5 | GB-month |
| assets | requests | 50000 | requests/month |
| assets | requests | 50000 | requests/month |
| assets | data_transfer_out | 5 | GB/month |
| identity | monthly-active-users | 1000 | MAU/month |
| identity | verification-email | 1000 | messages/month |
| runner-api | api_requests | 50000 | requests/month |
| runner-api | data_transfer_out | 5 | GB/month |
| api-compute | invocations | 50000 | requests/month |
| api-compute | compute_duration | 5000000 | milliseconds/month |
| integration-workers | invocations | 50000 | requests/month |
| integration-workers | compute_duration | 5000000 | milliseconds/month |
| queues | standard-requests | 50000 | requests/month |
| state-store | write_requests | 50000 | operations/month |
| state-store | table_storage | 5 | GB-month |
| state-store | pitr_storage | 5 | GB-month |
| state-store | read_requests | 50000 | operations/month |
| state-store | data_transfer_out | 5 | GB/month |
| keys | customer_managed_keys | 2 | keys/month |
| keys | api_requests | 50000 | requests/month |
| app-logs | log_ingestion | 5 | GB/month |
| app-logs | archive_storage | 5 | GB-month |
| edge-web | https-requests | 50000 | requests/month |
| edge-web | viewer-data-transfer-out | 5 | GB/month |
| integration-workflow | state-transitions | 1000 | transitions/month |
| integration-workflow | log-ingestion | 5 | GB/month |
| integration-workflow | log-storage | 5 | GB-month |
| integration-workflow | traces-recorded | 1000 | traces/month |

## Bloqueos para FinOps

- Ninguno.

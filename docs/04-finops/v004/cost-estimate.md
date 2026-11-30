# Estimación de costos AWS (arquitectura v004)

- Región: `us-east-1`
- Fuente de precios: tarifas públicas de AWS Price List del catálogo de baselines (cotizadas el 2026-11-27)
- Subtotal mensual: USD 10.42
- Presupuesto mensual: USD 3000.00
- Resultado: within_budget
- Cobertura: 73% de los recursos

| Recurso | Dimensión | Consumo mensual | USD/mes |
| --- | --- | --- | --- |
| assets | s3-standard-storage | 5 GB-month | 0.12 |
| assets | s3-write | 50000 requests/month | 0.25 |
| assets | s3-read | 50000 requests/month | 0.02 |
| assets | s3-egress | 5 GB/month | 0.45 |
| identity | cognito-mau | 1000 MAU/month | sin tarifa en el catálogo |
| identity | cognito-verification-email | 1000 messages/month | sin tarifa en el catálogo |
| runner-api | http-api-requests | 50000 requests/month | 0.05 |
| runner-api | internet-egress | 5 GB/month | 0.45 |
| api-compute | lambda-requests | 50000 requests/month | 0.01 |
| api-compute | lambda-x86-compute | 5000000 milliseconds/month | 0.04 |
| integration-workers | lambda-requests | 50000 requests/month | 0.01 |
| integration-workers | lambda-x86-compute | 5000000 milliseconds/month | 0.04 |
| queues | sqs-standard-requests | 50000 requests/month | 0.02 |
| state-store | ddb-write | 50000 operations/month | 0.03 |
| state-store | ddb-storage | 5 GB-month | 0.00 |
| state-store | ddb-pitr | 5 GB-month | 1.00 |
| state-store | ddb-read | 50000 operations/month | 0.01 |
| state-store | interregion-transfer | 5 GB/month | sin tarifa en el catálogo |
| keys | kms-keys | 2 keys/month | 2.00 |
| keys | kms-requests | 50000 requests/month | 0.15 |
| app-logs | logs-ingest | 5 GB/month | 2.50 |
| app-logs | logs-storage | 5 GB-month | 0.15 |
| edge-web | cdn-https-requests | 50000 requests/month | 0.05 |
| edge-web | cdn-viewer-egress | 5 GB/month | 0.42 |
| integration-workflow | workflow-transitions | 1000 transitions/month | sin tarifa en el catálogo |
| integration-workflow | workflow-log-ingestion | 5 GB/month | 2.50 |
| integration-workflow | workflow-log-storage | 5 GB-month | 0.15 |
| integration-workflow | workflow-traces | 1000 traces/month | sin tarifa en el catálogo |

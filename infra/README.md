# Infraestructura de inscripciones y pagos

Este módulo raíz aprovisiona un ambiente, `test` o `prod`, en Virginia
(`us-east-1`). Producción añade un diario independiente y su clave KMS en
Ohio (`us-east-2`). Usa estados separados para cada ambiente.

## Insumos

- Ajusta los valores de ejemplo de `terraform.tfvars` a la cuenta, el ambiente,
  el nombre globalmente único del bucket y las URLs HTTPS aprobadas de Cognito.
  Git ignora `*.tfvars`.
- Suministra los cinco ZIP Python 3.12 para x86_64 y sus handlers. Terraform
  calcula el hash de los ZIP locales al planificar. Conserva los mismos
  archivos para aplicar.
- Nike debe aportar una ACL WAFv2 global y el dominio de un bucket existente
  compatible con la entrega estándar legacy de CloudFront. Ambos valores del
  ejemplo son ficticios. El rol que aprovisiona la infraestructura también
  necesita los permisos KMS e IAM correspondientes.

## Validación local

Desde `infra/` ejecuta estos comandos. La validación estática usa los módulos
y el proveedor instalados.

```sh
terraform fmt
terraform init -backend=false
terraform validate
```

## Integraciones

El cliente web recibe el emisor y el ID de cliente de Cognito desde el output
`identity`. El API valida JWT y expone `POST /inscripciones` y `POST /pagos`.
El contrato del módulo API reserva CORS para una revisión posterior. El dominio
de la interfaz OAuth alojada también queda pendiente.

La Lambda de entrada recibe los nombres de las tablas de estado y diario de
Virginia. En producción recibe además el nombre del diario de Ohio y su región.
El perfil IAM exige una cola para ese rol, por lo que conserva el permiso
residual de consumo sobre la cola de pago. La Lambda de entrada carece de URL
de cola en su configuración. Cada worker recibe la URL de su propia cola y
puede escribir en la tabla de estado del ambiente.

Un operador autorizado puede iniciar Step Functions con una entrada técnica
como `{"connector":"pago"}`. Los valores admitidos son `pago`, `hacienda`,
`nike` y `gatorade`. El flujo invoca el ZIP del conector con un objeto vacío.
El worker sondea su cola mediante el SDK y devuelve un resultado técnico con
`status` igual a `OK` cuando termina. El flujo limita los reintentos de
invocación transitorios. Mantén datos de negocio, personales y fiscales fuera
de la entrada, el resultado y los errores de cada ejecución.

## Publicación en CloudFront

Después de crear la distribución, usa el valor `edge_web.distribution_id` en
`cloudfront_distribution_id` para conceder `kms:Decrypt` a esa distribución en
la siguiente actualización. Esto evita una dependencia circular al crear la
distribución, el bucket de origen y su clave.

La entrega desde el bucket está bloqueada por el contrato del módulo S3 fijado.
Ese módulo es dueño de la política del bucket y solo admite la denegación de
HTTP. Para habilitar OAC, el módulo S3 necesita una entrada que le permita
incorporar `edge_web.origin_policy_statement` en esa misma política. La URL
del output apunta a `/index.html` porque el módulo CloudFront carece de una
entrada para configurar el objeto raíz.

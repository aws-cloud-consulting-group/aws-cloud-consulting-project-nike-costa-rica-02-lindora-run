# Decisiones de arquitectura

## ADR-001 — Acceso de corredores

Combinar Sitio estático y Serverless con API del catálogo. Servir la web pública de corredores en español con CloudFront global y origen S3 privado con OAC. El navegador se autentica contra Cognito web-app y llama al HTTP API JWT regional con emisor y audiencia propios. Verificar token_use y sub en la función. El WAF, el bucket de logs legacy, la confirmación de URLs finales y la prueba del flujo nativo y la habilitación de CORS condicionan la activación. REQ-001, 003, 004, 010–011 y 013.

Alternativas: CloudFront regional con OAC y S3 privado; OAuth de código con interfaz alojada de Cognito; Web de tres capas con ALB y ECS

Trade-offs: La cobertura global evita restringir la selección de puntos de presencia y se validará desde Costa Rica. Ambos perfiles exigen WAF global y logging legacy.; Cognito alojado exige un dominio que debe aportar el consumidor. Con SRP el desarrollador gestiona sesión, verificación y recuperación en la web.; ALB y ECS añadirían certificado y red sin aportar el origen estático acordado.

## ADR-002 — Inscripción y cobros

Relacionar la inscripción adulta con el pago en CRC mediante identificador estable e idempotente. La app crea la intención y abre la pantalla del proveedor. El proveedor gestiona los datos de tarjeta y banca. Si falla, la intención permanece pendiente. El resultado final se verifica contra el proveedor, con reintento idempotente y objetivo de conciliación del 99 %. El webhook queda pendiente porque el emisor no está acreditado para JWT o SigV4. REQ-001, 004 y 006.

Alternativas: Webhook directo autenticado por el proveedor; HTTP API IAM para integración entre sistemas; Consulta REST y conciliación

Trade-offs: El API JWT exige autorización en todas sus rutas. No se dispone de autorización compatible de webhook confirmada por el proveedor.; SigV4 solo es viable si el proveedor lo soporta y aporta identidad autorizada. Se conserva la conciliación REST, cuya periodicidad automática queda pendiente por productor y lectura.

## ADR-003 — Colas de integraciones

Combinar Serverless por eventos con SQS Standard cifrado, Step Functions Standard y Lambda ZIP. Mantener una cola y DLQ por destino. Una ejecución acotada iniciada por operador autorizado invoca los ZIP por IAM. Cada ZIP recibe y confirma solo su lote mediante SDK. Evitar que la máquina reciba datos de negocio. Para pago y Hacienda se conserva HTTPS. Nike requiere API privada por VPN. Gatorade requiere SQL Server por VPN en una dirección con los campos de REQ-009 y objetivo de cinco minutos al haber conectividad. Productores, agenda y permisos para estado autoritativo quedan pendientes. REQ-006–010 y 013.

Alternativas: Mapeo directo de Lambda al baseline SQS; EventBridge custom-bus con destinos SQS o Lambda; Procesamiento síncrono en el API

Trade-offs: El catálogo excluye el mapeo directo en AWS Emulator 1.0.385. La invocación por Step Functions y el sondeo desde ZIP requieren validar identidad de invocación, lotes, límites y reintentos.; EventBridge resuelve encaminamiento por patrón, sujeto a un publicador autorizado. No aporta agenda, permisos a la aplicación ni enlace VPN.; Las colas aíslan fallas de terceros. La entrega al menos una vez exige idempotencia de cada efecto, visibilidad suficiente y tratamiento explícito de DLQ.

## ADR-004 — Diario y recuperación

Mantener DynamoDB On Demand con PITR por tabla y almacenamiento multi-AZ regional. Antes de confirmar datos críticos de control de la aplicación, registrar el mismo evento canónico de manera condicional en el diario separado de Virginia y Ohio. Si un diario falla, conservar el estado pendiente y reconciliar mediante el identificador estable. Probar fallos durante escrituras parciales, cobros o comprobantes ya aceptados por terceros, replay, reconstrucción y recuperación regional. REQ-004, 005 y 010.

Alternativas: DynamoDB Global Tables; RDS PostgreSQL Multi-AZ; Restauración local con PITR

Trade-offs: El módulo DynamoDB no crea réplicas globales. La réplica asíncrona tampoco demuestra pérdida cero para confirmaciones.; RDS Multi-AZ no resuelve por sí solo recuperación interregional ni conserva acceso SQL Server a Gatorade. PITR local mitiga errores de datos, mientras la recuperación completa y el RPO no crítico siguen sujetos a verificación.; La doble escritura aumenta latencia y puede degradar la confirmación durante falla regional. El diario por sí solo no acredita el RTO de 60 min, el RPO de 5 min ni el SLO de 99,9 %.

## ADR-005 — Uso para FinOps

Usar el tope AWS aprobado de USD 3.000 mensuales durante dos meses, con alertas 75 % y 90 %. Separar producción, pruebas y alistamiento previo en Virginia, Ohio de recuperación y audiencia de CloudFront. La referencia de campaña deriva 158.000 visitas del 18-ene al 17-feb y 168.000 del 18-feb al 17-mar, aplicando 5.000 diarias y sustituyendo los días especiales del alcance. La fecha de cierre de inscripciones no cierra las consultas. Visitas, concurrencia y usuarios diarios ayudan a dimensionar pruebas y no se convierten a solicitudes, bytes ni MAU sin mediciones. REQ-002, 003, 010–012, 015–016.

Alternativas: Separar campaña por período y ambiente; Una única carga mensual de referencia

Trade-offs: Preservar por separado el alistamiento de pruebas y la duración real antes de la campaña. Las proyecciones de reutilización son escenarios de rendimiento, sin meses financiados adicionales.; FinOps debe cerrar cantidades pendientes con telemetría y mapear los dos períodos operativos al ciclo de facturación. Imputar cada grupo de logs, clave, y flujo de transferencia al origen que corresponda una sola vez.; El contrato tipado obliga a declarar us-east-1 como región de paquete. La huella global de CloudFront queda en sus atributos. Ohio se distingue en la nota de recuperación del recurso y los supuestos de uso. No sumar su consumo a Virginia.

## ADR-006 — Operación y cierre

Aislar producción y pruebas en la propiedad AWS de Nike y limitar Ohio a recuperación. Pruebas el 22 dic 2026 y entrega productiva documentada el 15 ene 2027. Operar del 18 ene al 17 mar inclusive y cerrar inscripciones el 21 feb a las 09:00 CR. Correlacionar monitoreo sin PII y separar disponibilidad propia de fallas de terceros. Exportar a Nike, validar integridad y eliminación de copias y retirar recursos al finalizar. Revisar con Andrés y requerir aceptación escrita de Mariana. REQ-004, 011 y 013–017.

Alternativas: Operación continua para futuras campañas; Campaña acotada con infraestructura reutilizable

Trade-offs: Conservar los procedimientos y patrones reutilizables. Las proyecciones a 3, 6 y 12 meses no financian recursos activos tras el cierre.; Medir p95, continuidad, RTO y RPO, recuperación de confirmaciones y métricas de las cuatro integraciones. Incorporar acompañamiento y escalamiento de REQ-014. La aceptación exige seguridad sin hallazgos altos o críticos.

## ADR-007 — Pruebas de aceptación

Acordar con Andrés protocolos y evidencias para 1.800 usuarios simultáneos durante dos horas con p95 menor a 2 s, disponibilidad mensual propia de 99,9 %, y RTO de 60 min y RPO de 5 min no crítico ante falla regional. Probar pérdida cero de operaciones críticas, corte de cada proveedor, restauración, replay sin duplicados, filtro de Gatorade, seguridad, exportación y retiro. Usar datos ficticios con el desarrollador en los cuatro conectores. REQ-003–010, 011, 013–014 y 017.

Alternativas: Pruebas aisladas por componente; Pruebas por flujo con fallos inducidos y recuperación

Trade-offs: Los ensayos por componente permiten adelantar pruebas con servicios simulados. La aceptación requiere además flujos completos con los proveedores y conectividad autorizada.; Las fechas de pico requieren acompañamiento y congelamiento de cambios con interrupción visible. Coordinar equipos, ventanas y escalamiento antes del lanzamiento.

# Registro de decisiones arquitectónicas

| ADR | Contexto y alternativas consideradas | Decisión y justificación | Consecuencia, riesgo y condición de reconsideración |
|---|---|---|---|
| ADR-01 | Talleres pequeños, flujo transaccional. Microservicios o monolito | Modular FastAPI/Python, Next.js/TS y PostgreSQL. Unidades de trabajo y despliegues sencillos | CI protege fronteras. Reevaluar ante cargas, fronteras regulatorias o disponibilidad que exijan escalado independiente. |
| ADR-02 | Tenancy y presupuesto. BD por cliente vs compartida | Llaves compuestas y RLS forzado en BD compartida, roles con mínimo privilegio | Menor costo y atención a la recuperación integral y por organización. Revaluar por contrato de aislamiento o forma de carga incompatible. |
| ADR-03 | Identidad, QR y acceso sensible. Contraseñas propias vs OIDC | OIDC, MFA, sesión web segura y tokens segregados por propósito | Validar proveedor y revocación. Reevaluar por interoperabilidad o soberanía requerida. |
| ADR-04 | Evidencia privada. Binarios SQL vs objetos | Objetos privados inmutables, hash y escaneo. URLs cortas y auditadas | Mantener consistencia entre metadatos y objetos. Reevaluar ante inmovilidad legal o requisitos de custodia del proveedor. |
| ADR-05 | Trabajo duradero. Broker dedicado vs PostgreSQL | Outbox transaccional y worker con lease, backoff y deduplicación | Medir retrasos, presión de polling y mantenimiento. Extraer cola sólo con evidencia de saturación. |
| ADR-06 | Búsqueda e IA opcional. Índice externo vs SQL | Full-text local y vector opcional con ACL previa, presupuesto y flags | Más control de datos. Medir recall y latencia antes de ampliar infraestructura. |
| ADR-07 | Expedientes reproducibles. Render ad hoc vs snapshots versionados | Plantilla fijada, instantánea y hash, render determinista y revisión humana | Congelar entorno y páginas. Reevaluar si formatos oficiales cambian de contrato. |
| ADR-08 | Operación de bajo costo. Clúster dedicado vs servicios administrados | Servicios administrados, contenedores y entornos separados. Selección de nube pendiente de cotización y evaluación legal | Presupuestar almacenamiento, respaldos y transferencia. Reevaluar ante RPO/RTO, región o margen incompatibles. |
| ADR-09 | Transiciones y carreras. PATCH libre vs comandos de negocio | Comandos explícitos, ETag, llave idempotente y bitácora en transacción | Reintento seguro y contrato más granular. Revaluar representación cuando existan casos de integración nuevos. |
| ADR-10 | Identidad confidencial. Columna normal vs bóveda | Rol SQL exclusivo y cifrado de aplicación con referencia de llave, sin proyecciones al índice | Rotar llaves y limitar operadores. Ante obligación contractual considerar almacenamiento separado. |

## Ajustes del endurecimiento backend

ADR-02 precisa el límite de confianza RLS y roles segregados. ADR-03 separa QR, sesión, seguimiento e invitación. ADR-04 vincula reservas a principal y contenido y aísla el scanner. ADR-09 vincula catálogos de transiciones con PostgreSQL y API. ADR-10 excluye asociación de identidad anónima por FK compuesta. Se conservan las diez decisiones y el stack.

La prioridad de entrega es backend-first. El diseño visual y la validación UX representativa quedan diferidos, con los artefactos existentes como referencia histórica.

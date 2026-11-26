# Arquitectura de referencia

Monolito modular FastAPI/Python, Next.js/TypeScript, PostgreSQL con SQLAlchemy y Alembic. Un worker ejecuta trabajos por organización con ámbitos equivalentes al servicio. Las versiones compatibles y reproducibles se fijan con lockfiles en F04. PostgreSQL 16 es la referencia local de diseño.

```mermaid
flowchart LR
  T[Técnico / SMS / Dirección] --> F[Next.js, mismo origen]
  F --> API[FastAPI, comandos y proyecciones]
  F --> IDP[Proveedor OIDC]
  API --> PG[(PostgreSQL, RLS y outbox)]
  API --> O[(Objetos privados)]
  W[Worker, mismo código] --> PG
  W --> O
  W --> EXT[Fuentes públicas, correo, IA opcional]
  API --> V[Bóveda con credencial independiente]
  V --> PG
```

## Contratos modulares

Cada comando entra mediante el módulo dueño de su agregado. Cada módulo expone funciones de aplicación tipadas, eventos versionados y proyecciones de lectura explícitas. Un orquestador invoca módulos hermanos y administra unidad de trabajo. Las validaciones interdominio se inyectan como puertos en la composición. Las flechas físicas de FK del modelo relacional expresan integridad persistente, sin dependencias de importación entre módulos. Los eventos incluyen versión, ID inmutable, tenant, agregado, fecha y correlación. Las mutaciones de dos agregados críticos se coordinan por un orquestador transaccional. Los consumidores asíncronos se deduplican por la identidad del evento.

| Módulo | Responsabilidad y contrato público interno |
|---|---|
| identity | Resolver OIDC y membresía, determinar alcance, matriz de autoridad, aprobaciones de política y suplencias. |
| reporting | Recibir original y emitir folio; mensaje filtrado y referencias de evidencia. Custodia de identidad mediante rol de bóveda separado. |
| hazards | Confirmar orígenes y asociar consecuencias. |
| investigations | Verificar naturaleza factual, cronología, hallazgos y conclusiones versionadas. |
| risk | Resolver celda y congelar evaluación y decisión. |
| mitigation | Registrar aplicación, CAPA y verificación independiente, emitir reevaluación pendiente. |
| workflow | Proyectar bandeja, leases, outbox y entrega idempotente. |
| compliance | Mantener requisito, revisión de aplicabilidad, constancia, canal y observación. |
| implementation | Organizar brechas, hitos, dependencias y estados de fase. |
| documents | Custodiar evidencia, acceso, plantilla, generación, versiones y resguardo. |
| assurance | Auditar, investigar hallazgos y gestionar revisión de cambios. |
| governance | Gestionar Junta, promoción, comunicación, formación y acuerdos. |
| emergency | Mantener plan, simulacros y acciones vinculadas. |
| integrations | Validar importaciones y referencias de activos, reconciliar lote y adaptadores. |
| analytics | Calcular objetivos, SPI/SPT y exposición con cobertura explícita. |
| external | Catalogar fuentes y casos externos, exponer revisión local independiente. |
| ml | Evaluar versiones, predicciones y calibración bajo puertas de validación. |
| ai | Consultar solo evidencia autorizada, citar y solicitar revisión humana. |
| auditlog | Registrar decisiones críticas y accesos de manera append-only. |
| usage | Reservar presupuesto y conciliar costo atribuible. |

## Modelo lógico y datos

El [diccionario](../domain/modelo.txt) contiene columnas, tipo, optionalidad, titularidad y claves; el [SQL](database/reference.sql) las resuelve a constraints, índices y políticas. Los catálogos públicos e identidad global usan ámbito global. El vínculo privado usa tenant e ID incluso si los UUID se generan aleatoriamente. Se prohíbe borrado operacional directo y cascadas. Un proceso gobernado de expiración valida legal holds, caducidad, requisitos de exportación y eliminación con bitácora. Un blob en cuarentena no se sirve aunque exista vínculo relacional.

```mermaid
erDiagram
    TENANT ||--o{ MEMBERSHIP : contiene
    USER_REF ||--o{ MEMBERSHIP : identifica
    REPORT ||--o| REPORTER_IDENTITY : protege
    REPORT ||--o{ REPORT_HAZARD : origina
    HAZARD ||--o{ REPORT_HAZARD : agrupa
    HAZARD ||--o{ CONSEQUENCE : describe
    CONSEQUENCE ||--o{ RISK_ASSESSMENT : evalua
    RISK_MATRIX_VERSION ||--o{ RISK_CELL : define
    RISK_CELL ||--o{ RISK_ASSESSMENT : determina
    RISK_ASSESSMENT ||--o| ASSESSMENT_DECISION : conserva
    CONTROL ||--o{ CONTROL_APPLICATION : aplica
    CONTROL_APPLICATION ||--o{ EFFECTIVENESS_CHECK : verifica
    ACTION ||--o{ EFFECTIVENESS_CHECK : verifica
    DOCUMENT ||--o{ DOCUMENT_VERSION : versiona
    EVIDENCE ||--o{ DOCUMENT_VERSION : respalda
```

### Transacciones y límites del contrato

Runtime usa una transacción por operación, rol sin propiedad ni BYPASSRLS, contexto con SET LOCAL fijado luego de verificar identidad, tenant, autorización o concesión pública. Reset del pool y fallo cerrado ante ámbito ausente. La variable de ámbito protege frente a consultas accidentalmente sin filtro. Cualquier acceso SQL arbitrario con el rol de ejecución puede cambiar esa variable. Prevenirlo con SQL parametrizado, acceso exclusivo de red y credenciales segregadas. Forzar RLS también al dueño y mantener propietario sin login. Migración, ingreso público, bóveda y aplicación usan roles independientes. La identidad OIDC sólo se resuelve mediante componente con credencial dedicada. El alta debe asignar el UUID y contexto antes de insertar. La separación de base es la primera defensa y la autorización por objeto y campo se aplica en el servicio.

El contrato SQL congela originales enviados, evaluaciones decididas y filas append-only. Activación/desactivación de matriz, conjunto completo de celdas, actualización de versión y validación de autoridad se ejecutan bajo bloqueo de la matriz asociada o control equivalente. Los vínculos a recursos polimórficos de colas y auditoría se validan en el servicio y no habilitan acceso. El worker toma trabajo por tenant autorizado, lease con expiración y deduplicación. Una respuesta externa se publica sólo tras verificar autorización nuevamente. Reintentos aplican backoff y presupuesto. Un envío con efecto externo requiere clave idempotente del proveedor o retención en estado indeterminado hasta reconciliar.

## Inteligencia y validación

Ingesta según [inventario](../research/datos.md). Full-text SQL con vistas autorizadas. Vector opcional y corpus separados por dueño y versión. Preseleccionar ACL y volver a autorizar citas antes de mostrar o exportar. Registrar fuente, localizador, versión, hash y permiso. Sanitizar documentos y filtrar datos protegidos. Indicar abstención cuando falten citas o haya conflicto. Respuestas generativas carecen de facultad de escritura. Budget reservado atómicamente antes de despachar y reconciliado al medir.

En arranque usar reglas revisadas, documentación local y antecedentes externos con pertinencia; exponer cobertura, sin estimar accidentes. Para clasificación medir precision/recall por clase e idioma y comparación con reglas y búsqueda lexical. Para recuperación usar recall@k y precisión de citas contra gold set, segmentar por tipo documental. Para modelos de retraso o recurrencia exigir representatividad y validación temporal por organización y ventana, detector de fuga de etiquetas, línea base por prevalencia/histórico, calibración y utilidad operacional. Fijar tolerancias y costos de error antes de entrenar. Si el intervalo de desempeño no supera baseline o falla seguridad y calibración aplicable, mantener apagado. Monitorizar deriva, errores, distribución, abstención y costo. Versionar corpus, modelo y configuración de evaluación para reproducibilidad y rollback.

### Validación de metodología y efectos

Bloquear la fila de matriz al editar escalas/celdas y al activarla, revisar cobertura con la misma vista transaccional y reintentar serialización cuando corresponda. La base exige estado inicial borrador, celdas completas al activar, matriz activa al crear evaluación y decisión asociada antes de sellar. El servicio coteja vigencia normativa y del manual, alcance de autorización, fecha efectiva y evidencia limpia, además de verificar prohibición de autoaprobación según política. La aprobación y la bitácora salen en una transacción.

Para preservación de versiones se guardan originales de artefactos con un snapshot reproducible; la recepción de expediente externo identifica versión y constancia. Evidencia mantiene cadena por tenant, destino, hash y clasificación. Caducidad, legal hold y redacción requieren un procedimiento aprobado con evento auditable.

# Endurecimiento backend del Bloque I

El esquema PostgreSQL, los contratos HTTP y los catálogos convergen en una línea base reproducible para empezar F04. El DDL y las pruebas son de referencia. Los endpoints, orquestadores, autorización de servicio, observabilidad y CI productivos corresponden a las fases propietarias.

## Hallazgos, correcciones y comprobaciones

| Hallazgo | Severidad inicial y causa | Corrección y comprobación |
|---|---|---|
| H01 | Crítica. Estado fuera de la comparación de contenido y transición reversible sin verificación SQL. | Aristas canónicas verificadas en la base. Sello de original, modalidad, vínculos y hash; retiro de la relación de borrador antes de recibir. Ensayos de retroceso, reapertura, modificación, inserción tardía, permisos, corrección y carrera. |
| H02 | Alta. OpenAPI válido sintácticamente con procesos incompletos, incluido el alta de políticas y lecturas de agregados. | Rutas de creación y proyecciones para operación, estados e historial; etapas internas aparte. El mapa cubre los 83 requisitos. Una mutación controlada que retira la creación de políticas hace fallar la verificación semántica. |
| H03 | Alta. Un token conceptualmente mixto y cuota sin consumo transaccional. | QR, credencial reutilizable, sesión individual, seguimiento y reserva separados. Ensayos de replay, contenido incompatible, revocación, rotación, caducidad, propósito, tenant y contención de cuota. |
| H04 | Alta. Bóveda segregada sin relación compatible con la modalidad. | FK compuesta acredita modo y excluye anonimato incompatible. Identificado exige asociación al sellar. Vínculo de borrador efímero. Ensayos por rol, modalidad y privilegios de ejecución. |
| H05 | Alta. Activación dependiente de la pertenencia que intentaba crear. | OIDC verificado más secreto de invitación. Entidad ligada a identidad esperada y aceptación atómica. Ensayos de destinatario, ámbito, vigencia, rotación y replay concurrente. |
| H06 | Alta. Fila sellada con asociaciones y contexto histórico mutables. | Lock compartido por comandos del agregado, bloqueo de cambios a vínculos, snapshot y seal en la misma transacción. Ensayos de mutación, evidencia posterior, autorización, evolución independiente, reevaluación y carrera. |
| H07 | Media-alta. Asunto obligatorio y precisión sin relación definida con el valor capturado. | Asunto opcional y derivación determinista; precisión explícita y sólo un tipo de fecha. Ensayos con JSON Schema y restricciones SQL. Se conserva el objetivo de mediana de NFR-13 para validación de experiencia en las fases previstas. |
| H08 | Alta. Cobertura estructural sin comprobación de aristas, propósito de API ni casos negativos. | Invariantes asignadas, todas las aristas ligadas a ejecución, pruebas semánticas y guardas SQL seleccionadas. Aplicación futura cubre autorización del recurso, flujos regulatorios y verificaciones contextuales asignadas. |
| H09 | Media. Repositorio inicializado sin commit previo. | Identidad Git local existente comprobada. Exclusiones ampliadas y originales verificados. El commit local de línea base se puede identificar con git rev-parse HEAD. |

Las causas iniciales se cotejaron en el generador y los catálogos anteriores. Las pruebas de comportamiento se ejecutaron contra el contrato endurecido. La primera compilación detectó una ruta de DDL con pg_catalog como esquema de creación y un condicional PL/pgSQL con sintaxis ambigua. Se corrigieron y revalidaron. El validador también detectó el enlace al informe antes de materializarlo.

Los archivos principales son [generador](../../scripts/validation/contracts.py), [guardas canónicas](../architecture/database/domain-guards.sql), [SQL de referencia](../architecture/database/reference.sql), [operaciones](../api/operaciones.txt), [estados](../domain/estados.txt), [invariantes](../domain/invariantes.txt), [matriz](../api/cobertura.json), [pruebas SQL](../../tests/specification/postgresql.sql), [credenciales](../../tests/specification/access.sql) y [carreras](../../scripts/validation/concurrency.py). El [inventario](inventario.md) lista el conjunto de artefactos.

## Evidencia y alcance

El [informe ejecutado](validacion.md) registra versión de PostgreSQL, comprobaciones, estado y evidencia. El comando principal es python scripts/validation/validate_block_01.py con dependencias del entorno virtual. La regeneración corre con contracts.py, catalogs.py y semantic.py. El ensayo usa PostgreSQL 16 en clúster efímero con socket local, sin listener TCP. Los datos son sintéticos. Las carreras usan sesiones con logins NOINHERIT y roles de servicio distintos. El servidor efímero se detiene al finalizar. El contrato OpenAPI y los ejemplos se prueban estáticamente mediante OpenAPI 3.1 y JSON Schema, sin servidor HTTP productivo.

La cobertura final es de 83 requisitos, 55 pruebas de aceptación especificadas, 113 entidades y tablas, 16 invariantes canónicas, 234 operaciones OpenAPI, 27 máquinas de estados y 10 ADR. Las pruebas de aceptación de producto se ejecutarán cuando existan los servicios y las configuraciones autorizadas. Los originales se conservan con SHA-256 y el prototipo y los documentos UX se mantienen como referencia histórica. La validación visual se difiere por decisión de producto.

## Preparación

F00 conserva el cierre condicionado al cotejo AFAC y a documentación restringida. F01 y F02 quedan preparadas para iniciar desarrollo genérico backend. F03 conserva sus artefactos con diseño definitivo y validación UX diferidos. F04 permanece sin iniciar. Quedan registradas las dependencias de política, autoridades, manuales del taller, integración oficial, legal, datos, experiencia y condiciones económicas. Las guardas de habilitación siguen vigentes. [Dependencias](../roadmap/dependencias.json) · [Handoff F04](../roadmap/fase04.md).

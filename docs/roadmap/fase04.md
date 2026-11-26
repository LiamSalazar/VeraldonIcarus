# Handoff para F04 · Infraestructura y servicios fundamentales

## Prerrequisitos

Leer originales y [decisiones](../architecture/adr/decisiones.md). Cotejar [DDL](../architecture/database/reference.sql), [API](../api/openapi.json) y [seguridad](../architecture/seguridad.md). Ejecutar validación del Bloque I. Acordar acceso a entorno, presupuesto y responsable de privacidad antes de contratar servicios. Para desarrollo se puede empezar con servicios locales y datos sintéticos. En F04 todavía no se necesitan matriz, manual o permisos de ATS GDL.

## Estructura de implementación

- `apps/api/` para FastAPI y composición del monolito. Dentro, módulos con capa de dominio, aplicación e infraestructura sólo cuando haga falta.
- `apps/web/` para Next.js/TypeScript y tokens compartidos.
- `apps/api/migrations/` para Alembic y migraciones revisadas.
- `infra/` para definición de entornos, red, almacenamiento y respaldos.
- `tests/` para dominio, contrato, integración y E2E por alcance. Mantener ensayos de especificación separados.
- Runtime y worker comparten imagen de backend e identidad de servicio separada. Los catálogos canónicos siguen bajo `docs/`.

## Orden y puertas

1. Fijar Python, Node y PostgreSQL compatibles con lockfiles e imágenes por digest. Reproducir desarrollo desde una copia limpia. Validar formatos, contratos y contenedores en CI.
2. Crear base y objetos privados locales, procesos de migración de mínimo privilegio, roles con aislamiento, obtención de secretos y health checks. Comprobar red cerrada y carga mínima de esquema. Tomar el DDL como referencia y migrar por alcance real.
3. Definir staging y producción con entornos segregados, TLS, red, OIDC elegido, secretos rotables y autorización de costos. Utilizar datos sintéticos en las pruebas iniciales de staging. Medir latencia base y trazas sin datos personales.
4. Probar backup y restore de metadatos y objetos sintéticos, hashes, aislamiento, RPO ≤24 h y RTO ≤8 h. Demostrar migración y vuelta segura en staging. Verificar señales de alarma y runbooks.
5. Registrar resultados y acceso de operación. Dejar alta y autenticación funcional de taller para F05, reportes para F06 y demás alcance según [plan](fases.json).

Criterio de aceptación F04 según plan y ACX-12. Reproducibilidad, operabilidad y restauración son puertas para avanzar. Riesgos principales son privilegio de migración excesivo, región incompatible, costos recurrentes no previstos y copia de base sin objetos correspondientes. Evitar infraestructura distribuida permanente y gasto sin aprobación. Este documento entrega el orden de ejecución de F04.

## Entrada backend-first

F04 comienza con infraestructura, red y entornos. Usar el esquema integral como referencia y crear migraciones Alembic progresivas por módulo. Limitar F04 al bootstrap y servicios fundamentales. Validar versión y permisos en cada corte de migración. La infraestructura puede probarse independientemente de interfaces.

Mantener pruebas unitarias, SQL por rol, concurrencia independiente, contratos, clientes HTTP y flujos de servicios con fixtures sintéticos. Incorporar verificación de pool, credenciales de worker y rutas de administración en las fases propietarias. F05 implementa autenticación OIDC, invitaciones, contexto y roles. F06 implementa QR, custodia y captura. F07 implementa decisión y sello de riesgo. Integrar observabilidad, CI/CD y restauración conforme a runbooks y presupuesto. [Integridad backend](../architecture/backend-integridad.md) · [Cobertura](../api/cobertura.json).

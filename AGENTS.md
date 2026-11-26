# Trabajo en Veraldon Icarus

Icarus gestiona evidencia, reportes, investigación y mitigación para SMS de talleres aeronáuticos. ATS GDL es prospecto. Mantener el producto configurable. La autoridad aeronáutica y el personal competente conservan todas las decisiones sobre conformidad, procedimientos y aeronavegabilidad.

- Jerarquía documental. Norma oficial vigente aplicable, Especificación Maestra v1.1, Plan Maestro, expediente B1, anexo B1, CSV B1. Preservar originales y SHA-256. Las correcciones se materializan en derivados y se anotan en el registro de cambios.
- Arquitectura. Monolito modular FastAPI/Python, web Next.js/TypeScript, PostgreSQL/SQLAlchemy/Alembic, OIDC/MFA, objetos privados, worker y outbox. ADR para cambios transversales. Respetar fases y priorización P0/P1/P2.
- Convenciones. Usar UTC, zona IANA al presentar, UUID con tenant, SQL parametrizado, API /api/v1, comandos explícitos con ETag e idempotencia. Auditar mutaciones críticas, mantener procedencia, sellar versiones y conservar historial.
- Aislamiento. Contexto por transacción, RLS forzado, llaves compuestas y privilegios separados por rol. Verificar autorización por campo, alcance y recurso. Bóveda de identidad segregada; sin proyección a logs, búsquedas, exports ni IA.
- Aeronáutica y datos. Activar matriz, autoridades y procedimientos sólo mediante evidencias válidas. Tratar constancias oficiales según la versión exacta. Sin origen confirmado registrar incertidumbre. Generar documentos reproducibles.
- IA y costos. IA opcional y aislada del flujo crítico, con citas, autorización, presupuesto y revisión humana. No activar modelos sin evaluación. Sin despliegue público, suscripción ni cargo sin autorización. Medir costo atribuible.
- Pruebas y cambios. Conservar FR/NFR/AC, añadir IDs separados, generar derivados y ejecutar validadores. Para funcionalidades incluir pruebas positivas, negativas, intertenant y de recuperación según alcance. Datos sintéticos explícitos en entornos aislados. Distinguir prototipo, especificación, implementación y resultado medido.
- Cierre de fase. Auditar fuentes, diseño, cambios y resultados. Corregir defectos, revalidar y conservar evidencia. Documentar bloqueos externos con guarda y propietario. Actualizar roadmap según lo realmente medido.

## Prioridad vigente

Adoptar backend-first. Priorizar integridad, contratos HTTP, autorización, RLS, observabilidad, costos y pruebas de servicios. Conservar los artefactos visuales como referencia histórica y diferir la entrega visual definitiva. Toda función de backend debe poder verificarse mediante clientes HTTP y pruebas de servicios. Llevar a migraciones sólo las tablas y controles exigidos por el módulo de la fase activa.

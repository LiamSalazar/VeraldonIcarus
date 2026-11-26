# Modelo de amenazas y seguridad

Activos principales son identidad protegida, decisiones, credenciales, archivos, respaldos y disponibilidad. Límites de confianza entre navegador, borde HTTPS, plano de control, runtime, bóveda, trabajador, almacenamiento, catálogo público y proveedores. Control de autorización por objeto y campo en cada acceso, incluidas lecturas por lotes y postprocesos.

| Amenaza | Prevención | Detección y respuesta | Prueba futura |
|---|---|---|---|
| Tenant cruzado e IDOR | RLS, FK compuesta y permisos por recurso en listados, búsquedas, exports y objetos | Eventos de denegación, invalidación de enlaces y contención por organización | AC-17, ACX-01 |
| Escalamiento y sesión robada | MFA, scopes, expiración y revocación. Aprobar delegación sin autoaprobación | Alertar concesiones sensibles, revocar sesiones y restaurar autorizaciones | AC-06, AC-27 |
| Identidad protegida | Bóveda con cifrado envolvente, sin exposición a índices, IA, exportes ni trazas. Revisión de texto libre y adjuntos antes de promover | Auditoría de acceso, rotación y revisión de exposiciones | AC-02, ACX-03 |
| Robo/abuso de QR | Tokens digeridos, expiración, revocación y límites por tenant/base. Separar envío y seguimiento | Alertar volumen atípico, revocar y emitir nuevo código controlado | AC-22 |
| Evidencia maliciosa | Allowlist y límites de carga, validar contenido real, cuarentena y scan aislado, no renderizar activo | Auditar bloqueo, aislar objeto y revocar enlaces | AC-03, ACX-03 |
| Alteración de riesgo | Servidor deriva celda, constancia y política congeladas, segregación y carrera controlada | Auditar versión, correlación y evidencia; reabrir por evento | AC-05–08, ACX-02 |
| Pérdida o alteración de expediente | Inmutabilidad de historial, respaldo cifrado, hash y legal hold | Conciliar objetos, verificar manifiesto, restaurar y documentar continuidad | AC-18, AC-37 |
| Inyección SQL, XSS y CSRF | SQL parametrizado, escaping y CSP, tokens CSRF con cookie de sesión, SameSite y validación de origen | Revisar telemetría y alertas de aplicaciones; rotar sesión o credencial afectada | F18 revisión defensiva de parámetros, contenido y origen |
| Secretos y logs | Gestor de secretos, llaves por propósito, no credenciales/cuerpos en trazas. Logs segregados por acceso | Escaneo de cambios, rotación y reporte de incidente | NFR-11 |
| Prompt injection, fuga RAG y proveedor | Texto recuperado como dato, sin herramientas de escritura, ACL previa y posterior, opt-in y minimización del envío | Registrar versión y citas sin PII; apagar flag y eliminar índices obsoletos | AC-16, ACX-10, ACX-16 |
| Fuentes alteradas | Validar dominio, TLS, esquema, hash, licencia y revisión de cambio | Cuarentena y reversión a versión anterior | AC-33, ACX-09 |
| Agotamiento de recursos | Cuotas, límites por tipo y aislamiento de trabajos, reserva de presupuesto | Alertas de latencia, disco y costo; detener tareas opcionales | AC-35, ACX-14 |

Cifrar datos en tránsito y en reposo. Rotar secretos y revocar ante compromiso. Restauración y exportación preservan clasificación y políticas; auditar toda vista de identidad, firma de descarga y cambios de rol. Evidencias borradas por política requieren orden autorizada, comprobación de retención, destrucción de derivados y marca de auditoría. Proceso de respuesta en el [runbook](../operations/operacion.md).

## Separación adicional de credenciales

Runtime, identidad, custodia, scanner, broker de invitaciones, broker de captura y reservas son límites de confianza separados. El [contrato backend](backend-integridad.md) especifica replay, rotación, reservas, mitigación de metadatos, autorización de custodia y alcance de RLS.

| Escenario | Prevención y reacción | Evidencia |
|---|---|---|
| Invitación interceptada, caducada o reemitida | Secreto y principal OIDC esperado. Invalidar anterior y registrar resolución. | Ensayo SQL de identidad, expiración, revocación y concurrencia. Integración OIDC futura en F05. |
| Confusión entre QR, sesión y seguimiento | Credenciales separadas, digest por tipo, contador bajo lock, consumo único y comprobación del reporte objetivo. | Ensayo SQL de cuota y replay. Límites y sobre autenticado en F06. |
| Cambio de contenido por enlace dependiente | Snapshots y adjuntos originales sellados. Scanner cambia únicamente el estado y la versión. | Ensayo SQL de alta tardía, metadatos y carrera del sello. |
| Fuga por pool, worker o agregación | Fijar contexto por transacción, comprobar directorio activo y revalidar al publicar. | Ensayo RLS sin contexto. Ensayos de pool, descarga y proyecciones en F04–F06. |

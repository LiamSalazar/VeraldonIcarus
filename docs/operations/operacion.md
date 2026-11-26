# Infraestructura, economía y runbooks

## Topología de F04

| Entorno | Configuración |
|---|---|
| Development | Contenedores reproducibles, datos sintéticos y servicios locales. Red loopback. Secretos locales ignorados por Git. |
| Staging | Cuenta o proyecto dedicado, TLS, IAM y almacenamiento separados, dataset sintético controlado. Ensayos de migración y restauración. |
| Production | Proyecto dedicado, borde TLS, API/worker sin ingreso público directo, base administrada en red privada y objetos privados. Secretos rotatorios, respaldo y logs controlados. |

Publicar imagen por digest con CI, verificación de integridad y configuración por entorno. Fijar proveedores y localizaciones conforme a privacidad, costo y restauración. Separar permisos de CI, migración y runtime. Aplicar expandir/migrar/contraer: cambios compatibles, backfill con checkpoint, verificación y corte. Rollback de aplicación por digest, con restauración o corrección hacia adelante si la transformación ya produjo datos irreversibles. Releases graduales por feature flags; ningún flag elude autorización.

Objetivos maestros mensuales ≥99.5 % de disponibilidad, p95 consultas ≤2 s y reporte ≤4 s bajo carga piloto con 25 usuarios por taller y concurrencia realista. RPO ≤24 h y RTO ≤8 h. Medir desde la entrada del usuario; documentar exclusiones contractuales. Alertar fallas de backups, edad de última copia, uso de disco, latencia y errores, expiración de sesiones/llaves, retraso de trabajos y presupuesto. Correlación sin datos sensibles, agregados por tenant sólo para operación autorizada.

## Runbooks

1. **Restauración**. Congelar cambios, seleccionar punto y manifiesto conjunto, restaurar base y objetos en red aislada, conservar llaves necesarias por procedimiento autorizado. Validar hashes, integridad de referencias, clasificación y RLS. Reconciliar cola y efectos externos antes de habilitar. Medir pérdida de datos y tiempo real, recabar aprobación operativa y publicar informe.
2. **Incidente de seguridad**. Confirmar alcance, conservar evidencias y logs controlados. Revocar claves/sesiones, deshabilitar superficie afectada, mantener núcleo si es seguro. Coordinar responsable de datos y notificaciones según obligaciones verificadas. Recuperar desde versión confiable y cerrar con acciones y verificación.
3. **Migración**. Aplicar en staging, validar permisos, integridad, latencia y restauración, usar ventana operativa y backup reciente. Ante umbrales fallidos detener y volver al binario compatible o recuperar conforme a runbook. Durante corte, revisar outbox y duplicaciones.
4. **Costo, cola o proveedor**. Limitar trabajos opcionales, reservar capacidad de núcleo, revisar ejecución y reintentos. Conciliar uso y facturas por organización; registrar decisión y reactivar al recuperar presupuesto o disponibilidad.
5. **Cambio normativo**. Registrar fuente, edición, publicación, vigencia y checksum cuando sea posible. Revisar impacto, gestionar diferencias por organización y preservar versión que justificó decisiones anteriores.

## Economía verificable

Valores de planeación sin impuestos en MXN. Fundador 2,990/mes y 14,900 de implantación, año inicial 50,780. Comercial pequeño 4,900/mes y 19,900, año inicial 78,700. Excepción 2,490/mes y 9,900, con alcance acotado y contribución positiva. Medianos/multibase por cotización. Acuerdo de soporte y precios pendientes de aprobación comercial.

Escenario fundador de 1,500/mes (650 nube, 150 IA y dos horas de soporte de 350) deja 1,490 y 49.8 % de contribución mensual. Estrés del PRD considera 3,040 de ingreso, 2,200 de costo y 840 de contribución (27.6 %). A precio fundador y costo de estrés la contribución sería 790 (26.4 %). Para 60 % objetivo, costo/0.4 da 3,750 o 5,500 respectivamente. Separar onboarding, gastos generales, correo, almacenamiento, trabajos y soporte por unidad de consumo. A 250 MXN/h, costo fundador anual requiere alrededor de 16.9 horas mensuales liberadas para igualarlo. Medir con tareas comparables y calidad equivalente.

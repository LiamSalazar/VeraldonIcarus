# Estrategia de pruebas

[Catálogo](aceptacion.json) conserva criterios, requisitos y fases. La verificación de diseño ejecuta validadores y ensayos de SQL. La implementación de cada fase ejecutará sus criterios en un entorno con datos sintéticos cuando proceda. F18 repite regresiones relevantes y puertas de salida de la Especificación Maestra.

| Nivel | Evidencia requerida |
|---|---|
| Unidad y dominio | Tablas de casos de guardas, zona horaria, escalas, casos de dato desconocido y funciones puras. |
| Contrato | Validar JSON contra OpenAPI, error estable, proyecciones, paginación, versiones y autorización. Comparar respuesta y esquema en CI. |
| Integración, autorización e aislamiento | Base y almacenamiento real de prueba, dos tenants, ámbitos de base, tokens revocados, cuarentena y descargas. Cubrir búsquedas, trabajos y exportación. |
| Concurrencia e idempotencia | Dos clientes con misma versión, reintentos exactos y divergentes, leases vencidos y acks repetidos. Comprobar un solo resultado estable y sin pérdida de evidencias. |
| E2E y especialistas | Captura a cierre/reapertura, roles reales aprobados, constancia, matriz y manual cotejados. Registrar autor, versión, permiso y resultado. |
| Recuperación | Copia/restauración con verificación de objetos y metadatos, cronómetro y verificación de punto recuperable. |
| Integridad documental | Hash, identidad exacta de plantilla y snapshot, versiones y paginación final, manifiesto reconstruible. |
| Accesibilidad y rendimiento | Teclado, lector, reflow, contraste, interacción móvil, carga piloto reproducible y percentiles. |
| Costo y continuidad | Conciliar factura, verificar límite bajo concurrencia, reintento de trabajo y caída externa con núcleo disponible. |
| Modelos, RAG y generación | Comparación contra baseline, partición temporal y revisión de resultados, citas autorizadas, abstención, filtración y presupuesto. |

Cada registro de ejecución incluye versión de artefactos, entorno, casos, resultados por caso, limitación y camino de corrección. Repetir pruebas afectadas tras cambios y evitar reutilizar evidencias de diseño como resultados de UAT. Para salida, todo P0 y puertas de seguridad deben pasar y se requiere validación del especialista y cliente autorizado.

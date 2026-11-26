# Validación del Bloque I

96 aprobadas, 0 fallidas, 0 omitidas, 1 diferidas. Pruebas de diseño

| Comprobación | Estado | Evidencia |
|---|---|---|
| Cinco fuentes rectoras | pass | manifiesto.json |
| SHA-256 .pdf | pass | documentation/Veraldon_Icarus_Especificacion_Maestra_v1_1.pdf |
| Extracción PDF completa | pass | documentation/Veraldon_Icarus_Especificacion_Maestra_v1_1.pdf, 28 páginas |
| SHA-256 .docx | pass | documentation/Veraldon_Icarus_Plan_de_Trabajo.docx |
| DOCX íntegro | pass | documentation/Veraldon_Icarus_Plan_de_Trabajo.docx |
| SHA-256 .pdf | pass | documentation/Veraldon_Icarus_Bloque_I_Investigacion_y_Diseno.pdf |
| Extracción PDF completa | pass | documentation/Veraldon_Icarus_Bloque_I_Investigacion_y_Diseno.pdf, 23 páginas |
| SHA-256 .md | pass | documentation/Veraldon_Icarus_B1_Anexo_Tecnico.md |
| SHA-256 .csv | pass | documentation/Veraldon_Icarus_B1_Trazabilidad.csv |
| 20 fases cotejadas con DOCX | pass | fases.json |
| Identificadores CSV sin duplicado | pass | Veraldon_Icarus_B1_Trazabilidad.csv |
| Cotejo PDF/CSV FR | pass | 60 textos e identificadores |
| Cotejo PDF/CSV NFR | pass | 16 textos e identificadores |
| Cotejo PDF/CSV AC | pass | 38 textos e identificadores |
| Derivado consistente requisitos | pass | requirements/trazabilidad.json |
| Derivado consistente pruebas | pass | testing/aceptacion.json |
| Derivado consistente regulación | pass | regulatory/matriz.json |
| Derivado consistente UX | pass | design/inventario.json |
| 60 FR originales | pass | trazabilidad.json |
| 16 NFR originales | pass | trazabilidad.json |
| 38 AC originales | pass | aceptacion.json |
| Doce elementos, cuatro componentes | pass | matriz.json |
| Referencias regulatorias resolubles | pass | 19 obligaciones y referencias |
| 18 filas REG conservadas | pass | matriz.json |
| Dependencias verificables | pass | dependencias.json |
| Trazabilidad requisitos y entidades | pass | 83 requisitos |
| Criterios futuros vinculados | pass | 55 pruebas |
| Modelo único y tipado | pass | 113 tablas |
| Permisos únicos y con alcance | pass | permisos.txt |
| Máquina tenant | pass | 3 estados, 3 transiciones |
| Máquina membership | pass | 3 estados, 2 transiciones |
| Máquina policy | pass | 3 estados, 2 transiciones |
| Máquina report | pass | 4 estados, 4 transiciones |
| Máquina identification | pass | 3 estados, 2 transiciones |
| Máquina hazard | pass | 4 estados, 3 transiciones |
| Máquina investigation | pass | 4 estados, 5 transiciones |
| Máquina finding | pass | 3 estados, 2 transiciones |
| Máquina evidence | pass | 3 estados, 2 transiciones |
| Máquina matrix | pass | 3 estados, 2 transiciones |
| Máquina assessment | pass | 3 estados, 2 transiciones |
| Máquina control | pass | 3 estados, 2 transiciones |
| Máquina application | pass | 3 estados, 2 transiciones |
| Máquina action | pass | 4 estados, 5 transiciones |
| Máquina effectiveness | pass | 4 estados, 3 transiciones |
| Máquina notice | pass | 4 estados, 3 transiciones |
| Máquina gap | pass | 3 estados, 2 transiciones |
| Máquina milestone | pass | 3 estados, 2 transiciones |
| Máquina observation | pass | 4 estados, 3 transiciones |
| Máquina document | pass | 6 estados, 6 transiciones |
| Máquina audit | pass | 4 estados, 3 transiciones |
| Máquina change | pass | 5 estados, 4 transiciones |
| Máquina import | pass | 4 estados, 3 transiciones |
| Máquina job | pass | 4 estados, 4 transiciones |
| Máquina ai_review | pass | 4 estados, 3 transiciones |
| Máquina model | pass | 4 estados, 3 transiciones |
| Máquina invitation | pass | 4 estados, 3 transiciones |
| Permisos y flujos UX | pass | 34 rutas |
| Tokens completos | pass | tokens.json |
| Contraste ink/canvas | pass | 14.14:1 |
| Contraste ink/surface | pass | 15.79:1 |
| Contraste nav-text/nav | pass | 14.48:1 |
| Contraste surface/accent | pass | 7.59:1 |
| Contraste muted/surface | pass | 7.05:1 |
| Contraste warning/surface | pass | 7.88:1 |
| Ocho ADR originales y dos ampliaciones | pass | decisiones.md |
| OpenAPI 3.1 y referencias | pass | 234 operaciones |
| Cobertura semántica reproducible | pass | 83 requisitos, 16 invariantes, 94 asociaciones de transición |
| Semántica de OpenAPI y mutación controlada | pass | 5 solicitudes válidas, 9 inválidas, ACL, secretos, idempotencia y ausencia de creación de políticas detectada |
| SQL reproducible | pass | Aislamiento de 106 tablas privadas y tenant |
| JavaScript y fixtures explícitos | pass | Prototipo y OpenAPI |
| Escaneo de secretos y pendientes críticos | pass | 48 archivos |
| Referencias locales | pass | README.md |
| Referencias locales | pass | docs/api/semantica.md |
| Referencias locales | pass | docs/architecture/adr/decisiones.md |
| Referencias locales | pass | docs/architecture/arquitectura.md |
| Referencias locales | pass | docs/architecture/backend-integridad.md |
| Referencias locales | pass | docs/architecture/seguridad.md |
| Referencias locales | pass | docs/audits/cierre.md |
| Referencias locales | pass | docs/audits/endurecimiento.md |
| Referencias locales | pass | docs/audits/inventario.md |
| Referencias locales | pass | docs/design/experiencia.md |
| Referencias locales | pass | docs/domain/dominio.md |
| Referencias locales | pass | docs/operations/operacion.md |
| Referencias locales | pass | docs/requirements/especificacion.md |
| Referencias locales | pass | docs/research/datos.md |
| Referencias locales | pass | docs/research/investigacion.md |
| Referencias locales | pass | docs/roadmap/fase04.md |
| Referencias locales | pass | docs/testing/estrategia.md |
| PostgreSQL DDL ejecutado | pass | 16.11 (Ubuntu 16.11-0ubuntu0.24.04.1) |
| PostgreSQL invariantes ejecutadas | pass | tests/specification/postgresql.sql |
| PostgreSQL credenciales, invitaciones y ámbito | pass | tests/specification/access.sql |
| Carrera de cuota QR | pass | Dos sesiones bloquearon la misma fila; sólo una consumió la cuota |
| Carrera de consumo individual | pass | Una sesión aceptó un reporte; segundo hash recibió conflicto |
| Carrera de invitación | pass | Dos sesiones, mismo principal y clave; una membresía y replay idempotente |
| Carrera de sello de riesgo | pass | El alta de evidencia esperó y se rechazó tras el sello |
| Carrera de transición de reporte | pass | La actualización optimista obsoleta afectó cero filas |
| Navegador y UX | deferred | Decisión de producto backend-first |

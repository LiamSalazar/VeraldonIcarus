# Expediente del Bloque I
Informe de la primera entrega del Bloque I. Para el estado vigente, ver [endurecimiento backend](endurecimiento.md).

El repositorio reúne diseño e ingeniería de F00–F03 con sus fuentes preservadas. Ver [resultado generado](validacion.md) para el cierre de comprobaciones y [handoff](../roadmap/fase04.md) para el arranque de F04. Las validaciones del taller y producción siguen como puertas de fases posteriores.

| Fase | Entregable y evidencia |
|---|---|
| F00 | [Investigación, fuentes, mercado, taxonomía](../research/investigacion.md), [datos](../research/datos.md), [regulación](../regulatory/matriz.json), [manifiesto](../research/manifiesto.json). Cotejo de documentos y cobertura regulatoria trazada. |
| F01 | [Especificación](../requirements/especificacion.md), [traza de requisitos](../requirements/trazabilidad.json), [dominio](../domain/dominio.md), [entidades](../domain/modelo.txt), [estados](../domain/estados.txt), [permisos](../domain/permisos.txt), [criterios](../testing/aceptacion.json) y [fases](../roadmap/fases.json). |
| F02 | [Arquitectura](../architecture/arquitectura.md), [decisiones](../architecture/adr/decisiones.md), [SQL](../architecture/database/reference.sql), [HTTP](../api/openapi.json), [seguridad](../architecture/seguridad.md), [operación](../operations/operacion.md), [estrategia de pruebas](../testing/estrategia.md) y [prueba SQL](../../tests/specification/postgresql.sql). |
| F03 | [Experiencia](../design/experiencia.md), [rutas](../design/inventario.json), [tokens](../design/tokens.json) y [prototipo](../../prototypes/ux/index.html). |
| Transversal | [README](../../README.md), [instrucciones](../../AGENTS.md), [cambios](../../CHANGELOG.md), [dependencias](../roadmap/dependencias.json), [validador](../../scripts/validation/validate_block_01.py). |

## Primera pasada y correcciones

| Hallazgo inicial | Severidad | Corrección y revalidación |
|---|---|---|
| Riesgo de tratar programación de cancelación NOM-145/1 como cancelación vigente | Alto | Ficha oficial y suplemento distinguidos en investigación y matriz. |
| Fechas de edición ausentes o metadato de plantilla en DOCX | Bajo | Manifiesto registra el límite y las fases se cotejan con texto del plan. |
| CSV proponía pruebas relacionadas y asignación NFR genérica | Alto | Preservadas asociaciones originales y añadidas asignaciones y pruebas explícitas. Ver comprobación de trazabilidad. |
| Vínculos polimórficos, celdas ambiguas y permisos de bóveda implícitos | Crítico | Tablas tipadas, llaves compuestas, RLS forzado, rol separado e inmutabilidad. Revalidar en clúster descartable. |
| Anexo permitía comando genérico por estado y repetía control de versión | Alto | Acciones nominadas, If-Match e idempotencia con respuestas OpenAPI verificadas. |
| B1 conceptual y UX sin artefacto navegable | Medio | Inventario con 34 rutas, tokens y prototipo con captura de ejemplo. Verificación reproducible de referencias, sintaxis y contraste. |
| Cotización fundador y escenario de estrés con ingresos distintos | Medio | Se preservan ambos escenarios y se calcula sensibilidad de estrés a precio fundador. |

## Cobertura y estado

Cobertura documental de 60 FR, 16 NFR, 38 AC originales, siete requisitos derivados, 17 AC complementarios y los 12 elementos de cuatro componentes SMS. La ejecución funcional y la validación de objetivos futuros se conservan en las fases propietarias y F18. [Resultados de diseño](validacion.json).

El ensayo SQL comprueba integridad y aislamiento básicos en una instancia local descartable. La validación aeronáutica queda sujeta a permiso, configuración, autoridad y constancias emitidas para cada organización. La interfaz de prototipo permite explorar navegación y captura ficticia. El ensayo representativo con técnicos, accesibilidad integral, disponibilidad, costo real y restauración de infraestructura comercial se asignan a fases posteriores.

La selección de proveedor/región, textos AFAC pendientes de cotejo integral, datos autorizados y participantes se registran junto con las puertas de activación. [Dependencias](../roadmap/dependencias.json).

## Comandos y archivos

[Inventario de archivos por fase](inventario.md).

Revisión inicial con `pdfinfo`, `pdftotext -layout`, `pdfimages -list`, `pdftoppm` y lectura DOCX con XML más CRC del ZIP. Generación con `python3 scripts/validation/contracts.py` y `python3 scripts/validation/catalogs.py`. Validación principal con `python3 scripts/validation/validate_block_01.py` en entorno virtual. Estado Git inspeccionado localmente, repositorio inicializado en esta carpeta y originales sin cambios de contenido.

## Revalidación de interfaz y estado por fase

La prueba de navegador encontró un desbordamiento a 360 px en Exportaciones. Se corrigieron tamaños mínimos y contenedor de tabla. El ensayo automatizado navega todas las rutas en 1,366 y 360 px, comprueba el ancho y recorre captura, revisión, recuperación de la edición, acuse y wireframe. Se ejecuta con `node tests/specification/prototipo.mjs` o con `--with-browser` en el validador principal.

- **F00 · Cierre condicionado.** Investigación, trazabilidad y fuentes oficiales base disponibles. Falta cotejo integral de instrumentos AFAC y de los textos/documentos autorizados registrados en EXT-02, EXT-03 y EXT-07.
- **F01 · Diseño validado.** Cobertura del baseline, entidades, estados, roles y pruebas enlazados. La organización debe validar sus matrices, autorizaciones y procedimientos.
- **F02 · Contratos de diseño validados.** El DDL se cargó y se probaron invariantes en PostgreSQL 16. El contrato OpenAPI 3.1 se valida de forma estática. Las guardas de servicio y autorización por campo quedan en los módulos futuros.
- **F03 · Diseño navegable validado.** El prototipo usa layouts compartidos y un flujo interactivo de captura. El resto de las vistas permite revisar navegación, estado y campos mediante datos vacíos o sintéticos. Logo definitivo y resultados de sesiones representativas quedan pendientes.

**Estado global de ingeniería**. Cierre condicionado de F00 con base genérica habilitada para iniciar F04. Dictamen de aplicabilidad, validación con taller y preparación comercial de producción siguen pendientes.

La revisión posterior endureció el backend y difirió UX definitivo. Los resultados y el estado vigente se encuentran en el [informe de endurecimiento](endurecimiento.md).

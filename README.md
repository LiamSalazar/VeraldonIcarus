# Veraldon Icarus

Diseño de un SaaS para que talleres aeronáuticos mexicanos operen su SMS, registren peligros y mitigaciones y preparen evidencia trazable. Incluye reportes, investigación, riesgo, cumplimiento, documentos, garantía y promoción. Icarus prepara información para decisiones humanas. Quedan fuera ERP MRO, liberación de aeronavegabilidad y certificación.

| Área | Artefactos |
|---|---|
| Fuentes | [Manifiesto](docs/research/manifiesto.json), originales preservados en `documentation/` |
| F00 | [Investigación](docs/research/investigacion.md), [datos](docs/research/datos.md), [matriz regulatoria](docs/regulatory/matriz.json) |
| F01 | [Dominio](docs/domain/dominio.md), [requisitos](docs/requirements/trazabilidad.json), [pruebas](docs/testing/aceptacion.json) |
| F02 | [Arquitectura](docs/architecture/arquitectura.md), [SQL](docs/architecture/database/reference.sql), [API](docs/api/openapi.json), [seguridad](docs/architecture/seguridad.md), [operación](docs/operations/operacion.md) |
| F03 | [Experiencia](docs/design/experiencia.md), [pantallas](docs/design/inventario.json), [prototipo](prototypes/ux/index.html) |
| Estado | [Expediente del Bloque I](docs/audits/cierre.md), [validaciones](docs/audits/validacion.md), [dependencias](docs/roadmap/dependencias.json), [handoff F04](docs/roadmap/fase04.md) |

## Reproducir la validación

Usar Python 3.12, Node 22, Poppler (`pdfinfo`, `pdftotext`) y binarios PostgreSQL 16 localizables mediante `pg_config`. El ensayo SQL usa un clúster temporal sin listener TCP y se ejecuta con usuario local no root.

```bash
python3 -m venv .venv
.venv/bin/pip install -r scripts/validation/requirements.txt
.venv/bin/python scripts/validation/validate_block_01.py
```

Para cambios en fuentes estructuradas, ejecutar `python3 scripts/validation/contracts.py` y `python3 scripts/validation/catalogs.py`, revisar diff y volver a validar. El parámetro `--without-postgres` permite ejecutar validaciones documentales y registra la omisión del ensayo SQL. Añadir `--with-browser` para ejecutar la prueba de Firefox en modo headless. Abrir el prototipo directamente en navegador para navegar las pantallas y recorrer una captura sintética.

Las decisiones de arquitectura, permisos, SQL, API y diseño se fijan para la implementación posterior. La configuración aeronáutica y comercial queda sujeta al registro de dependencias externas. El repositorio contiene artefactos de diseño y pruebas de especificación.

## Línea base backend-first

Consultar el [informe de endurecimiento](docs/audits/endurecimiento.md), el [contrato de integridad](docs/architecture/backend-integridad.md) y la [matriz semántica](docs/api/cobertura.json). Para regenerar la cobertura, ejecutar además `.venv/bin/python scripts/validation/semantic.py`. La validación backend ejecuta ensayos de credenciales e invitaciones y carreras en PostgreSQL descartable. La opción de navegador queda disponible para trabajo UX posterior. F04 puede avanzar con clientes HTTP y pruebas de servicios mientras continúa diferido el diseño visual definitivo.

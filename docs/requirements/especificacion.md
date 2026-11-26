# Especificación funcional canónica

[Requisitos](trazabilidad.json) contiene el texto íntegro de cada FR y NFR, prioridad, flujo, módulo, entidades, fase, dependencias y pruebas. El origen se conserva en los cinco documentos de [línea base](../research/manifiesto.json). Especificación y pruebas son artefactos de ingeniería, con ejecución futura en módulos propietarios.

## Liberaciones y servicio

R1 incluye todo P0 y los cierres de seguridad de la Especificación Maestra. Configurar un espacio inicialmente vacío, con flujos de captura, evaluación, mitigación y evidencias. Los mecanismos documentales deterministas y la salida portable son parte de R1. P1 sujeto a autorización, datos y validación, deshabilitado cuando falte evidencia. P2 reservado para evolución, como predictores con utilidad probada, mecanismos AFAC autorizados e integración bidireccional profunda. Las fases F00–F19 son del producto. Las fases SMS I–IV pertenecen al proceso ante la autoridad y se registran por organización.

| Capacidad | Regla de aceptación transversal |
|---|---|
| Captura y participación | Menos de una página inicial para orientación, borrador recuperable, envío idempotente, privacidad configurable y folio sólo tras persistir. |
| Modelado operacional | Reportes y observaciones conservan origen. Un peligro vincula consecuencias. El riesgo se evalúa por consecuencia y versión aprobada. |
| Automatización | Reusar expediente como fuente para tareas y artefactos. Cada salida se vincula a datos, versión, plantilla y actor. |
| Garantía y promoción | Indicadores trazables, revisiones de cambio, auditorías, capacitación, comunicación y Junta con responsables. |
| Integraciones | Importación opcional, previsualización, trazabilidad y reconciliación, exportación con formato portable. Deshabilitar conectores sin autorización. |
| Inteligencia | Referencias curadas y búsqueda determinista para arranque. Clasificación, predicción y generación condicionadas por autorización, datos, evaluación y presupuesto. |
| Límites | El taller decide riesgos, competencias y procedimientos. Sólo una actuación verificable de AFAC habilita estado oficial. Icarus carece de funciones de liberación de aeronavegabilidad y ERP. |

Cada trabajo de [roadmap](../roadmap/fases.json) toma su cola por atributo `phase` de la matriz canónica. Las tareas de implementación usan criterios del catálogo de aceptación, con revisión de la evidencia y de invariantes de [dominio](../domain/dominio.md). Una fase se acepta cuando soporta sus procesos completos, incluidos permiso, error, operación, soporte, portabilidad e integridad de datos.

# Diseño de producto

La [matriz de pantallas](pantallas.txt) es la fuente de rutas, acciones, actores, requisitos, permisos y estados críticos. Cada ruta tiene versión de alta fidelidad y modo de wireframe en el [prototipo](../../prototypes/ux/index.html). El shell personal prioriza captura y seguimiento, SMS organiza por ciclo y cumplimiento, y dirección abre decisiones e indicadores. Las rutas futuras se muestran como diseño. La identidad tipográfica es provisional, con texto Veraldon Icarus.

## Navegación y comportamiento

```mermaid
flowchart LR
  S[Sesión] --> P[Personal]
  S --> B[Bandeja SMS]
  S --> D[Dirección]
  Q[QR] --> R[Captura móvil]
  P --> R
  R --> F[Confirmación y seguimiento]
  B --> I[Peligros e investigación]
  I --> V[Riesgo, controles y eficacia]
  B --> C[Cumplimiento y documentos]
  B --> G[Garantía y promoción]
  B --> N[Observatorio y asistente]
  D --> G
  D --> V
```

| Componente | Comportamiento |
|---|---|
| Shell y navegación | Contexto de organización persistente, enlace directo, foco visible, navegación móvil que pueda colapsarse. No mostrar recursos sin permiso. |
| Campos y formulario | Etiqueta siempre visible, ayuda y error asociados, grupos por tarea, explicación de valores desconocidos. Tras error, conservar datos permitidos y enfocar resumen con enlaces a campos. |
| Tabla, filtros y paginación | Encabezados y orden accesibles, filtros aplicados visibles, desplazamiento horizontal en tablas anchas, versión móvil por filas prioritarias. |
| Estado y riesgo | Etiqueta textual y pictograma, pauta visual para pendiente, fallido e inconcluso. Matriz con encabezados de escalas y explicación de la celda. |
| Evidencia y adjuntos | Mostrar tamaño, tipo, progreso y resultado del escaneo; recurso en cuarentena sin vista ni descarga. |
| Dialogo y notificación | Dialogo sólo para decisión; retorno de foco, Escape y confirmación con resultado. Mensaje de estado vía región viva sin desplazar foco. |
| Gráfico, indicadores y Gantt | Tabla equivalente, unidad y fuente, fechas previstas y reales, dependencia explícita. Mostrar estado vacío cuando falte cobertura. |
| Historial | Mostrar antes/después, actor autorizado, evidencia y fecha. Diferenciar versión de documento, revisión interna y constancia oficial. |

Tokens en [JSON](tokens.json). Grid de 12 columnas a escritorio y una columna de captura móvil. Objetivo táctil 44 px, contraste de texto normal 4.5:1, grande 3:1 y controles 3:1. Validar con teclado, lector de pantalla, 320/360 px, zoom de 400 %, movimiento reducido, texto ampliado y ausencia de trampas de foco. Mantener iconografía con etiqueta y gráficos con alternativa tabular. Referencia [WCAG 2.2](https://www.w3.org/TR/WCAG22/).

## Estados y criterios

| Situación | Comportamiento y criterio verificable |
|---|---|
| Sin historial / primer reporte | Invitar a acción inicial que el perfil pueda ejecutar. Sin gráficas inventadas. Una recepción válida muestra folio y enlace de seguimiento. |
| Incompleto / sin resultados | Identificar campo, denominador o criterio faltante. Conservar filtros cambiables. |
| Carga / error | Mostrar progreso y después resultado o código legible con referencia de soporte. Reintentos de mutación conservan clave. |
| Sin conexión / borrador | Advertir antes de enviar, recuperar borrador protegido, diferenciar pendiente de confirmación y limpiar borrador al cerrar sesión o expirar. |
| Sin permiso | Ocultar datos y mostrar vía de retorno sin confirmar existencia de recursos externos al ámbito. |
| Matriz ausente / documento por aprobar | Deshabilitar acción formal y enlazar a configuración o estado de revisión si el perfil puede consultarlo. |
| Cuarentena / acción vencida | Mostrar bloqueos de descarga y fechas confirmadas. Incluir explicación textual. |
| Conflicto de concurrencia | Retener edición local, cargar revisión vigente y pedir reconciliación explícita sin sobrescritura automática. |
| IA agotada / proveedor caído | Comunicar motivo y permitir documentos, reportes y exportación por rutas normales. |
| Exportación en proceso | Indicar cola o fallo. Descarga autorizada sólo después de éxito. |

Cada pantalla aplica visibilidad por permiso y alcance, conserva entradas válidas en error, ofrece salida al grupo y se valida mediante los AC de sus requisitos. Captura guiada tiene revisión previa, confirmación posterior y entrada directa móvil. Los permisos y estados de este artefacto se verifican frente a los catálogos y los tiempos se miden con usuarios autorizados en F17/F18.

## Protocolo representativo

Planificar tareas de captura, búsqueda documental, expediente y seguimiento con técnicos habituales, gestor SMS y dirección. Reclutar por nivel de experiencia y tipo de dispositivo, fijar escenarios equivalentes y alternar orden manual/Icarus. Registrar muestra, exclusiones previas, configuración, conexión, campos requeridos, tiempo activo, interacciones, errores, completitud y comprensión de riesgo y estado. Medir desde apertura hasta recepción confirmada y reportar mediana, cuantiles, tasa de finalización y dispersión. Captura simple pasa con mediana ≤60 s y campos obligatorios completos. Para el resto reportar diferencia pareada de tiempos y calidad equivalente. Registrar resultados agregados y clasificar problemas de accesibilidad. El prototipo permite ensayo formativo, sin resultados representativos atribuidos.

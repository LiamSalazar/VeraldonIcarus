const SCREENS = [
  {
    "route": "permisos",
    "group": "Administración",
    "title": "Administración y permisos",
    "actor": "Administrador",
    "goal": "Administrar membresías y vigencias",
    "data": "Rol, base, vigencia, suplencia y auditoría",
    "action": "Revisar otorgamiento",
    "permit": "admin",
    "requirements": [
      "FR-001",
      "FR-002",
      "FR-031",
      "FR-043"
    ],
    "flow": "alta",
    "exception": "Conflicto de autoridad o MFA pendiente",
    "tests": [
      "AC-02",
      "AC-03",
      "AC-06",
      "AC-17",
      "AC-21",
      "AC-27",
      "AC-37",
      "ACX-01"
    ],
    "states": [
      "carga",
      "vacío",
      "error",
      "sin permiso",
      "Conflicto de autoridad o MFA pendiente"
    ]
  },
  {
    "route": "exportaciones",
    "group": "Administración",
    "title": "Exportaciones",
    "actor": "Administrador",
    "goal": "Preparar copia autorizada y reconstruible",
    "data": "Ámbito, formato, volumen y manifiesto",
    "action": "Solicitar exportación",
    "permit": "read",
    "requirements": [
      "FR-027",
      "FR-028",
      "FR-033",
      "FR-038",
      "FR-042",
      "FR-060"
    ],
    "flow": "datos",
    "exception": "Exportación en procesamiento",
    "tests": [
      "AC-10",
      "AC-11",
      "AC-17",
      "AC-22",
      "AC-28",
      "AC-37",
      "ACX-06",
      "ACX-09"
    ],
    "states": [
      "carga",
      "vacío",
      "error",
      "sin permiso",
      "Exportación en procesamiento"
    ]
  },
  {
    "route": "costos",
    "group": "Administración",
    "title": "Configuración y costos",
    "actor": "Dirección",
    "goal": "Revisar consumo y topes",
    "data": "Ventana, almacenamiento, tareas, IA y presupuesto",
    "action": "Revisar presupuesto",
    "permit": "usage",
    "requirements": [
      "FR-039",
      "FR-059"
    ],
    "flow": "datos",
    "exception": "Presupuesto agotado o cálculo pendiente",
    "tests": [
      "AC-35",
      "ACX-10",
      "ACX-14"
    ],
    "states": [
      "carga",
      "vacío",
      "error",
      "sin permiso",
      "Presupuesto agotado o cálculo pendiente"
    ]
  },
  {
    "route": "implementacion",
    "group": "Cumplimiento",
    "title": "Implementación y Gantt",
    "actor": "Responsable SMS",
    "goal": "Gestionar hitos y dependencias por fase",
    "data": "Fase, responsable, fecha y constancia",
    "action": "Planificar hito",
    "permit": "regulate",
    "requirements": [
      "FR-019",
      "FR-020",
      "FR-043"
    ],
    "flow": "regulatorio",
    "exception": "Fecha oficial desconocida",
    "tests": [
      "AC-21",
      "AC-29",
      "AC-31",
      "ACX-05"
    ],
    "states": [
      "carga",
      "vacío",
      "error",
      "sin permiso",
      "Fecha oficial desconocida"
    ]
  },
  {
    "route": "faltantes",
    "group": "Cumplimiento",
    "title": "Análisis de faltantes",
    "actor": "Responsable SMS",
    "goal": "Determinar faltantes desde el inventario",
    "data": "Requisito, revisión, aplicabilidad y evidencia",
    "action": "Revisar aplicabilidad",
    "permit": "regulate",
    "requirements": [
      "FR-019",
      "FR-020",
      "FR-052"
    ],
    "flow": "regulatorio",
    "exception": "Sin evaluación o N/A sin motivo",
    "tests": [
      "AC-21",
      "AC-29",
      "AC-31",
      "ACX-05"
    ],
    "states": [
      "carga",
      "vacío",
      "error",
      "sin permiso",
      "Sin evaluación o N/A sin motivo"
    ]
  },
  {
    "route": "observaciones",
    "group": "Cumplimiento",
    "title": "Observaciones de AFAC",
    "actor": "Responsable SMS",
    "goal": "Mantener expediente de respuesta y constancia",
    "data": "Referencia, plazo, responsable, respuesta y acuse",
    "action": "Preparar respuesta",
    "permit": "regulate",
    "requirements": [
      "FR-029",
      "FR-050"
    ],
    "flow": "regulatorio",
    "exception": "Respuesta sin acuse",
    "tests": [
      "AC-15",
      "AC-29",
      "ACX-05"
    ],
    "states": [
      "carga",
      "vacío",
      "error",
      "sin permiso",
      "Respuesta sin acuse"
    ]
  },
  {
    "route": "biblioteca",
    "group": "Cumplimiento",
    "title": "Biblioteca documental",
    "actor": "Responsable SMS",
    "goal": "Localizar la versión aplicable",
    "data": "Categoría, revisión, clasificación y vigencia",
    "action": "Buscar documentos",
    "permit": "read",
    "requirements": [
      "FR-018",
      "FR-030"
    ],
    "flow": "regulatorio",
    "exception": "Sin resultados o en cuarentena",
    "tests": [
      "AC-11",
      "AC-16",
      "AC-30",
      "AC-37",
      "ACX-06"
    ],
    "states": [
      "carga",
      "vacío",
      "error",
      "sin permiso",
      "Sin resultados o en cuarentena"
    ]
  },
  {
    "route": "comparacion",
    "group": "Cumplimiento",
    "title": "Comparación de manuales",
    "actor": "Responsable SMS",
    "goal": "Examinar cambios y páginas efectivas",
    "data": "Versiones, páginas y referencias",
    "action": "Preparar enmienda",
    "permit": "document",
    "requirements": [
      "FR-018",
      "FR-051",
      "FR-053"
    ],
    "flow": "regulatorio",
    "exception": "Documento pendiente de aprobación",
    "tests": [
      "AC-30",
      "AC-32",
      "AC-37",
      "ACX-06",
      "ACX-10",
      "ACX-16"
    ],
    "states": [
      "carga",
      "vacío",
      "error",
      "sin permiso",
      "Documento pendiente de aprobación"
    ]
  },
  {
    "route": "expedientes",
    "group": "Cumplimiento",
    "title": "Generación de expedientes",
    "actor": "Responsable SMS",
    "goal": "Reconstruir documentos desde una instantánea",
    "data": "Plantilla, fuentes, versión, trabajo y constancias",
    "action": "Generar borrador",
    "permit": "document",
    "requirements": [
      "FR-028",
      "FR-029",
      "FR-049"
    ],
    "flow": "regulatorio",
    "exception": "Plantilla en revisión o trabajo en cola",
    "tests": [
      "AC-11",
      "AC-15",
      "AC-28",
      "AC-29",
      "AC-36",
      "AC-37",
      "ACX-05",
      "ACX-06"
    ],
    "states": [
      "carga",
      "vacío",
      "error",
      "sin permiso",
      "Plantilla en revisión o trabajo en cola"
    ]
  },
  {
    "route": "notificaciones",
    "group": "Cumplimiento",
    "title": "Notificaciones externas",
    "actor": "Responsable SMS",
    "goal": "Preparar y acreditar presentación",
    "data": "Tipo, fuente, plazo, canal y acuse",
    "action": "Preparar expediente",
    "permit": "regulate",
    "requirements": [
      "FR-029",
      "FR-041"
    ],
    "flow": "regulatorio",
    "exception": "Canal no autorizado",
    "tests": [
      "AC-15",
      "AC-29",
      "ACX-05",
      "ACX-09"
    ],
    "states": [
      "carga",
      "vacío",
      "error",
      "sin permiso",
      "Canal no autorizado"
    ]
  },
  {
    "route": "auditorias",
    "group": "Garantía",
    "title": "Auditorías",
    "actor": "Auditor",
    "goal": "Revisar lista y hallazgos con evidencia",
    "data": "Alcance, lista, criterio, evidencia y disposición",
    "action": "Planificar auditoría",
    "permit": "audit",
    "requirements": [
      "FR-017"
    ],
    "flow": "garantia",
    "exception": "N/A requiere justificación",
    "tests": [
      "AC-08",
      "AC-13",
      "ACX-07"
    ],
    "states": [
      "carga",
      "vacío",
      "error",
      "sin permiso",
      "N/A requiere justificación"
    ]
  },
  {
    "route": "cambios",
    "group": "Garantía",
    "title": "Gestión del cambio",
    "actor": "Responsable SMS",
    "goal": "Revisar impactos antes y después",
    "data": "Alcance, fecha, plan, riesgos y revisión",
    "action": "Registrar cambio",
    "permit": "mitigate",
    "requirements": [
      "FR-024"
    ],
    "flow": "garantia",
    "exception": "Falta evaluación previa",
    "tests": [
      "AC-13",
      "ACX-07"
    ],
    "states": [
      "carga",
      "vacío",
      "error",
      "sin permiso",
      "Falta evaluación previa"
    ]
  },
  {
    "route": "indicadores",
    "group": "Garantía",
    "title": "Indicadores SPI y SPT",
    "actor": "Dirección",
    "goal": "Entender desempeño y cobertura",
    "data": "Objetivo, fórmula, ventana, fuente y denominador",
    "action": "Filtrar período",
    "permit": "read",
    "requirements": [
      "FR-025",
      "FR-026",
      "FR-056",
      "FR-058"
    ],
    "flow": "garantia",
    "exception": "Sin historial o denominador faltante",
    "tests": [
      "AC-14",
      "AC-20",
      "AC-34",
      "AC-36",
      "ACX-07",
      "ACX-17"
    ],
    "states": [
      "carga",
      "vacío",
      "error",
      "sin permiso",
      "Sin historial o denominador faltante"
    ]
  },
  {
    "route": "junta",
    "group": "Garantía",
    "title": "Junta de Control",
    "actor": "Dirección",
    "goal": "Gestionar acuerdos y responsables",
    "data": "Convocatoria, asistentes, acuerdos, acta",
    "action": "Programar junta",
    "permit": "govern",
    "requirements": [
      "FR-021"
    ],
    "flow": "garantia",
    "exception": "Falta constancia del acuerdo",
    "tests": [
      "AC-12",
      "ACX-08"
    ],
    "states": [
      "carga",
      "vacío",
      "error",
      "sin permiso",
      "Falta constancia del acuerdo"
    ]
  },
  {
    "route": "emergencias",
    "group": "Garantía",
    "title": "Emergencias y simulacros",
    "actor": "Responsable SMS",
    "goal": "Mantener plan y registro de ejercicio",
    "data": "Plan, coordinador, fecha, resultados y evidencia",
    "action": "Programar simulacro",
    "permit": "govern",
    "requirements": [
      "FR-022"
    ],
    "flow": "garantia",
    "exception": "Plan pendiente de aprobación",
    "tests": [
      "ACX-08"
    ],
    "states": [
      "carga",
      "vacío",
      "error",
      "sin permiso",
      "Plan pendiente de aprobación"
    ]
  },
  {
    "route": "direccion",
    "group": "Garantía",
    "title": "Resumen de dirección",
    "actor": "Dirección",
    "goal": "Revisar decisiones y desempeño",
    "data": "Decisiones, objetivos, implementación y cobertura",
    "action": "Abrir indicadores",
    "permit": "read",
    "requirements": [
      "FR-013",
      "FR-020",
      "FR-025",
      "FR-026",
      "FR-056",
      "FR-058"
    ],
    "flow": "garantia",
    "exception": "Sin historial o aprobaciones",
    "tests": [
      "AC-06",
      "AC-14",
      "AC-20",
      "AC-21",
      "AC-27",
      "AC-29",
      "AC-34",
      "AC-36",
      "ACX-02",
      "ACX-05",
      "ACX-07",
      "ACX-17"
    ],
    "states": [
      "carga",
      "vacío",
      "error",
      "sin permiso",
      "Sin historial o aprobaciones"
    ]
  },
  {
    "route": "acceso",
    "group": "Inicio",
    "title": "Inicio de sesión",
    "actor": "Personal",
    "goal": "Abrir sesión segura",
    "data": "Organización, proveedor de identidad",
    "action": "Continuar con identidad",
    "permit": "member",
    "requirements": [
      "FR-002"
    ],
    "flow": "alta",
    "exception": "Sesión expirada o MFA pendiente",
    "tests": [
      "AC-02",
      "AC-06",
      "AC-27",
      "ACX-01"
    ],
    "states": [
      "carga",
      "vacío",
      "error",
      "sin permiso",
      "Sesión expirada o MFA pendiente"
    ]
  },
  {
    "route": "alta",
    "group": "Inicio",
    "title": "Alta de organización",
    "actor": "Administrador de plataforma",
    "goal": "Crear espacio vacío",
    "data": "Nombre legal, nombre visible, zona horaria",
    "action": "Crear borrador",
    "permit": "platform_onboard",
    "requirements": [
      "FR-001",
      "FR-043"
    ],
    "flow": "alta",
    "exception": "Organización no autorizada",
    "tests": [
      "AC-17",
      "AC-21",
      "ACX-01"
    ],
    "states": [
      "carga",
      "vacío",
      "error",
      "sin permiso",
      "Organización no autorizada"
    ]
  },
  {
    "route": "configuracion",
    "group": "Inicio",
    "title": "Configuración inicial",
    "actor": "Administrador",
    "goal": "Determinar qué puede habilitarse",
    "data": "Base, políticas, autoridades y constancias",
    "action": "Revisar configuración",
    "permit": "admin",
    "requirements": [
      "FR-011",
      "FR-013",
      "FR-043"
    ],
    "flow": "alta",
    "exception": "Política o constancia pendiente",
    "tests": [
      "AC-05",
      "AC-06",
      "AC-21",
      "AC-27",
      "ACX-02"
    ],
    "states": [
      "carga",
      "vacío",
      "error",
      "sin permiso",
      "Política o constancia pendiente"
    ]
  },
  {
    "route": "observatorio",
    "group": "Inteligencia",
    "title": "Observatorio externo",
    "actor": "Responsable SMS",
    "goal": "Buscar antecedentes y revisar su pertinencia",
    "data": "Fuente, componente, narrativa, versión y limitación",
    "action": "Revisar pertinencia",
    "permit": "triage",
    "requirements": [
      "FR-034",
      "FR-037",
      "FR-054",
      "FR-055"
    ],
    "flow": "datos",
    "exception": "Sin fuente disponible o sin autorización",
    "tests": [
      "AC-16",
      "AC-26",
      "AC-33",
      "AC-38",
      "ACX-09",
      "ACX-10",
      "ACX-11"
    ],
    "states": [
      "carga",
      "vacío",
      "error",
      "sin permiso",
      "Sin fuente disponible o sin autorización"
    ]
  },
  {
    "route": "asistente",
    "group": "Inteligencia",
    "title": "Asistente de IA",
    "actor": "Responsable SMS",
    "goal": "Consultar evidencia autorizada con citas",
    "data": "Ámbito, pregunta, citas, límites y revisión",
    "action": "Consultar evidencia",
    "permit": "review_ai",
    "requirements": [
      "FR-035",
      "FR-036",
      "FR-040",
      "FR-053",
      "FR-055",
      "FR-059"
    ],
    "flow": "datos",
    "exception": "Presupuesto agotado o proveedor no disponible",
    "tests": [
      "AC-16",
      "AC-32",
      "AC-35",
      "AC-38",
      "ACX-10",
      "ACX-11",
      "ACX-14",
      "ACX-16"
    ],
    "states": [
      "carga",
      "vacío",
      "error",
      "sin permiso",
      "Presupuesto agotado o proveedor no disponible"
    ]
  },
  {
    "route": "bandeja",
    "group": "Operación SMS",
    "title": "Centro de trabajo SMS",
    "actor": "Responsable SMS",
    "goal": "Resolver pendientes según autoridad",
    "data": "Asignación, vencimiento, prioridad aprobada, tipo",
    "action": "Abrir pendiente",
    "permit": "read",
    "requirements": [
      "FR-032",
      "FR-048"
    ],
    "flow": "riesgo",
    "exception": "Sin pendientes o suplencia vencida",
    "tests": [
      "AC-27",
      "ACX-04"
    ],
    "states": [
      "carga",
      "vacío",
      "error",
      "sin permiso",
      "Sin pendientes o suplencia vencida"
    ]
  },
  {
    "route": "peligros",
    "group": "Operación SMS",
    "title": "Registro de peligros",
    "actor": "Responsable SMS",
    "goal": "Revisar procedencia, confirmar y registrar consecuencias",
    "data": "Categoría, origen, pertinencia, contexto y consecuencia",
    "action": "Registrar identificación",
    "permit": "triage",
    "requirements": [
      "FR-007",
      "FR-008",
      "FR-047"
    ],
    "flow": "investigacion",
    "exception": "Fuente aún sin confirmar",
    "tests": [
      "AC-04",
      "AC-05",
      "AC-26",
      "AC-33"
    ],
    "states": [
      "carga",
      "vacío",
      "error",
      "sin permiso",
      "Fuente aún sin confirmar"
    ]
  },
  {
    "route": "investigacion",
    "group": "Operación SMS",
    "title": "Expediente de investigación",
    "actor": "Investigador",
    "goal": "Separar hechos, declaraciones y factores",
    "data": "Alcance, cronología, hallazgos, evidencias",
    "action": "Solicitar revisión",
    "permit": "investigate",
    "requirements": [
      "FR-010"
    ],
    "flow": "investigacion",
    "exception": "Historial incompleto",
    "tests": [
      "AC-09"
    ],
    "states": [
      "carga",
      "vacío",
      "error",
      "sin permiso",
      "Historial incompleto"
    ]
  },
  {
    "route": "evaluacion",
    "group": "Operación SMS",
    "title": "Evaluación de riesgo",
    "actor": "Investigador",
    "goal": "Evaluar una consecuencia con su metodología",
    "data": "Consecuencia, versión, probabilidad, gravedad, justificación",
    "action": "Solicitar decisión",
    "permit": "investigate",
    "requirements": [
      "FR-006",
      "FR-011",
      "FR-012",
      "FR-013"
    ],
    "flow": "riesgo",
    "exception": "Matriz no configurada",
    "tests": [
      "AC-05",
      "AC-06",
      "AC-21",
      "AC-27",
      "ACX-02"
    ],
    "states": [
      "carga",
      "vacío",
      "error",
      "sin permiso",
      "Matriz no configurada"
    ]
  },
  {
    "route": "matriz",
    "group": "Operación SMS",
    "title": "Matriz configurable",
    "actor": "Autoridad",
    "goal": "Cotejar celdas y reglas de aceptación",
    "data": "Escalas, criterios, versión, evidencia y autoridad",
    "action": "Revisar para activación",
    "permit": "accept",
    "requirements": [
      "FR-011",
      "FR-013"
    ],
    "flow": "riesgo",
    "exception": "Celdas incompletas o autoridad vencida",
    "tests": [
      "AC-05",
      "AC-06",
      "AC-21",
      "AC-27",
      "ACX-02"
    ],
    "states": [
      "carga",
      "vacío",
      "error",
      "sin permiso",
      "Celdas incompletas o autoridad vencida"
    ]
  },
  {
    "route": "historial",
    "group": "Operación SMS",
    "title": "Historial inicial y residual",
    "actor": "Autoridad",
    "goal": "Comparar decisiones con su contexto",
    "data": "Celdas, matrices, fecha, autoridad, controles",
    "action": "Revisar decisión residual",
    "permit": "accept",
    "requirements": [
      "FR-012",
      "FR-013",
      "FR-016"
    ],
    "flow": "riesgo",
    "exception": "Sin reevaluación registrada",
    "tests": [
      "AC-05",
      "AC-06",
      "AC-07",
      "AC-08",
      "AC-27",
      "ACX-02",
      "ACX-04"
    ],
    "states": [
      "carga",
      "vacío",
      "error",
      "sin permiso",
      "Sin reevaluación registrada"
    ]
  },
  {
    "route": "controles",
    "group": "Operación SMS",
    "title": "Controles",
    "actor": "Responsable SMS",
    "goal": "Registrar barrera y comprobar aplicación",
    "data": "Alcance, efecto esperado, dueño y evidencia",
    "action": "Registrar control",
    "permit": "mitigate",
    "requirements": [
      "FR-014"
    ],
    "flow": "riesgo",
    "exception": "Evidencia en cuarentena",
    "tests": [
      "AC-07",
      "AC-08",
      "ACX-04"
    ],
    "states": [
      "carga",
      "vacío",
      "error",
      "sin permiso",
      "Evidencia en cuarentena"
    ]
  },
  {
    "route": "mitigaciones",
    "group": "Operación SMS",
    "title": "Mitigaciones",
    "actor": "Responsable de acción",
    "goal": "Ejecutar y documentar CAPA",
    "data": "Responsable, plazo confirmado, evidencia y acción",
    "action": "Registrar ejecución",
    "permit": "execute",
    "requirements": [
      "FR-015",
      "FR-032"
    ],
    "flow": "riesgo",
    "exception": "Acción vencida o versión cambiada",
    "tests": [
      "AC-07",
      "AC-08",
      "AC-12",
      "AC-27",
      "ACX-04"
    ],
    "states": [
      "carga",
      "vacío",
      "error",
      "sin permiso",
      "Acción vencida o versión cambiada"
    ]
  },
  {
    "route": "eficacia",
    "group": "Operación SMS",
    "title": "Verificación de eficacia",
    "actor": "Verificador",
    "goal": "Evaluar control con independencia",
    "data": "Método, criterio, evidencia y resultado",
    "action": "Registrar verificación",
    "permit": "verify",
    "requirements": [
      "FR-016"
    ],
    "flow": "riesgo",
    "exception": "Conflicto de interés o resultado inconcluso",
    "tests": [
      "AC-07",
      "AC-08",
      "ACX-04"
    ],
    "states": [
      "carga",
      "vacío",
      "error",
      "sin permiso",
      "Conflicto de interés o resultado inconcluso"
    ]
  },
  {
    "route": "reportar",
    "group": "Personal",
    "title": "Reportar un peligro",
    "actor": "Técnico",
    "goal": "Enviar un reporte desde QR o sesión",
    "data": "Qué observaste, ubicación, fecha y precisión, privacidad, evidencia",
    "action": "Revisar reporte",
    "permit": "capture",
    "requirements": [
      "FR-003",
      "FR-004",
      "FR-006",
      "FR-009",
      "FR-044",
      "FR-045"
    ],
    "flow": "captura",
    "exception": "QR vencido, política ausente o sin conexión",
    "tests": [
      "AC-01",
      "AC-02",
      "AC-03",
      "AC-05",
      "AC-06",
      "AC-19",
      "AC-22",
      "AC-23",
      "AC-24",
      "AC-25",
      "AC-37",
      "ACX-03",
      "ACX-15"
    ],
    "states": [
      "carga",
      "vacío",
      "error",
      "sin permiso",
      "QR vencido, política ausente o sin conexión"
    ]
  },
  {
    "route": "seguimiento",
    "group": "Personal",
    "title": "Seguimiento del reporte",
    "actor": "Técnico",
    "goal": "Consultar estado y respuesta autorizada",
    "data": "Credencial de seguimiento, folio, mensajes aprobados",
    "action": "Consultar mi reporte",
    "permit": "track",
    "requirements": [
      "FR-005",
      "FR-046"
    ],
    "flow": "captura",
    "exception": "Acceso expirado o sin mensajes",
    "tests": [
      "AC-01",
      "AC-25"
    ],
    "states": [
      "carga",
      "vacío",
      "error",
      "sin permiso",
      "Acceso expirado o sin mensajes"
    ]
  },
  {
    "route": "capacitacion",
    "group": "Personal",
    "title": "Capacitación",
    "actor": "Técnico",
    "goal": "Consultar actividades pertinentes",
    "data": "Sesión, audiencia, contenido y competencia",
    "action": "Consultar formación",
    "permit": "member",
    "requirements": [
      "FR-023",
      "FR-057"
    ],
    "flow": "garantia",
    "exception": "Sin formación asignada",
    "tests": [
      "AC-25",
      "ACX-08"
    ],
    "states": [
      "carga",
      "vacío",
      "error",
      "sin permiso",
      "Sin formación asignada"
    ]
  },
  {
    "route": "comunicaciones",
    "group": "Personal",
    "title": "Comunicaciones",
    "actor": "Técnico",
    "goal": "Consultar comunicaciones y registrar acuse",
    "data": "Audiencia, documento vigente y fecha",
    "action": "Consultar comunicaciones",
    "permit": "member",
    "requirements": [
      "FR-023",
      "FR-046",
      "FR-057"
    ],
    "flow": "garantia",
    "exception": "Sin publicaciones autorizadas",
    "tests": [
      "AC-25",
      "ACX-08"
    ],
    "states": [
      "carga",
      "vacío",
      "error",
      "sin permiso",
      "Sin publicaciones autorizadas"
    ]
  }
];

# Veraldon Icarus — Anexo técnico de diseño B1.0

**24/11/2026 · Complemento del expediente VI-B1-001 y PRD v1.1.** Este anexo es una especificación lógica para implementación, no una migración SQL ni un servidor API ejecutado. Todas las reglas locales y roles se activan tras aprobación del taller. El CSV de trazabilidad conserva los requisitos y pruebas originales.

## 1. Contratos de datos y propiedad de módulos

Convenciones: `id uuid`, `tenant_id uuid`, `created_at timestamptz`, `created_by uuid?` en entidades privadas. `?` denota opcional. `version int` en objetos mutables. Toda FK privada se resuelve por `(tenant_id, id)`; relaciones N:M mediante tablas de vínculo explícitas con unicidad. Un valor desconocido no es cero; usar estado de dato y motivo. No usar borrado en cascada sobre expedientes o decisiones. Los identificadores de usuarios de OIDC se resuelven mediante `(issuer, subject)`; las autorizaciones se determinan desde la pertenencia activa al tenant, no por correo.

### Identidad y configuración
| Entidad | Campos de dominio (además de los comunes) | Restricción |
|---|---|---|
| tenant | legal_name, display_name, permit_ref?, timezone, status, onboarding_status | status draft/active/suspended; sin presuponer fase SMS |
| site | name, code, timezone, address?, active | unique(tenant,code) |
| team | site_id, name, active | ámbito por base |
| user_ref | issuer, subject, display_name?, email? | identidad global restringida |
| membership | user_ref_id, tenant_id, status, invited_at, revoked_at? | unicidad de pertenencia |
| role / permission / grant | code, action, resource, scope; member_id, role_id, scope_id?, valid_from, valid_to? | no elevar privilegios por delegación |
| delegation | grant_id, delegator_id, delegate_id, from, until, reason, approval_id | no crear autoridad superior |
| policy_version | kind, revision, effective_from?, document_version_id, approved_by?, approved_at?, supersedes_id? | aprobado inmutable; kinds: reporting/privacy/risk/authority/retention |
| taxonomy_version / taxonomy_term | revision, status; parent_term_id?, code, label, domain, source_ref?, local_review_id? | IDs estables, revisión explícita |
| asset_reference | type, external_id?, label, part_number?, serial_number?, source_ref?, verified_at? | metadatos SMS; no inventario MRO |

### Reportes, peligros e investigaciones
| Entidad | Campos | Restricción |
|---|---|---|
| report | folio, mode, status, site_id?, team_id?, occurred_at?, date_precision, received_at?, subject, narrative, location_text?, reported_consequence?, preliminary_probability?, preliminary_severity?, possible_causes?, immediate_actions?, proposed_mitigations?, policy_version_id, submit_key | folio único tenant; original sellado al envío; política local determina campos |
| reporter_identity | report_id, encrypted_identity, encrypted_contact, key_ref, disclosure_policy_id | acceso independiente; no indexar en búsqueda general |
| report_event | report_id, event_type, author_id?, at, reason?, revision_payload | append-only |
| report_access_token | site_id?, token_digest, scope, expires_at?, revoked_at?, use_limits | nunca guardar secreto en claro |
| followup_message | report_id, direction, body, approved_by?, sent_at?, visibility | canal restringido, no exponer tercero |
| hazard_identification | method reactive/proactive, source_type, source_id/reference, observed_at?, narrative, review_status, reviewed_by?, relevance_reason? | vínculo explícito; fuente externa no equivale a ocurrencia |
| hazard | code, title, description, taxonomy_term_id, site_id?, activity_ref?, status, owner_id? | uno o varios orígenes confirmados |
| report_hazard / identification_hazard | report_id o identification_id, hazard_id, linked_by, linked_at | N:M, sin cruce tenant |
| consequence | hazard_id, context, possible_outcome, status | evaluación por consecuencia |
| investigation | code, assigned_to, trigger_reason, scope, status, conclusion_version_id? | activación según procedimiento |
| investigation_report / investigation_hazard | investigation_id, report_id/hazard_id | N:M |
| timeline_event | investigation_id, occurred_at?, sequence, fact_type, description, source_ref | separar hecho, declaración e hipótesis |
| finding | investigation_id? o audit_item_id?, classification, statement, evidence_ref, reviewed_by?, status | no convertir hipótesis en causa comprobada |
| evidence / attachment | blob_key, sha256, size_bytes, content_type, scan_status, classification, origin, captured_at?, uploader_id?, retention_class | archivo privado; no publicar antes de escaneo |
| evidence_link | evidence_id, target_type, target_id, purpose, visibility | resolver con vínculo tipado o validador estricto; autorización por destino |

### Evaluación y mitigación
| Entidad | Campos | Restricción |
|---|---|---|
| risk_method / risk_matrix_version | name, revision, status, probability_scale, severity_scale, authority_policy_id, effective_at?, approval_id? | escalas y matriz validadas antes de activar |
| risk_cell | matrix_version_id, probability_code, severity_code, risk_index, tolerability, escalation_rule_id | una celda por combinación |
| risk_assessment | consequence_id, matrix_version_id, kind initial/residual/review, previous_id?, probability_code, severity_code, risk_cell_id, rationale, status, assessed_at, assessor_id | celda derivada en servidor; aprobada inmutable |
| assessment_control | assessment_id, control_id, application_id?, justification | N:M; evidencia asociada |
| assessment_decision | assessment_id, decision, authority_policy_id, grant_id, approver_id, reason, decided_at | decisión autorizada; prohibir autoaprobación cuando la política lo exija |
| control | description, objective, type, owner_id?, expected_effect, status | definición versionada |
| control_application | control_id, consequence_id, applied_at?, status, evidence_id? | aplicación ≠ eficacia |
| action | source_type, source_ref, control_id?, owner_id, due_at?, due_source?, description, status, priority_source?, executed_at? | plazo desconocido explícito; historial de reaperturas |
| effectiveness_check | action_id/control_application_id, verifier_id, criterion, method, planned_at?, evaluated_at?, outcome, evidence_ref, rationale | resultado effective/ineffective/inconclusive; sin eficacia automática |
| authority_notice | related_report_id?, type, legal_reference, obligation_review, channel, deadline_at?, deadline_source?, status, receipt_ref?, submitted_at?, submitted_by? | distinguir SMS voluntario, obligatorio y aviso técnico; no envío automático no autorizado |

### Cumplimiento y documentación
| Entidad | Campos | Restricción |
|---|---|---|
| regulatory_source / regulatory_revision | publisher, jurisdiction, canonical_url; revision, published_at?, effective_at?, retrieved_at, hash?, access_status | catálogo compartido de fuentes públicas; versiones congeladas |
| requirement_version | source_revision_id, clause, summary, applicable_to, supersedes_id? | no sobrescribir historial |
| applicability | requirement_version_id, decision, reason, approved_by?, reviewed_at? | unknown/applicable/not_applicable; N/A justificado |
| compliance_evidence | applicability_id, evidence_id/document_version_id, reviewer_id?, result, reviewed_at? | evidencia localizada/revisada no equivale a aprobación |
| gap_item / implementation_milestone | requirement_id, gap_status, owner_id, due_date?, dependency_ids; sms_phase, target_date?, official_status, approval_evidence_id? | fase aprobada solo con constancia; dependencias sin ciclos |
| authority_observation / response_evidence | reference, received_at, text, due_at?, due_source?, owner, status; observation_id, submission_ref, document_version_id, receipt_id?, reviewed_at? | historial no destructivo |
| document / document_version | category, title, owner, classification; revision, file_id, sha256, state, approved_at?, approved_by?, supersedes_id? | original y revisiones conservados |
| document_section / amendment / effective_page | document_version_id, clause_key, page_from/to; previous_version_id, change_summary, affected_pages; page_no, revision, revision_date | cotejar paginación contra PDF real |
| template_version / generated_artifact | type, revision, input_schema, source_hash; template_version_id, snapshot_id, rendered_file_id, hash, generated_at, generated_by | reproducción y trazabilidad |
| retention_policy / legal_hold | category, period, start_event, approval; target_ref, reason, placed_at, released_at? | retención SMS aplicable 5 años; no borrar bajo hold |

### Garantía, gobernanza y promoción
| Entidad | Campos | Restricción |
|---|---|---|
| checklist_version / checklist_item | source_ref, revision, applicability; item_code, text, evidence_required | versionadas |
| audit / audit_item | schedule, scope, auditor_id, status; checklist_item_id, result, evidence_ref, observation | N/A motivado, hallazgos enlazados a acción |
| objective / metric_definition / metric_value | objective text, owner, validity; formula_code, unit, denominator_type, scale, target?, definition_version; period, numerator?, denominator?, value?, coverage_state, provenance | cálculo reproducible, sin división por cero |
| exposure_record | unit_type, activity_ref?, period, quantity, source, coverage, verified_at? | no mezclar unidades de exposición |
| meeting / decision | meeting_kind, scheduled_at, attendees, minutes_version_id?; meeting_id, decision, owner, due_at? | junta y acta con roles reales |
| training / qualification | subject, target_role, schedule, provider, content_version; member_id, completion_date, evidence_id, expires_at? | no inventar vigencia |
| communication / acknowledgement | title, document_version_id, audience_scope, published_at; communication_id, member_id, at | registrar acuse sin vigilancia punitiva |
| change_request | description, impact_scope, planned_date?, hazard_links, plan_ref, approved_by?, implementation_at?, review_at?, status | antes/durante/después |
| emergency_plan / exercise | document_version_id, coordinator, approved_at?; plan_id, exercise_type, scheduled_at, performed_at?, outcomes, evidence_ref | registro, no ejecución de respuesta de emergencia |

### Datos, IA y plataforma
| Entidad | Campos | Restricción |
|---|---|---|
| external_source / external_case | URL, license_note, geography, dataset_version, retrieved_at, schema_version; source_id, external_id, narrative?, fields, attribution, data_quality, source_hash | fuente pública separada de tenants; unique(source,external_id,version) |
| external_case_review | case_id, relevance, reason, reviewer_id, linked_hazard_id? | nunca crea un evento automáticamente |
| import_batch / import_row | source_file, mapping_version, status, preview_hash, committed_at?; row_index, validation_state, errors, target_ref? | commit idempotente y reconciliación |
| ai_run / retrieval_citation | use_case, model_version, prompt_version, status, cost, input_refs, output, review_state; run_id, document_version_id/case_id, locator, excerpt_hash | acceso revisado, PII minimizada, abstención |
| value_measurement / usage_cost | task_type, duration_ms, baseline_flag, quality_result, study_id; cost_type, period, units, cost_mxn, method | medición autorizada agregada |
| audit_event | actor_id?, action, aggregate_type, aggregate_id, correlation_id, occurred_at, before_hash?, after_hash?, outcome | append-only; evitar secretos y narrativas |
| outbox / job / notification | event_id, type, payload_refs, attempts, next_attempt, state; job_type, status, result_ref?, error_code?; channel, recipient_ref, template_version, delivery_status | procesamiento al menos una vez; consumidor deduplica |
| idempotency_key | principal_scope, endpoint, key_digest, payload_hash, result_ref, expires_at | reutilización de clave con payload distinto = conflicto |

## 2. Contratos de API y comandos

Prefijo `/api/v1`. Auth de sesión para rutas privadas; QR y seguimiento tienen tokens de alcance limitado. `If-Match` en cambios con concurrencia; `Idempotency-Key` en creación/comandos; todas las rutas devuelven representación filtrada por permisos. Los endpoints que contienen `/transition` reciben `target_state`, `reason`, `expected_version`; el servicio valida transición y autorización. No permitir PATCH arbitrario de estados.

| Ruta / método | Entrada esencial | Salida / guardas |
|---|---|---|
| POST /organizations | legal_name, timezone | tenant draft, creación por administrador autorizado |
| POST /organizations/{id}/activate | policy_version_ids, approval_refs | configuración revisada; no habilitar aceptación sin política |
| GET/POST /organizations/{id}/reports | filtros / payload reporte | paginado / folio y estado; no identidad protegida |
| POST /report-access/submit | token, payload, idempotency | folio, seguimiento separado; sin acceso a directorio |
| POST /report-access/track | tracking_secret | estado y mensajes autorizados; no folio como credencial |
| POST /reports/{id}/evidence | upload_id, purpose | evidencia en cuarentena hasta validación |
| POST /reports/{id}/triage | category, destination, reason | report_event, tareas derivadas |
| POST /reports/{id}/feedback | message, visibility | borrador/entrega según aprobación |
| POST /identifications | method, source_type/ref, narrative | observación pendiente de revisión |
| POST /hazards | description, category, sources | peligro candidato, sin riesgo inventado |
| POST /hazards/{id}/consequences | context, outcome | consecuencia vinculada |
| POST /investigations | report_ids, trigger_reason, investigator | expediente abierto |
| POST /investigations/{id}/findings | fact_type, statement, evidence_ids | hallazgo revisable |
| POST /risk-matrices/{id}/activate | revision, authority_policy, approval_ref | comprobar todas las celdas, versión y permiso |
| POST /hazards/{id}/assessments | consequence_id, matrix_version_id, probability, severity, rationale, controls, previous_id? | índice calculado por servidor; pendiente aprobación |
| POST /assessments/{id}/decision | decision, reason, expected_version | aprobación/rechazo por autoridad vigente |
| POST /controls | description, scope, expected_effect, owner | control propuesto |
| POST /actions | source_ref, description, owner, due_at? | acción asignada |
| POST /actions/{id}/transition | target_state, reason, evidence_ids | validación de estado y evidencia |
| POST /actions/{id}/effectiveness | criterion, method, outcome, evidence_ids, rationale | verificación separada; no cierre automático |
| POST /authority-notices | source_ref, type, legal_ref, channel, deadline_source? | preparación, no presentación |
| POST /authority-notices/{id}/acknowledgement | receipt_ref, submitted_at, channel | marcar presentado solo con constancia revisada |
| GET /work-inbox | scope, filters, cursor | tareas derivadas y aprobaciones autorizadas |
| GET /compliance/requirements | revision, phase, applicability | catálogo y evidencia autorizada |
| POST /compliance/applicability | requirement_version_id, decision, reason | revisión y motivación de N/A |
| POST /implementation/milestones | phase, planned_dates, dependencies, owner | cronograma, sin estado oficial inferido |
| POST /authority-observations | official_ref, text, due_source?, owner | observación recibida |
| POST /manuals/{id}/amendments | previous_version, new_version, changes, effective_pages | paquete de revisión pendiente de validación |
| POST /documents/generate | template_version, source_refs, snapshot_version | 202 job_id; PDF al terminar |
| POST /audits | checklist_version, scope, auditor, schedule | programa; hallazgos por item |
| POST /changes | impact_scope, plan_ref, expected_date | evaluación previa según política |
| POST /meetings / /training / /communications / /exercises | datos del recurso y evidencias | versiones y seguimiento según perfil |
| POST /metrics/definitions | objective_id, formula_code, denominator, target | revisión humana; catálogo de fórmulas seguro |
| GET /analytics/indicators | period, metric_ids, filters | numerador, denominador, value, coverage, provenance |
| POST /imports/preview | file_id, mapping_version | preview, errores, hash; sin modificar registros de dominio |
| POST /imports/{id}/commit | preview_hash, accepted_rows, expected_version | transacción o lotes explícitos con reconciliación |
| POST /exports | scope, format, include_evidence | job_id; manifiesto y acceso temporal |
| GET /external-cases | source, component, term, cursor | referencia, procedencia, limitaciones |
| POST /external-cases/{id}/review | relevance, rationale, hazard_id? | revisión de aplicabilidad local |
| POST /intelligence/query | use_case, query, scope | 202/resultado con citas, estado, review_required; presupuesto |
| POST /intelligence/manual-review | manual_version_id, requirement_ids | sugerencias con página y cita; no aprobación |
| POST /intelligence/runs/{id}/review | accept/modify/reject, reason | decisión humana y versión |
| GET /usage/costs | period, cost_types | agregado autorizado |
| GET /jobs/{id} | — | queued/running/succeeded/failed, result_ref si autorizado |

Ejemplo de payload de evaluación (fixture técnico; códigos solo ilustrativos, no matriz ATS):

```json
{
  "consequence_id": "<uuid>",
  "matrix_version_id": "<uuid>",
  "kind": "initial",
  "probability_code": "P3",
  "severity_code": "S2",
  "rationale": "Justificación documentada por el evaluador",
  "control_ids": [],
  "evidence_ids": []
}
```

Respuesta contiene `id`, `risk_cell_id`, `risk_index`, `tolerability`, `status`, `version`; no aceptar campos de índice/tolerabilidad suministrados por cliente. Si falta matriz válida, error de dominio `RISK_POLICY_NOT_ACTIVE`. Si no hay permiso, rechazo sin mutación. Toda evidencia se autoriza por pertenencia y recurso.

## 3. Esqueleto UX y casos de aceptación

- Reporte móvil: cabecera discreta → descripción → fecha/lugar → campos preliminares/privacidad según política → evidencia → revisión → confirmación → folio. Si falla conexión, recuperar borrador protegido y repetir con misma clave; no anunciar éxito anticipadamente. El usuario no debe recorrer el gestor SMS.
- Gestor: navegación izquierda, encabezado de contexto, bandeja ordenada por prioridad validada/plazo; pantalla de expediente con pestañas Hechos, Peligros, Riesgo, Controles, Evidencia, Notificación, Historial. Mostrar qué falta y acción permitida siguiente.
- Implementación: selector de fase regulatoria, lista de requisitos y evidencias, Gantt, observaciones, versiones, exportar expediente. Dos columnas de estado: revisión interna y constancia oficial.
- Riesgos: evaluación por consecuencia; matriz visible con texto de criterios, historial inicial/residual y responsable de decisión. Si no existe configuración, bloquear aceptación, no rellenar valores por defecto.
- Dirección: decisiones, objetivos, acuerdos, indicadores con calidad/cobertura; sin ranking de trabajadores. Un cero confirmado no se representa igual a falta de registros.
- Inteligencia: consulta con ámbito, respuesta con evidencias, limitaciones, alternativas, confirmación humana, aviso de indisponibilidad y presupuesto; rutas esenciales sin dependencia del modelo.
- Criterios: 360 px móvil, teclado/focus, contraste WCAG 2.2 AA por verificar, controles táctiles, mensajes en español y estados carga/vacío/error/sin permiso; prueba de captura mediana ≤60 s, sin sacrificar campos; comprobar AC-01,02,19,21–28,32–36.

## 4. Validaciones y bloqueos de liberación

1. Conjunto de fixture **sintético** en entorno separado; tenant comercial comienza vacío. Pruebas de al menos dos tenants, roles, adjuntos, búsquedas y exportaciones negativas.
2. Matriz de prueba aislada (ejemplo de manual de curso, no configuración del cliente). Probar celdas, cambio de versión, consecuencias múltiples, concurrencia, aprobación y control fallido.
3. Revisión de configuración obligatoria: manual y plan autorizados, autoridad y tolerabilidad, política de reporte/confidencialidad, notificaciones, retención, responsables y formatos. Permitir captura temprana conforme a política aprobada; no habilitar decisiones formales sin configuración.
4. La circular CA SSP-01/25 está identificada en el acuerdo oficial https://sidof.segob.gob.mx/notas/docFuente/5775530; no se obtuvo su PDF íntegro. Cotejar canales/plazos con especialista antes de parametrizarlos.
5. La lista AFAC de 12/10/2026 (https://www.gob.mx/cms/uploads/attachment/file/1108435/listado-nacionales-octubre-2026-12102026.pdf) identifica 270 talleres nacionales y ATS GDL con permiso 483, modalidad pública e indefinido; el listado no acredita las capacidades exactas ni aprobación SMS. El texto fue accesible, la captura del PDF devolvió 403. No usar los 270 como mercado accesible sin segmentación.
6. Validar los 60 FR y 16 NFR de v1.1 con sus 38 AC originales y pruebas adicionales específicas cuando la cobertura sea parcial. El CSV de trazabilidad no demuestra ejecución.
7. Cierre técnico: implementar y probar DDL y OpenAPI en F04–F05, con revisión de esquema y seguridad; revisar wireframes/prototipos y marca con usuarios autorizados antes de dar F03 por aceptada. Este anexo no certifica producción.

"""Generate relational and HTTP reference contracts from the authored catalogs."""
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DOCS = ROOT / "docs"
GLOBAL = {"tenant", "user_ref", "regulatory_source", "regulatory_revision",
          "requirement_version", "external_source", "external_case"}
APPEND_ONLY = {"audit_event", "consumer_receipt", "report_event", "assessment_decision", "investigation_revision",
               "generated_artifact", "ai_review_event", "regulatory_revision", "requirement_version",
               "external_case", "reporter_identity", "report_evidence", "assessment_evidence", "action_evidence", "investigation_evidence"}

def rows(path):
    return [line.split("|") for line in (DOCS / path).read_text().splitlines()
            if line.strip() and not line.startswith("#")]

def columns(text):
    return dict(token.split(":") for token in text.split())

MODEL = {name: (module, purpose, columns(fields), uniques.split())
         for module, name, purpose, fields, uniques in rows("domain/modelo.txt")}
MACHINES = {}
for machine, source, command, target, permission, guard in rows("domain/estados.txt"):
    MACHINES.setdefault(machine, []).append((source, command, target, permission, guard))

def states(machine):
    return sorted({state for origin, _, target, _, _ in MACHINES[machine]
                   for state in (origin, target)})

def literals(values):
    return ", ".join(f"'{value}'" for value in values)

SQL_TYPES = {"text":"text", "uuid":"uuid", "instant":"timestamptz", "int":"integer",
             "json":"jsonb", "bytes":"bytea", "hash":"text", "date":"date",
             "boolean":"boolean", "bigint":"bigint", "numeric":"numeric"}
CHECKS = {
    "policy_version": ["supersedes_id IS DISTINCT FROM id", "jsonb_typeof(rules)='object'"],
    "report_draft_access": ["expires_at > created_at"],
    "membership_invitation": [
        "expires_at > created_at",
        "(status = 'pending') = (resolved_at IS NULL)",
        "(status NOT IN ('accepted','declined')) = (resolution_key IS NULL)",
    ],
    "capture_qr": ["team_id IS NULL OR site_id IS NOT NULL"],
    "capture_credential": ["expires_at > created_at", "use_limit IS NULL OR (use_limit > 0 AND use_count <= use_limit)"],
    "capture_session": [
        "expires_at > created_at",
        "num_nonnulls(consumed_at, request_key, payload_hash, report_id, encrypted_receipt) IN (0,5)",
    ],
    "report_access_token": ["expires_at > created_at"],
    "reporter_identity": ["identity_source IN ('declared','oidc_verified')", "report_mode IN ('identified','confidential')"],
    "upload_reservation": [
        "num_nonnulls(session_id, member_id) = 1", "expected_size > 0", "expires_at > created_at",
        "(finalized_at IS NULL) = (evidence_id IS NULL)",
    ],
    "finding": ["num_nonnulls(investigation_id, audit_item_id) = 1"],
    "effectiveness_check": ["num_nonnulls(action_id, application_id) = 1",
                            "status = 'planned' OR (evidence_id IS NOT NULL AND evaluated_at IS NOT NULL AND rationale IS NOT NULL)"],
    "retrieval_citation": ["num_nonnulls(document_id, case_id) = 1"],
    "compliance_evidence": ["num_nonnulls(evidence_id, document_id) = 1"],
    "report": ["team_id IS NULL OR site_id IS NOT NULL", "mode IN ('identified','confidential','anonymous')",
               "(status = 'draft') = (received_at IS NULL)",
               "(date_precision = 'unknown' AND num_nonnulls(occurred_at, occurred_on, occurred_month) = 0) OR "
               "(date_precision = 'instant' AND occurred_at IS NOT NULL AND num_nonnulls(occurred_on, occurred_month) = 0) OR "
               "(date_precision = 'day' AND occurred_on IS NOT NULL AND num_nonnulls(occurred_at, occurred_month) = 0) OR "
               "(date_precision = 'month' AND occurred_month ~ '^[0-9]{4}-(0[1-9]|1[0-2])$' AND occurred_month IS NOT NULL AND num_nonnulls(occurred_at, occurred_on) = 0)",
               "btrim(narrative) <> ''"],
    "risk_matrix_version": ["status <> 'active' OR num_nonnulls(approved_by, approval_id, effective_at) = 3"],
    "risk_assessment": ["kind IN ('initial','residual','review')", "(kind = 'initial') = (previous_id IS NULL)", "previous_id IS DISTINCT FROM id"],
    "assessment_decision": ["decision IN ('approve','reject')"],
    "control_application": ["status <> 'applied' OR applied_at IS NOT NULL"],
    "authority_notice": ["status NOT IN ('filed','resolved') OR num_nonnulls(receipt_id, submitted_at, submitted_by) = 3",
                         "status <> 'resolved' OR outcome_id IS NOT NULL",
                         "deadline_at IS NULL OR deadline_source IS NOT NULL"],
    "authority_observation": ["status <> 'resolved' OR closure_id IS NOT NULL",
                              "due_at IS NULL OR due_source IS NOT NULL"],
    "action": ["due_at IS NULL OR due_source IS NOT NULL",
               "status NOT IN ('executed','closed') OR executed_at IS NOT NULL"],
    "document_version": ["supersedes_id IS DISTINCT FROM id","status NOT IN ('internal','filed','official','superseded') OR num_nonnulls(approved_by, approved_at) = 2",
                         "status NOT IN ('filed','official') OR filing_id IS NOT NULL",
                         "status <> 'official' OR official_id IS NOT NULL"],
    "implementation_milestone": ["sms_phase BETWEEN 1 AND 4", "status <> 'official' OR approval_evidence_id IS NOT NULL"],
    "milestone_dependency": ["milestone_id <> predecessor_id"],
    "authority_grant": ["valid_to IS NULL OR valid_to > valid_from"],
    "delegation": ["valid_to > valid_from"],
    "document_section": ["page_from > 0 AND page_to >= page_from"],
    "metric_value": ["period_end >= period_start", "denominator >= 0", "denominator IS DISTINCT FROM 0 OR value IS NULL",
                     "coverage_state IN ('unknown','no_observations','incomplete','confirmed')",
                     "coverage_state = 'confirmed' OR value IS NULL"],
    "exposure_record": ["period_end >= period_start", "quantity >= 0"],
    "evidence": ["size_bytes > 0"],
    "usage_cost": ["units >= 0 AND cost_mxn >= 0"],
    "outbox": ["num_nonnulls(lease_until,lease_token) = (CASE WHEN status='running' THEN 2 ELSE 0 END)"],
    "job": ["num_nonnulls(lease_until,lease_token) = (CASE WHEN status='running' THEN 2 ELSE 0 END)"],
    "usage_budget": ["limit_mxn >= 0"],
}
BROKER_TABLES = {
    "membership_invitation": "icarus_invitation",
    "report_draft_access": "icarus_vault",
    "capture_qr": "icarus_capture",
    "capture_credential": "icarus_capture",
    "capture_session": "icarus_capture",
    "capture_exchange": "icarus_capture",
    "report_access_token": "icarus_capture",
    "upload_reservation": "icarus_upload",
}
COMPOSITE = [
    ("reporter_identity", "report_id report_mode", "report", "id mode"),
    ("membership_invitation", "membership_id expected_user_id", "membership", "id user_id"),
    ("capture_qr", "site_id team_id", "team", "site_id id"),
    ("document_version", "document_id supersedes_id", "document_version", "document_id id"),
    ("policy_version", "kind supersedes_id", "policy_version", "kind id"),
    ("capture_exchange", "session_id credential_id", "capture_session", "id credential_id"),
    ("report", "site_id team_id", "team", "site_id id"),
    ("taxonomy_term", "taxonomy_id parent_id", "taxonomy_term", "taxonomy_id id"),
    ("audit_item", "checklist_id audit_id", "audit", "checklist_id id"),
    ("audit_item", "checklist_id checklist_item_id", "checklist_item", "checklist_id id"),
    ("risk_cell", "matrix_id probability_code", "risk_probability", "matrix_id code"),
    ("risk_cell", "matrix_id severity_code", "risk_severity", "matrix_id code"),
    ("risk_assessment", "matrix_id risk_cell_id", "risk_cell", "matrix_id id"),
    ("risk_assessment", "consequence_id previous_id", "risk_assessment", "consequence_id id"),
    ("assessment_control", "control_id application_id", "control_application", "control_id id"),
]

def lifecycle_triggers():
    """Bind database state transitions to the same edges used by the API."""
    statements = ["""
CREATE FUNCTION enforce_lifecycle() RETURNS trigger
LANGUAGE plpgsql SET search_path = pg_catalog, icarus, pg_temp AS $$
DECLARE
    new_state text := to_jsonb(NEW)->>TG_ARGV[0];
    old_state text;
BEGIN
    IF TG_OP='INSERT' THEN
        IF new_state IS DISTINCT FROM TG_ARGV[1] THEN
            RAISE EXCEPTION 'Estado inicial inválido: %', TG_TABLE_NAME USING ERRCODE='23514';
        END IF;
    ELSE
        old_state := to_jsonb(OLD)->>TG_ARGV[0];
        IF old_state IS DISTINCT FROM new_state AND
           NOT (TG_ARGV[2]::jsonb ? (old_state || ':' || new_state)) THEN
            RAISE EXCEPTION 'Transición inválida: %', TG_TABLE_NAME USING ERRCODE='23514';
        END IF;
        IF old_state IS DISTINCT FROM new_state AND NEW.version<>OLD.version+1 THEN
            RAISE EXCEPTION 'Versión de transición inválida' USING ERRCODE='23514';
        END IF;
    END IF;
    RETURN NEW;
END;
$$;"""]
    for entity, (_, _, fields, _) in MODEL.items():
        for field, machine in fields.items():
            if machine not in MACHINES:
                continue
            edges = MACHINES[machine]
            pairs = json.dumps(sorted({f"{origin}:{target}" for origin, _, target, _, _ in edges}))
            args = literals([field, edges[0][0], pairs])
            statements.append(f"CREATE TRIGGER lifecycle_{field} BEFORE INSERT OR UPDATE ON {entity} "
                              f"FOR EACH ROW EXECUTE FUNCTION enforce_lifecycle({args});")
    return statements

def sql_contract():
    statements = ["""-- Generado por contracts.py. Base desechable y vacía, bajo rol de migración.
BEGIN;
CREATE ROLE icarus_schema NOLOGIN NOBYPASSRLS;
CREATE ROLE icarus_runtime NOLOGIN NOBYPASSRLS;
CREATE ROLE icarus_vault NOLOGIN NOBYPASSRLS;
CREATE ROLE icarus_identity NOLOGIN NOBYPASSRLS;
CREATE ROLE icarus_invitation NOLOGIN NOBYPASSRLS;
CREATE ROLE icarus_capture NOLOGIN NOBYPASSRLS;
CREATE ROLE icarus_upload NOLOGIN NOBYPASSRLS;
CREATE ROLE icarus_scanner NOLOGIN NOBYPASSRLS;
CREATE ROLE icarus_public_ingest NOLOGIN NOBYPASSRLS;
CREATE SCHEMA icarus AUTHORIZATION icarus_schema;
GRANT USAGE ON SCHEMA icarus TO icarus_runtime, icarus_vault, icarus_public_ingest, icarus_identity,
    icarus_invitation, icarus_capture, icarus_upload, icarus_scanner;
SET LOCAL ROLE icarus_schema;
SET LOCAL search_path = icarus, pg_catalog;
ALTER DEFAULT PRIVILEGES REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC;"""]
    relations = []
    for name, (_, purpose, fields, uniques) in MODEL.items():
        private = name not in GLOBAL
        definitions = ["id uuid NOT NULL DEFAULT gen_random_uuid()",
                       "created_at timestamptz NOT NULL DEFAULT now()",
                       "version bigint NOT NULL DEFAULT 1 CHECK (version > 0)"]
        key = "tenant_id, id" if private else "id"
        definitions.append(f"PRIMARY KEY ({key})")
        if private:
            definitions += ["tenant_id uuid NOT NULL REFERENCES tenant(id)"]
        checks = list(CHECKS.get(name, []))
        for field, raw in fields.items():
            typ = raw.rstrip("?")
            sql_type = SQL_TYPES.get(typ, "uuid" if typ.startswith("@") else "text")
            definitions.append(f"{field} {sql_type}" + ("" if raw.endswith("?") else " NOT NULL"))
            if typ.startswith("@"):
                target = typ[1:]
                prefix = "tenant_id, " if target not in GLOBAL else ""
                if prefix and not private:
                    raise ValueError(f"Global a privado: {name}.{field}")
                relations.append((name, prefix + field, target, prefix + "id"))
            if typ in MACHINES:
                checks.append(f"{field} IN ({literals(states(typ))})")
            if typ == "hash":
                checks.append(f"{field} ~ '^[0-9a-f]{{64}}$'")
            if typ == "int":
                checks.append(f"{field} >= 0")
        for unique in uniques:
            keys = ", ".join(unique.split("+"))
            definitions.append(f"UNIQUE ({'tenant_id, ' if private else ''}{keys})")
        definitions.extend(f"CHECK ({check})" for check in checks)
        statements.append(f"-- {purpose}\nCREATE TABLE {name} (\n    " + ",\n    ".join(definitions) + "\n);")
    relations.extend((table, "tenant_id, " + ", ".join(keys.split()), target,
                      "tenant_id, " + ", ".join(target_keys.split()))
                     for table, keys, target, target_keys in COMPOSITE)
    for table, keys, target, target_keys in relations:
        statements += [f"ALTER TABLE {table} ADD FOREIGN KEY ({keys}) REFERENCES {target} ({target_keys});",
                       f"CREATE INDEX ON {table} ({keys});"]

    for name in MODEL:
        if name == "user_ref":
            statements.append("GRANT SELECT, INSERT ON user_ref TO icarus_identity;")
            continue
        if name in GLOBAL and name != "tenant":
            statements.append(f"GRANT SELECT ON {name} TO icarus_runtime;")
            statements.append(f"GRANT SELECT, INSERT ON {name} TO icarus_public_ingest;")
            continue
        role = "icarus_vault" if name == "reporter_identity" else BROKER_TABLES.get(name, "icarus_runtime")
        key = "id" if name == "tenant" else "tenant_id"
        predicate = f"{key} = nullif(current_setting('icarus.tenant_id', true), '')::uuid"
        grants = "SELECT, INSERT"
        if name not in APPEND_ONLY | {"evidence", "capture_exchange", "membership_invitation", "capture_session", "capture_credential", "membership", "upload_reservation", "report_draft_access"}:
            grants += ", UPDATE"
        statements += [f"ALTER TABLE {name} ENABLE ROW LEVEL SECURITY;",
                       f"ALTER TABLE {name} FORCE ROW LEVEL SECURITY;",
                       f"CREATE POLICY tenant_scope ON {name} TO {role} USING ({predicate}) WITH CHECK ({predicate});",
                       f"GRANT {grants} ON {name} TO {role};"]

    statements.append("""
CREATE UNIQUE INDEX risk_one_active_matrix ON risk_matrix_version (tenant_id, method_id)
    WHERE status = 'active';
CREATE INDEX report_queue ON report (tenant_id, status, received_at);
CREATE INDEX action_due ON action (tenant_id, owner_id, due_at);
CREATE INDEX outbox_ready ON outbox (tenant_id, status, next_attempt);
CREATE INDEX evidence_checksum ON evidence (tenant_id, sha256);

CREATE FUNCTION preserve_approved_assessment() RETURNS trigger
LANGUAGE plpgsql SET search_path = pg_catalog, icarus, pg_temp AS $$
BEGIN
    IF OLD.status IN ('approved', 'rejected') THEN
        RAISE EXCEPTION 'Decisión de riesgo inmutable';
    END IF;
    IF (to_jsonb(NEW)-ARRAY['status','version']) IS DISTINCT FROM (to_jsonb(OLD)-ARRAY['status','version']) THEN
        RAISE EXCEPTION 'Crear nueva revisión de evaluación' USING ERRCODE='23514';
    END IF;
    IF NEW.status IN ('approved', 'rejected') AND NOT EXISTS (
        SELECT FROM assessment_decision
        WHERE tenant_id=NEW.tenant_id AND assessment_id=NEW.id
          AND decision = CASE NEW.status WHEN 'approved' THEN 'approve' ELSE 'reject' END
    ) THEN
        RAISE EXCEPTION 'Registrar decisión antes de sellar evaluación';
    END IF;
    RETURN NEW;
END;
$$;
CREATE TRIGGER assessment_immutable BEFORE UPDATE ON risk_assessment
FOR EACH ROW EXECUTE FUNCTION preserve_approved_assessment();

CREATE FUNCTION preserve_matrix_cells() RETURNS trigger
LANGUAGE plpgsql SET search_path = pg_catalog, icarus, pg_temp AS $$
DECLARE
    matrix_status text;
BEGIN
    IF TG_OP = 'UPDATE' AND (NEW.tenant_id, NEW.matrix_id) <> (OLD.tenant_id, OLD.matrix_id) THEN
        RAISE EXCEPTION 'La celda o escala pertenece a su matriz original';
    END IF;
    IF TG_OP = 'DELETE' THEN
        SELECT status INTO STRICT matrix_status FROM risk_matrix_version
          WHERE tenant_id = OLD.tenant_id AND id = OLD.matrix_id FOR UPDATE;
    ELSE
        SELECT status INTO STRICT matrix_status FROM risk_matrix_version
          WHERE tenant_id = NEW.tenant_id AND id = NEW.matrix_id FOR UPDATE;
    END IF;
    IF matrix_status <> 'draft' THEN
        RAISE EXCEPTION 'Escalas y celdas congeladas';
    END IF;
    IF TG_OP = 'DELETE' THEN RETURN OLD; END IF;
    RETURN NEW;
END;
$$;
CREATE TRIGGER risk_cell_immutable BEFORE INSERT OR UPDATE OR DELETE ON risk_cell
FOR EACH ROW EXECUTE FUNCTION preserve_matrix_cells();
CREATE TRIGGER risk_probability_immutable BEFORE INSERT OR UPDATE OR DELETE ON risk_probability
FOR EACH ROW EXECUTE FUNCTION preserve_matrix_cells();
CREATE TRIGGER risk_severity_immutable BEFORE INSERT OR UPDATE OR DELETE ON risk_severity
FOR EACH ROW EXECUTE FUNCTION preserve_matrix_cells();

CREATE FUNCTION guard_matrix_change() RETURNS trigger
LANGUAGE plpgsql SET search_path = pg_catalog, icarus, pg_temp AS $$
BEGIN
    IF OLD.status <> 'draft' THEN
        IF OLD.status = 'retired' OR NEW.status <> 'retired' OR
           (to_jsonb(NEW) - ARRAY['status','version']) IS DISTINCT FROM
           (to_jsonb(OLD) - ARRAY['status','version']) THEN
            RAISE EXCEPTION 'Matriz publicada inmutable';
        END IF;
    ELSIF NEW.status = 'active' THEN
        IF NOT EXISTS (
            SELECT FROM policy_version p WHERE (p.tenant_id,p.id)=(NEW.tenant_id,NEW.authority_policy_id)
              AND p.status='approved' AND p.kind='authority' AND p.effective_from<=statement_timestamp() FOR SHARE
        ) THEN
            RAISE EXCEPTION 'RISK_POLICY_NOT_ACTIVE' USING ERRCODE='23514';
        END IF;
        IF NOT EXISTS (SELECT FROM risk_probability WHERE tenant_id=NEW.tenant_id AND matrix_id=NEW.id)
           OR NOT EXISTS (SELECT FROM risk_severity WHERE tenant_id=NEW.tenant_id AND matrix_id=NEW.id)
           OR EXISTS (
               SELECT FROM risk_probability p JOIN risk_severity s USING (tenant_id, matrix_id)
               WHERE p.tenant_id=NEW.tenant_id AND p.matrix_id=NEW.id
                 AND NOT EXISTS (SELECT FROM risk_cell c
                     WHERE c.tenant_id=p.tenant_id AND c.matrix_id=p.matrix_id
                       AND c.probability_code=p.code AND c.severity_code=s.code)
           ) THEN
            RAISE EXCEPTION 'Matriz incompleta';
        END IF;
    END IF;
    RETURN NEW;
END;
$$;
CREATE TRIGGER matrix_guard BEFORE UPDATE ON risk_matrix_version
FOR EACH ROW EXECUTE FUNCTION guard_matrix_change();

CREATE FUNCTION require_draft_matrix() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
    IF NEW.status <> 'draft' THEN
        RAISE EXCEPTION 'Crear matriz en borrador';
    END IF;
    RETURN NEW;
END;
$$;
CREATE TRIGGER matrix_initial BEFORE INSERT ON risk_matrix_version
FOR EACH ROW EXECUTE FUNCTION require_draft_matrix();

CREATE FUNCTION guard_new_assessment() RETURNS trigger
LANGUAGE plpgsql SET search_path = pg_catalog, icarus, pg_temp AS $$
DECLARE
    matrix_status text;
BEGIN
    SELECT status INTO STRICT matrix_status FROM risk_matrix_version
      WHERE tenant_id=NEW.tenant_id AND id=NEW.matrix_id FOR SHARE;
    IF matrix_status <> 'active' OR NEW.status <> 'pending' THEN
        RAISE EXCEPTION 'RISK_POLICY_NOT_ACTIVE o estado inicial inválido';
    END IF;
    IF NEW.previous_id IS NOT NULL AND NOT EXISTS (
        SELECT FROM risk_assessment previous WHERE (previous.tenant_id,previous.id)=(NEW.tenant_id,NEW.previous_id)
          AND previous.consequence_id=NEW.consequence_id
          AND (previous.status='approved' OR (NEW.kind='review' AND previous.status='rejected'))
    ) THEN
        RAISE EXCEPTION 'Antecedente de riesgo no sellado' USING ERRCODE='23514';
    END IF;
    RETURN NEW;
END;
$$;
CREATE TRIGGER assessment_initial BEFORE INSERT ON risk_assessment
FOR EACH ROW EXECUTE FUNCTION guard_new_assessment();
""")
    statements.append((DOCS / "architecture/database/domain-guards.sql").read_text().rstrip())
    statements.extend(lifecycle_triggers())
    statements.append("COMMIT;")
    return "\n\n".join(statements) + "\n"

ENUMS = {"reportmode":["identified","confidential","anonymous"], "decision":["approve","reject"],
         "exportformat":["csv","xlsx","pdf","zip"], "review":["accept","modify","reject"]}

ENUMS.update(dateprecision=["unknown","instant","day","month"],
             policykind=["reporting","privacy","risk","authority","retention"])

def capture_conditions(body, public):
    body["allOf"] = [
        {"if":{"properties":{"date_precision":{"const":precision}},"required":["date_precision"]},
         "then":{"required":list(required),
                 "not":{"anyOf":[{"required":[field]} for field in ("occurred_at","occurred_on","occurred_month") if field not in required]}}}
        for precision, required in [("unknown",()),("instant",("occurred_at",)),("day",("occurred_on",)),("month",("occurred_month",))]
    ]
    body["allOf"] += [
        {"if":{"not":{"required":["date_precision"]}},
         "then":{"not":{"anyOf":[{"required":[field]} for field in ("occurred_at","occurred_on","occurred_month")]}}},
    ]
    if "mode" in body["properties"]:
        body["allOf"].append({"if":{"properties":{"mode":{"const":"anonymous"}}},
                              "then":{"not":{"required":["identity"]}}})
    if public:
        body["allOf"].append({"if":{"properties":{"mode":{"const":"identified"}}},"then":{"required":["identity"]}})
    body["properties"]["narrative"]["pattern"] = r"\S"

def schema(raw):
    typ = raw.rstrip("?")
    if typ.startswith("@"):
        typ = "uuid"
    elif typ in MACHINES:
        return {"type":"string", "enum":states(typ)}
    if typ in ENUMS:
        return {"type":"string", "enum":ENUMS[typ]}
    if typ == "month":
        return {"type":"string", "pattern":"^[0-9]{4}-(0[1-9]|1[0-2])$"}
    if typ == "issuer":
        return {"type":"string","format":"uri","pattern":"^https://"}
    if typ == "declaredidentity":
        value = object_schema({"name":"text","contact":"text?"})
        value["writeOnly"] = True
        return value
    if typ in ("reportmodes","fieldnames"):
        return {"type":"array","uniqueItems":True,"items":schema("reportmode" if typ=="reportmodes" else "text")}
    if typ == "policyrules":
        return {"type":"object","maxProperties":50}
    if typ == "correction":
        value = object_schema({"narrative":"text?","location_text":"text?","source_note":"text?"})
        value["minProperties"] = 1
        return value
    if typ in ("uuid", "instant", "date"):
        return {"type":"string", "format":{"uuid":"uuid","instant":"date-time","date":"date"}[typ]}
    if typ in ("scales", "riskcells"):
        fields = ({"code":"text","label":"text","criterion":"text","ordinal":"int"} if typ=="scales"
                  else {"probability_code":"text","severity_code":"text","risk_index":"text",
                        "tolerability":"text","escalation_rule":"text"})
        return {"type":"array","minItems":1,"maxItems":500,"items":object_schema(fields)}
    if typ in ("uuids", "positiveints"):
        return {"type":"array", "maxItems":500, "uniqueItems":True,
                "items":schema("uuid") if typ == "uuids" else {"type":"integer","minimum":1}}
    if typ == "hash":
        return {"type":"string", "pattern":"^[0-9a-f]{64}$"}
    if typ == "text":
        return {"type":"string", "minLength":1, "maxLength":20000}
    return {"type":{"int":"integer","bigint":"integer","numeric":"number","boolean":"boolean","json":"object"}[typ]}

def object_schema(fields, nullable=False):
    properties = {}
    for key, typ in fields.items():
        value = schema(typ)
        if nullable and typ.endswith("?"):
            value = {"anyOf":[value, {"type":"null"}]}
        properties[key] = value
    return {"type":"object", "additionalProperties":False, "properties":properties,
            "required":[key for key, typ in fields.items() if nullable or not typ.endswith("?")]}

ROUTES = {
    "tenant":"organizations","membership":"memberships","policy_version":"policies","taxonomy_version":"taxonomies",
    "report":"reports","hazard_identification":"identifications","hazard":"hazards","investigation":"investigations",
    "finding":"findings","risk_matrix_version":"risk-matrices","control":"controls",
    "control_application":"control-applications","action":"actions","effectiveness_check":"effectiveness-checks",
    "authority_notice":"authority-notices","gap_item":"gaps","implementation_milestone":"implementation/milestones",
    "authority_observation":"authority-observations","document_version":"document-versions","audit":"audits",
    "change_request":"changes","model_version":"models","risk_assessment":"assessments",
}
EXTRA = {
    ("policy_version","approve"):"effective_from:instant",
    ("investigation","approve"):"conclusion:text evidence_ids:uuids",
    ("action","complete"):"evidence_ids:uuids executed_at:instant",
    ("change_request","approve"):"plan_id:uuid",
    ("finding","confirm"):"evidence_id:uuid",
    ("tenant","activate"):"policy_ids:uuids evidence_ids:uuids",
    ("report","triage"):"category:text destination_id:uuid?",
    ("risk_matrix_version","activate"):"authority_policy_id:uuid approval_id:uuid",
    ("effectiveness_check","verify_effective"):"evidence_id:uuid",
    ("effectiveness_check","verify_ineffective"):"evidence_id:uuid",
    ("effectiveness_check","verify_inconclusive"):"evidence_id:uuid",
    ("document_version","record_approval"):"official_id:uuid",
    ("document_version","record_filing"):"filing_id:uuid",
    ("implementation_milestone","record_approval"):"approval_evidence_id:uuid",
    ("authority_observation","resolve"):"closure_id:uuid",
    ("authority_observation","record_filing"):"receipt_id:uuid",
    ("authority_notice","record_filing"):"receipt_id:uuid submitted_at:instant",
    ("authority_notice","record_outcome"):"outcome_id:uuid",
}

ERRORS = {
    "400":["INVALID_REQUEST"], "401":["AUTH_REQUIRED","INVITATION_INVALID","CAPTURE_CREDENTIAL_INVALID","CAPTURE_SESSION_INVALID"], "403":["FORBIDDEN"],
    "404":["RESOURCE_NOT_FOUND"], "409":["STATE_CONFLICT","IDEMPOTENCY_CONFLICT","CONFLICT_OF_INTEREST",
         "RISK_POLICY_NOT_ACTIVE","REPORTING_POLICY_NOT_ACTIVE","EVIDENCE_QUARANTINED","PREVIEW_STALE"],
    "412":["VERSION_MISMATCH"], "422":["VALIDATION_FAILED","OFFICIAL_EVIDENCE_REQUIRED","EVIDENCE_REQUIRED"],
    "428":["VERSION_REQUIRED"], "429":["RATE_LIMITED","AI_BUDGET_EXHAUSTED"], "503":["AI_UNAVAILABLE","SERVICE_UNAVAILABLE"],
}

def ref(name):
    return {"$ref":f"#/components/schemas/{name}"}

def api_contract():
    paths, definitions = {}, {}
    permissions = dict((key, scope) for key, _, scope in rows("domain/permisos.txt"))
    operations = rows("api/operaciones.txt")
    for entity, route in ROUTES.items():
        fields = MODEL[entity][2]
        machine = next(typ for typ in fields.values() if typ in MACHINES)
        grouped = {}
        for origin, command, target, permission, guard in MACHINES[machine]:
            assert command not in grouped or grouped[command][:2] == (target, permission)
            grouped.setdefault(command, (target, permission, []))[2].append(f"{origin} → {target}. {guard}.")
        for command, (_, permit, origins) in grouped.items():
            if (entity, command) in {("membership","accept"),("risk_assessment","approve"),("risk_assessment","reject"),("model_version","validate")}:
                continue
            operations.append(["POST",f"/{route}/{{id}}/{command.replace('_','-')}", f"{entity}_{command}",
                               permit,entity," ".join(filter(None, ["reason:text", EXTRA.get((entity,command),"")])),
                               "-","command", " ".join(origins)])
    for method, path, oid, permit, entity, inputs, outputs, kind, *detail in operations:
        fields = MODEL[entity][2]
        projected = {} if outputs == "-" else {key:fields[key] if key in fields else {"created_at":"instant"}[key] for key in outputs.split()}
        common = {"id":"uuid", "version":"bigint"}
        if "status" in fields:
            common["status"] = fields["status"]
        item_name = f"{oid}Result"
        definitions[item_name] = object_schema(common | projected, nullable=True)
        if kind in ("qr", "track"):
            public = {"folio":schema("text"), "status":schema("report")}
            if kind == "qr":
                public["tracking_secret"] = {"type":"string","writeOnly":False,"minLength":32}
            else:
                public["approved_messages"] = {"type":"array","items":schema("text")}
            definitions[item_name] = {"type":"object","properties":public,
                                      "additionalProperties":False,"required":list(public)}
        if kind in ("upload", "qr-upload"):
            definitions[item_name] = {"type":"object","additionalProperties":False,
                "required":["upload_id","put_url","expires_at","required_headers"],
                "properties":{"upload_id":schema("uuid"),"put_url":{"type":"string","format":"uri"},
                              "expires_at":schema("instant"),
                              "required_headers":{"type":"object","additionalProperties":{"type":"string"}}}}
        if kind == "search":
            definitions[item_name] = object_schema({"resource_type":"text","resource_id":"uuid","label":"text"},
                                                   nullable=True)
        if kind == "assessment" or oid in ("decideAssessment","getAssessment"):
            definitions[item_name]["properties"].update(risk_index=schema("text"), tolerability=schema("text"))
            definitions[item_name]["required"] += ["risk_index","tolerability"]
        protected_outputs = {
            "exchange": {"capture_session":"text","expires_at":"instant"},
            "invite-issue": {"id":"uuid","version":"bigint","status":"invitation","expires_at":"instant"},
            "invite-reissue": {"id":"uuid","version":"bigint","status":"invitation","expires_at":"instant"},
            "qr-issue": {"id":"uuid","version":"bigint","capture_secret":"text","expires_at":"instant","use_limit":"int?"},
            "capture-policy": {"policy_revision":"int","modes":"reportmodes","required_fields":"fieldnames"},
            "disclosure": {"name":"text","contact":"text?","identity_source":"text"},
            "download": {"url":"issuer","expires_at":"instant"},
        }
        if kind in protected_outputs:
            definitions[item_name] = object_schema(protected_outputs[kind], nullable=True)
        if oid == "readRiskDecision":
            historic = {"matrix_revision":schema("int"),"risk_index":schema("text"),
                        "tolerability":schema("text"),"evidence_ids":schema("uuids"),
                        "controls":{"type":"array","items":object_schema(
                            {"id":"uuid","version":"bigint","description":"text"})}}
            definitions[item_name]["properties"].update(historic)
            definitions[item_name]["required"] += list(historic)
        result = ref(item_name)
        params = []
        for parameter in re.findall(r"\{([^}]+)\}", path):
            params.append({"in":"path","name":parameter,"required":True,"schema":schema("uuid")})
        if entity != "tenant" and kind not in ("qr","track","qr-upload","exchange","invite","capture-policy") and not path.startswith("/organizations/{id}"):
            params.append({"in":"header","name":"X-Organization-Id","required":True,"schema":schema("uuid"),
                           "description":"Contexto sujeto a autorización. El encabezado carece de autoridad por sí solo."})
        if kind in ("list","search"):
            params += [{"in":"query","name":"limit","schema":{"type":"integer","minimum":1,"maximum":100,"default":25}},
                       {"in":"query","name":"cursor","schema":{"type":"string","maxLength":1024}},
                       {"in":"query","name":"q","schema":{"type":"string","maxLength":250}}]
            filters = {
                "searchSafetyRecords":{"folio":"text","activity":"text","hazard_id":"uuid","asset_id":"uuid","state":"text"},
                "listReports":{"site_id":"uuid","received_after":"instant","received_before":"instant","folio":"text"},
                "listIndicators":{"period_start":"date","period_end":"date","definition_id":"uuid"},
                "listExternalCases":{"source_id":"uuid","component":"text"},
                "listUsageCosts":{"period_start":"date","period_end":"date","cost_type":"text"},
                "listTasks":{"assignee_id":"uuid","due_before":"instant","resource_type":"text"},
                "listRequirements":{"revision_id":"uuid","sms_phase":"int"},
                "listActions":{"owner_id":"uuid","due_before":"instant"},
            }
            params.extend({"in":"query","name":name,"schema":schema(typ)}
                          for name,typ in filters.get(oid,{}).items())
            if "status" in fields:
                params.append({"in":"query","name":"status","schema":schema(fields["status"])})
            result = {"type":"object","required":["items","next_cursor"],"additionalProperties":False,
                      "properties":{"items":{"type":"array","items":result},"next_cursor":{"type":["string","null"]}}}
        if method == "POST" and kind != "track":
            params.append({"in":"header","name":"Idempotency-Key","required":True,
                           "schema":{"type":"string","minLength":16,"maxLength":128}})
        if kind in ("command","invite-reissue","qr-issue"):
            params.append({"in":"header","name":"If-Match","required":True,
                           "schema":{"type":"string","pattern":'^"[1-9][0-9]*"$'}})
        success = {"async":"202","create":"201","qr":"201","assessment":"201","upload":"201","qr-upload":"201","exchange":"201","qr-issue":"201","invite-issue":"201","invite-reissue":"201"}.get(kind,"200")
        security = {"qr":"CaptureSession","qr-upload":"CaptureSession","capture-policy":"CaptureSession",
                    "exchange":"QrToken","track":"TrackingToken","invite":"InviteToken"}.get(kind,"OIDC")
        security_requirement = {security:[]}
        if kind=="invite":
            security_requirement["OIDC"] = []
        operation = {"operationId":oid, "tags":[MODEL[entity][0]],"security":[security_requirement],
                     "description":detail[0] if detail else f"{oid}. Ámbito autorizado: {permissions[permit]}.",
                     "x-permission":permit,"x-entity":entity,
                     "x-authorization":{"scope":permissions[permit],"object":"Resolver recurso y padre bajo el contexto autorizado",
                                        "fields":"Proyección explícita y ACL por campo, con denegación de la vista si falta permiso"},
                     "x-audit-event":oid if method=="POST" and kind!="track" else None,
                     "parameters":params,"responses":{success:{"description":"Resultado autorizado",
                     "content":{"application/json":{"schema":result}}}}}
        if kind=="search":
            operation["x-projection-sources"] = ["report","hazard","document_version","investigation","asset_reference"]
        if kind in ("qr","track","upload","qr-upload","exchange","qr-issue","invite","disclosure","download","capture-policy"):
            operation["responses"][success].setdefault("headers",{})["Cache-Control"] = {"schema":{"const":"no-store"}}
        if kind in ("command","create","detail","assessment","get","invite-issue","invite-reissue","qr-issue"):
            operation["responses"][success].setdefault("headers",{})["ETag"] = {
                "description":"Versión del agregado aplicable conforme a la ruta y comando","schema":{"type":"string"}}
        for code, codes in ERRORS.items():
            operation["responses"][code] = {"description":", ".join(codes), "content":{
                "application/problem+json":{"schema":ref("Problem")}}}
        if inputs:
            body = object_schema(columns(inputs))
            if oid in ("submitQr","createReport","reviseReportDraft"):
                capture_conditions(body, public=oid=="submitQr")
            if oid == "createPolicy":
                body["allOf"] = [{"if":{"properties":{"kind":{"const":"reporting"}}},
                    "then":{"properties":{"rules":{"type":"object","additionalProperties":False,
                        "required":["modes"],"properties":{"modes": schema("reportmodes") | {"minItems":1},
                            "required_fields":{"type":"array","uniqueItems":True,
                                "items":{"enum":["subject","location_text","date_precision","reported_consequence",
                                                 "preliminary_probability","preliminary_severity",
                                                 "possible_causes","immediate_actions","proposed_mitigations","evidence"]}}}}}}}]

            example = {"subject":"Ejemplo sintético","narrative":"Observación sintética de un área de trabajo",
                       "mode":"confidential","date_precision":"unknown"}
            media = {"schema":body}
            if oid == "submitQr":
                media["examples"] = {"synthetic":{"summary":"Fixture sintético","value":example}}
            operation["requestBody"] = {"required":True,"content":{"application/json":media}}
        assert method.lower() not in paths.setdefault(path, {})
        paths[path][method.lower()] = operation
    definitions["Problem"] = {"type":"object","additionalProperties":False,
        "required":["type","title","status","code","trace_id"],
        "properties":{"type":{"type":"string","format":"uri-reference"},"title":schema("text"),
            "status":{"type":"integer","minimum":400,"maximum":599},
            "code":{"type":"string","enum":sorted(code for codes in ERRORS.values() for code in codes)},
            "trace_id":schema("uuid"),"field_errors":{"type":"array","items":object_schema({"field":"text","code":"text"})}}}
    return {"openapi":"3.1.0","info":{"title":"Veraldon Icarus","version":"1.0.0-design",
                                    "description":"Contrato de diseño. Datos de ejemplos sintéticos."},
            "servers":[{"url":"/api/v1"}],"paths":paths,
            "components":{"schemas":definitions,"securitySchemes":{
                "OIDC":{"type":"http","scheme":"bearer","bearerFormat":"OIDC access token"},
                "QrToken":{"type":"apiKey","in":"header","name":"X-QR-Secret"},
                "CaptureSession":{"type":"apiKey","in":"header","name":"X-Capture-Session"},
                "InviteToken":{"type":"apiKey","in":"header","name":"X-Invitation-Secret"},
                "TrackingToken":{"type":"apiKey","in":"header","name":"X-Tracking-Token"}}}}

def write_json(path, content):
    path.write_text(json.dumps(content, ensure_ascii=False, indent=2) + "\n")

if __name__ == "__main__":
    (DOCS / "architecture/database/reference.sql").write_text(sql_contract())
    write_json(DOCS / "api/openapi.json", api_contract())

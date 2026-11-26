-- Generado por contracts.py. Base desechable y vacía, bajo rol de migración.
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
ALTER DEFAULT PRIVILEGES REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC;

-- Organización y puerta de alta
CREATE TABLE tenant (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (id),
    legal_name text NOT NULL,
    display_name text NOT NULL,
    timezone text NOT NULL,
    permit_ref text,
    status text NOT NULL,
    CHECK (status IN ('active', 'draft', 'suspended'))
);

-- Identidad OIDC global restringida
CREATE TABLE user_ref (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (id),
    issuer text NOT NULL,
    subject text NOT NULL,
    UNIQUE (issuer, subject)
);

-- Base de operación
CREATE TABLE site (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    name text NOT NULL,
    code text NOT NULL,
    timezone text NOT NULL,
    active boolean NOT NULL,
    UNIQUE (tenant_id, code)
);

-- Área de una base
CREATE TABLE team (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    site_id uuid NOT NULL,
    name text NOT NULL,
    active boolean NOT NULL,
    UNIQUE (tenant_id, site_id, name),
    UNIQUE (tenant_id, site_id, id)
);

-- Pertenencia y vigencia
CREATE TABLE membership (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    user_id uuid NOT NULL,
    invited_at timestamptz NOT NULL,
    status text NOT NULL,
    revoked_at timestamptz,
    UNIQUE (tenant_id, user_id),
    UNIQUE (tenant_id, id, user_id),
    CHECK (status IN ('active', 'invited', 'revoked'))
);

-- Rol adaptable
CREATE TABLE role (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    code text NOT NULL,
    label text NOT NULL,
    UNIQUE (tenant_id, code)
);

-- Acción reconocida
CREATE TABLE permission (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    code text NOT NULL,
    UNIQUE (tenant_id, code)
);

-- Permiso asignado a rol
CREATE TABLE role_permission (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    role_id uuid NOT NULL,
    permission_id uuid NOT NULL,
    UNIQUE (tenant_id, role_id, permission_id)
);

-- Otorgamiento con ámbito y vigencia
CREATE TABLE authority_grant (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    member_id uuid NOT NULL,
    role_id uuid NOT NULL,
    site_id uuid,
    valid_from timestamptz NOT NULL,
    valid_to timestamptz,
    revoked_at timestamptz,
    CHECK (valid_to IS NULL OR valid_to > valid_from)
);

-- Suplencia acotada
CREATE TABLE delegation (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    grant_id uuid NOT NULL,
    delegate_id uuid NOT NULL,
    approved_by uuid NOT NULL,
    valid_from timestamptz NOT NULL,
    valid_to timestamptz NOT NULL,
    reason text NOT NULL,
    revoked_at timestamptz,
    CHECK (valid_to > valid_from)
);

-- Política local versionada
CREATE TABLE policy_version (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    kind text NOT NULL,
    revision integer NOT NULL,
    status text NOT NULL,
    rules jsonb NOT NULL,
    document_id uuid NOT NULL,
    approved_by uuid,
    approved_at timestamptz,
    effective_from timestamptz,
    supersedes_id uuid,
    UNIQUE (tenant_id, kind, revision),
    UNIQUE (tenant_id, kind, id),
    CHECK (supersedes_id IS DISTINCT FROM id),
    CHECK (jsonb_typeof(rules)='object'),
    CHECK (revision >= 0),
    CHECK (status IN ('approved', 'draft', 'retired'))
);

-- Catálogo revisado localmente
CREATE TABLE taxonomy_version (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    revision integer NOT NULL,
    status text NOT NULL,
    reviewed_by uuid,
    UNIQUE (tenant_id, revision),
    CHECK (revision >= 0),
    CHECK (status IN ('approved', 'draft', 'retired'))
);

-- Término estable por revisión
CREATE TABLE taxonomy_term (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    taxonomy_id uuid NOT NULL,
    parent_id uuid,
    code text NOT NULL,
    label text NOT NULL,
    domain text NOT NULL,
    source_ref text NOT NULL,
    UNIQUE (tenant_id, taxonomy_id, code),
    UNIQUE (tenant_id, taxonomy_id, id)
);

-- Metadatos SMS de equipo o parte
CREATE TABLE asset_reference (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    kind text NOT NULL,
    external_id text,
    label text NOT NULL,
    part_number text,
    serial_number text,
    source_ref text NOT NULL,
    verified_at timestamptz
);

-- Original y estado de recepción
CREATE TABLE report (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    folio text NOT NULL,
    mode text NOT NULL,
    status text NOT NULL,
    site_id uuid,
    team_id uuid,
    occurred_at timestamptz,
    occurred_on date,
    occurred_month text,
    date_precision text NOT NULL,
    received_at timestamptz,
    subject text NOT NULL,
    narrative text NOT NULL,
    location_text text,
    reported_consequence text,
    preliminary_probability text,
    preliminary_severity text,
    possible_causes text,
    immediate_actions text,
    proposed_mitigations text,
    policy_id uuid NOT NULL,
    UNIQUE (tenant_id, folio),
    UNIQUE (tenant_id, id, mode),
    CHECK (team_id IS NULL OR site_id IS NOT NULL),
    CHECK (mode IN ('identified','confidential','anonymous')),
    CHECK ((status = 'draft') = (received_at IS NULL)),
    CHECK ((date_precision = 'unknown' AND num_nonnulls(occurred_at, occurred_on, occurred_month) = 0) OR (date_precision = 'instant' AND occurred_at IS NOT NULL AND num_nonnulls(occurred_on, occurred_month) = 0) OR (date_precision = 'day' AND occurred_on IS NOT NULL AND num_nonnulls(occurred_at, occurred_month) = 0) OR (date_precision = 'month' AND occurred_month ~ '^[0-9]{4}-(0[1-9]|1[0-2])$' AND occurred_month IS NOT NULL AND num_nonnulls(occurred_at, occurred_on) = 0)),
    CHECK (btrim(narrative) <> ''),
    CHECK (status IN ('closed', 'draft', 'received', 'triaged'))
);

-- Bóveda de identidad protegida
CREATE TABLE reporter_identity (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    report_id uuid NOT NULL,
    report_mode text NOT NULL,
    ciphertext bytea NOT NULL,
    key_ref text NOT NULL,
    disclosure_policy_id uuid NOT NULL,
    identity_source text NOT NULL,
    UNIQUE (tenant_id, report_id),
    CHECK (identity_source IN ('declared','oidc_verified')),
    CHECK (report_mode IN ('identified','confidential'))
);

-- Historia del reporte y correcciones
CREATE TABLE report_event (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    report_id uuid NOT NULL,
    author_id uuid,
    event_type text NOT NULL,
    reason text NOT NULL,
    revision_payload jsonb NOT NULL
);

-- Secreto exclusivo de seguimiento, ligado a un reporte
CREATE TABLE report_access_token (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    report_id uuid NOT NULL,
    digest text NOT NULL,
    expires_at timestamptz NOT NULL,
    revoked_at timestamptz,
    UNIQUE (tenant_id, digest),
    CHECK (expires_at > created_at),
    CHECK (digest ~ '^[0-9a-f]{64}$')
);

-- Retroalimentación filtrada
CREATE TABLE followup_message (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    report_id uuid NOT NULL,
    direction text NOT NULL,
    body text NOT NULL,
    approved_by uuid,
    sent_at timestamptz,
    visibility text NOT NULL
);

-- Observación clasificada y revisada
CREATE TABLE hazard_identification (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    method text NOT NULL,
    source_type text NOT NULL,
    source_ref text NOT NULL,
    observed_at timestamptz,
    narrative text NOT NULL,
    status text NOT NULL,
    reviewed_by uuid,
    relevance_reason text,
    CHECK (status IN ('confirmed', 'dismissed', 'proposed'))
);

-- Condición con potencial de daño
CREATE TABLE hazard (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    code text NOT NULL,
    title text NOT NULL,
    description text NOT NULL,
    taxonomy_term_id uuid NOT NULL,
    site_id uuid,
    asset_id uuid,
    status text NOT NULL,
    owner_id uuid,
    UNIQUE (tenant_id, code),
    CHECK (status IN ('archived', 'candidate', 'confirmed', 'dismissed'))
);

-- Reporte enlazado a peligro
CREATE TABLE report_hazard (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    report_id uuid NOT NULL,
    hazard_id uuid NOT NULL,
    linked_by uuid NOT NULL,
    UNIQUE (tenant_id, report_id, hazard_id)
);

-- Origen proactivo o reactivo confirmado
CREATE TABLE identification_hazard (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    identification_id uuid NOT NULL,
    hazard_id uuid NOT NULL,
    linked_by uuid NOT NULL,
    UNIQUE (tenant_id, identification_id, hazard_id)
);

-- Resultado posible por peligro
CREATE TABLE consequence (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    hazard_id uuid NOT NULL,
    context text NOT NULL,
    possible_outcome text NOT NULL
);

-- Expediente de investigación
CREATE TABLE investigation (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    code text NOT NULL,
    assigned_to uuid NOT NULL,
    trigger_reason text NOT NULL,
    scope text NOT NULL,
    status text NOT NULL,
    UNIQUE (tenant_id, code),
    CHECK (status IN ('closed', 'investigating', 'opened', 'review'))
);

-- Conclusión y fundamento sellados
CREATE TABLE investigation_revision (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    investigation_id uuid NOT NULL,
    revision integer NOT NULL,
    conclusion text NOT NULL,
    approved_by uuid NOT NULL,
    approved_at timestamptz NOT NULL,
    UNIQUE (tenant_id, investigation_id, revision),
    CHECK (revision >= 0)
);

-- Reportes del expediente
CREATE TABLE investigation_report (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    investigation_id uuid NOT NULL,
    report_id uuid NOT NULL,
    UNIQUE (tenant_id, investigation_id, report_id)
);

-- Peligros del expediente
CREATE TABLE investigation_hazard (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    investigation_id uuid NOT NULL,
    hazard_id uuid NOT NULL,
    UNIQUE (tenant_id, investigation_id, hazard_id)
);

-- Hecho declaración o hipótesis
CREATE TABLE timeline_event (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    investigation_id uuid NOT NULL,
    occurred_at timestamptz,
    sequence integer NOT NULL,
    fact_type text NOT NULL,
    description text NOT NULL,
    source_ref text NOT NULL,
    UNIQUE (tenant_id, investigation_id, sequence),
    CHECK (sequence >= 0)
);

-- Hallazgo con origen exclusivo
CREATE TABLE finding (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    investigation_id uuid,
    audit_item_id uuid,
    classification text NOT NULL,
    statement text NOT NULL,
    evidence_id uuid NOT NULL,
    reviewed_by uuid,
    status text NOT NULL,
    CHECK (num_nonnulls(investigation_id, audit_item_id) = 1),
    CHECK (status IN ('confirmed', 'draft', 'rejected'))
);

-- Objeto inmutable y estado de escaneo
CREATE TABLE evidence (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    blob_key text NOT NULL,
    sha256 text NOT NULL,
    size_bytes bigint NOT NULL,
    content_type text NOT NULL,
    status text NOT NULL,
    classification text NOT NULL,
    origin text NOT NULL,
    captured_at timestamptz,
    retention_class text NOT NULL,
    UNIQUE (tenant_id, blob_key),
    CHECK (size_bytes > 0),
    CHECK (sha256 ~ '^[0-9a-f]{64}$'),
    CHECK (status IN ('blocked', 'clean', 'quarantined'))
);

-- Familia de matrices
CREATE TABLE risk_method (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    name text NOT NULL,
    UNIQUE (tenant_id, name)
);

-- Metodología validada y congelada
CREATE TABLE risk_matrix_version (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    method_id uuid NOT NULL,
    revision integer NOT NULL,
    status text NOT NULL,
    authority_policy_id uuid NOT NULL,
    effective_at timestamptz,
    approved_by uuid,
    approval_id uuid,
    UNIQUE (tenant_id, method_id, revision),
    CHECK (status <> 'active' OR num_nonnulls(approved_by, approval_id, effective_at) = 3),
    CHECK (revision >= 0),
    CHECK (status IN ('active', 'draft', 'retired'))
);

-- Escala de probabilidad
CREATE TABLE risk_probability (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    matrix_id uuid NOT NULL,
    code text NOT NULL,
    label text NOT NULL,
    criterion text NOT NULL,
    ordinal integer NOT NULL,
    UNIQUE (tenant_id, matrix_id, code),
    CHECK (ordinal >= 0)
);

-- Escala de gravedad
CREATE TABLE risk_severity (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    matrix_id uuid NOT NULL,
    code text NOT NULL,
    label text NOT NULL,
    criterion text NOT NULL,
    ordinal integer NOT NULL,
    UNIQUE (tenant_id, matrix_id, code),
    CHECK (ordinal >= 0)
);

-- Resultado único por combinación
CREATE TABLE risk_cell (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    matrix_id uuid NOT NULL,
    probability_code text NOT NULL,
    severity_code text NOT NULL,
    risk_index text NOT NULL,
    tolerability text NOT NULL,
    escalation_rule text NOT NULL,
    UNIQUE (tenant_id, matrix_id, probability_code, severity_code),
    UNIQUE (tenant_id, matrix_id, id)
);

-- Evaluación formal trazable
CREATE TABLE risk_assessment (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    consequence_id uuid NOT NULL,
    matrix_id uuid NOT NULL,
    kind text NOT NULL,
    previous_id uuid,
    risk_cell_id uuid NOT NULL,
    rationale text NOT NULL,
    status text NOT NULL,
    assessed_at timestamptz NOT NULL,
    assessor_id uuid NOT NULL,
    UNIQUE (tenant_id, consequence_id, id),
    CHECK (kind IN ('initial','residual','review')),
    CHECK ((kind = 'initial') = (previous_id IS NULL)),
    CHECK (previous_id IS DISTINCT FROM id),
    CHECK (status IN ('approved', 'pending', 'rejected'))
);

-- Control considerado en evaluación
CREATE TABLE assessment_control (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    assessment_id uuid NOT NULL,
    control_id uuid NOT NULL,
    application_id uuid,
    justification text NOT NULL,
    UNIQUE (tenant_id, assessment_id, control_id)
);

-- Decisión de autoridad versionada
CREATE TABLE assessment_decision (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    assessment_id uuid NOT NULL,
    decision text NOT NULL,
    authority_policy_id uuid NOT NULL,
    grant_id uuid NOT NULL,
    approver_id uuid NOT NULL,
    reason text NOT NULL,
    decided_at timestamptz NOT NULL,
    snapshot jsonb,
    UNIQUE (tenant_id, assessment_id),
    CHECK (decision IN ('approve','reject'))
);

-- Barrera y efecto buscado
CREATE TABLE control (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    description text NOT NULL,
    objective text NOT NULL,
    kind text NOT NULL,
    owner_id uuid,
    expected_effect text NOT NULL,
    status text NOT NULL,
    supersedes_id uuid,
    CHECK (status IN ('active', 'proposed', 'retired'))
);

-- Aplicación de barrera en contexto
CREATE TABLE control_application (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    control_id uuid NOT NULL,
    consequence_id uuid NOT NULL,
    applied_at timestamptz,
    status text NOT NULL,
    evidence_id uuid,
    UNIQUE (tenant_id, control_id, id),
    CHECK (status <> 'applied' OR applied_at IS NOT NULL),
    CHECK (status IN ('applied', 'planned', 'withdrawn'))
);

-- CAPA con plazo trazable
CREATE TABLE action (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    source_type text NOT NULL,
    source_ref text NOT NULL,
    control_id uuid,
    owner_id uuid NOT NULL,
    description text NOT NULL,
    due_at timestamptz,
    due_source text,
    status text NOT NULL,
    executed_at timestamptz,
    CHECK (due_at IS NULL OR due_source IS NOT NULL),
    CHECK (status NOT IN ('executed','closed') OR executed_at IS NOT NULL),
    CHECK (status IN ('assigned', 'closed', 'executed', 'in_progress'))
);

-- Verificación con criterio y resultado
CREATE TABLE effectiveness_check (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    action_id uuid,
    application_id uuid,
    verifier_id uuid NOT NULL,
    criterion text NOT NULL,
    method text NOT NULL,
    planned_at timestamptz,
    evaluated_at timestamptz,
    status text NOT NULL,
    evidence_id uuid,
    rationale text,
    CHECK (num_nonnulls(action_id, application_id) = 1),
    CHECK (status = 'planned' OR (evidence_id IS NOT NULL AND evaluated_at IS NOT NULL AND rationale IS NOT NULL)),
    CHECK (status IN ('effective', 'inconclusive', 'ineffective', 'planned'))
);

-- Expediente para reporte oficial
CREATE TABLE authority_notice (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    report_id uuid,
    kind text NOT NULL,
    legal_reference text NOT NULL,
    obligation_review text NOT NULL,
    channel text NOT NULL,
    deadline_at timestamptz,
    deadline_source text,
    status text NOT NULL,
    receipt_id uuid,
    submitted_at timestamptz,
    submitted_by uuid,
    outcome_id uuid,
    CHECK (status NOT IN ('filed','resolved') OR num_nonnulls(receipt_id, submitted_at, submitted_by) = 3),
    CHECK (status <> 'resolved' OR outcome_id IS NOT NULL),
    CHECK (deadline_at IS NULL OR deadline_source IS NOT NULL),
    CHECK (status IN ('draft', 'filed', 'prepared', 'resolved'))
);

-- Fuente pública oficial
CREATE TABLE regulatory_source (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (id),
    publisher text NOT NULL,
    jurisdiction text NOT NULL,
    canonical_url text NOT NULL,
    UNIQUE (canonical_url)
);

-- Edición normativa congelada
CREATE TABLE regulatory_revision (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (id),
    source_id uuid NOT NULL,
    revision text NOT NULL,
    published_at timestamptz,
    effective_at timestamptz,
    retrieved_at timestamptz NOT NULL,
    sha256 text,
    access_status text NOT NULL,
    UNIQUE (source_id, revision),
    CHECK (sha256 ~ '^[0-9a-f]{64}$')
);

-- Numeral de edición normativa
CREATE TABLE requirement_version (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (id),
    revision_id uuid NOT NULL,
    clause text NOT NULL,
    summary text NOT NULL,
    applicable_to text NOT NULL,
    supersedes_id uuid,
    UNIQUE (revision_id, clause)
);

-- Revisión motivada por organización
CREATE TABLE applicability (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    requirement_id uuid NOT NULL,
    decision text NOT NULL,
    reason text NOT NULL,
    approved_by uuid,
    reviewed_at timestamptz,
    UNIQUE (tenant_id, requirement_id)
);

-- Valoración interna de evidencia
CREATE TABLE compliance_evidence (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    applicability_id uuid NOT NULL,
    evidence_id uuid,
    document_id uuid,
    reviewer_id uuid,
    result text NOT NULL,
    reviewed_at timestamptz,
    CHECK (num_nonnulls(evidence_id, document_id) = 1)
);

-- Faltante evaluado
CREATE TABLE gap_item (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    applicability_id uuid NOT NULL,
    status text NOT NULL,
    owner_id uuid NOT NULL,
    due_date date,
    CHECK (status IN ('open', 'reviewed', 'unreviewed'))
);

-- Hito del plan SMS
CREATE TABLE implementation_milestone (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    sms_phase integer NOT NULL,
    target_date date,
    owner_id uuid NOT NULL,
    status text NOT NULL,
    approval_evidence_id uuid,
    CHECK (sms_phase BETWEEN 1 AND 4),
    CHECK (status <> 'official' OR approval_evidence_id IS NOT NULL),
    CHECK (sms_phase >= 0),
    CHECK (status IN ('official', 'planned', 'reviewed'))
);

-- Precedencia acíclica de hitos
CREATE TABLE milestone_dependency (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    milestone_id uuid NOT NULL,
    predecessor_id uuid NOT NULL,
    UNIQUE (tenant_id, milestone_id, predecessor_id),
    CHECK (milestone_id <> predecessor_id)
);

-- Observación formal y seguimiento
CREATE TABLE authority_observation (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    reference text NOT NULL,
    received_at timestamptz NOT NULL,
    description text NOT NULL,
    due_at timestamptz,
    due_source text,
    owner_id uuid NOT NULL,
    status text NOT NULL,
    closure_id uuid,
    UNIQUE (tenant_id, reference),
    CHECK (status <> 'resolved' OR closure_id IS NOT NULL),
    CHECK (due_at IS NULL OR due_source IS NOT NULL),
    CHECK (status IN ('filed', 'prepared', 'received', 'resolved'))
);

-- Paquete de respuesta y constancia
CREATE TABLE response_evidence (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    observation_id uuid NOT NULL,
    submission_ref text NOT NULL,
    document_id uuid NOT NULL,
    receipt_id uuid,
    reviewed_at timestamptz
);

-- Expediente documental
CREATE TABLE document (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    category text NOT NULL,
    title text NOT NULL,
    owner_id uuid NOT NULL,
    classification text NOT NULL
);

-- Revisión, archivo y estado oficial
CREATE TABLE document_version (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    document_id uuid NOT NULL,
    revision integer NOT NULL,
    evidence_id uuid NOT NULL,
    status text NOT NULL,
    approved_by uuid,
    approved_at timestamptz,
    filing_id uuid,
    official_id uuid,
    supersedes_id uuid,
    UNIQUE (tenant_id, document_id, revision),
    UNIQUE (tenant_id, document_id, id),
    CHECK (supersedes_id IS DISTINCT FROM id),
    CHECK (status NOT IN ('internal','filed','official','superseded') OR num_nonnulls(approved_by, approved_at) = 2),
    CHECK (status NOT IN ('filed','official') OR filing_id IS NOT NULL),
    CHECK (status <> 'official' OR official_id IS NOT NULL),
    CHECK (revision >= 0),
    CHECK (status IN ('draft', 'filed', 'internal', 'official', 'reviewed', 'superseded'))
);

-- Página y cláusula localizables
CREATE TABLE document_section (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    version_id uuid NOT NULL,
    clause_key text NOT NULL,
    page_from integer NOT NULL,
    page_to integer NOT NULL,
    UNIQUE (tenant_id, version_id, clause_key),
    CHECK (page_from > 0 AND page_to >= page_from),
    CHECK (page_from >= 0),
    CHECK (page_to >= 0)
);

-- Delta entre revisiones
CREATE TABLE amendment (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    previous_id uuid NOT NULL,
    version_id uuid NOT NULL,
    summary text NOT NULL,
    affected_pages jsonb NOT NULL,
    UNIQUE (tenant_id, previous_id, version_id)
);

-- Lista de páginas efectivas
CREATE TABLE effective_page (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    version_id uuid NOT NULL,
    page_no integer NOT NULL,
    revision text NOT NULL,
    revision_date date NOT NULL,
    UNIQUE (tenant_id, version_id, page_no),
    CHECK (page_no >= 0)
);

-- Plantilla y contrato versionados
CREATE TABLE template_version (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    kind text NOT NULL,
    revision integer NOT NULL,
    input_schema jsonb NOT NULL,
    source_hash text NOT NULL,
    UNIQUE (tenant_id, kind, revision),
    CHECK (revision >= 0),
    CHECK (source_hash ~ '^[0-9a-f]{64}$')
);

-- Instantánea y documento reproducible
CREATE TABLE generated_artifact (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    template_id uuid NOT NULL,
    snapshot jsonb NOT NULL,
    snapshot_hash text NOT NULL,
    file_id uuid NOT NULL,
    generated_by uuid NOT NULL,
    CHECK (snapshot_hash ~ '^[0-9a-f]{64}$')
);

-- Regla de resguardo aprobada
CREATE TABLE retention_policy (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    category text NOT NULL,
    period_days integer NOT NULL,
    start_event text NOT NULL,
    policy_id uuid NOT NULL,
    UNIQUE (tenant_id, category, policy_id),
    CHECK (period_days >= 0)
);

-- Conservación de evidencia
CREATE TABLE legal_hold (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    evidence_id uuid NOT NULL,
    reason text NOT NULL,
    placed_at timestamptz NOT NULL,
    released_at timestamptz
);

-- Lista de inspección revisada
CREATE TABLE checklist_version (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    source_ref text NOT NULL,
    revision integer NOT NULL,
    applicability text NOT NULL,
    UNIQUE (tenant_id, source_ref, revision),
    CHECK (revision >= 0)
);

-- Criterio de lista
CREATE TABLE checklist_item (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    checklist_id uuid NOT NULL,
    code text NOT NULL,
    description text NOT NULL,
    evidence_required boolean NOT NULL,
    UNIQUE (tenant_id, checklist_id, code),
    UNIQUE (tenant_id, checklist_id, id)
);

-- Programa y expediente de auditoría
CREATE TABLE audit (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    checklist_id uuid NOT NULL,
    scheduled_at timestamptz NOT NULL,
    scope text NOT NULL,
    auditor_id uuid NOT NULL,
    status text NOT NULL,
    UNIQUE (tenant_id, checklist_id, id),
    CHECK (status IN ('closed', 'planned', 'review', 'running'))
);

-- Resultado por criterio
CREATE TABLE audit_item (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    audit_id uuid NOT NULL,
    checklist_id uuid NOT NULL,
    checklist_item_id uuid NOT NULL,
    result text NOT NULL,
    rationale text NOT NULL,
    evidence_id uuid,
    UNIQUE (tenant_id, audit_id, checklist_item_id)
);

-- Objetivo medible vigente
CREATE TABLE objective (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    description text NOT NULL,
    owner_id uuid NOT NULL,
    valid_from timestamptz NOT NULL,
    valid_to timestamptz
);

-- SPI y objetivo cuantitativo versionado
CREATE TABLE metric_definition (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    objective_id uuid NOT NULL,
    code text NOT NULL,
    revision integer NOT NULL,
    formula_code text NOT NULL,
    unit text NOT NULL,
    denominator_type text,
    scale numeric NOT NULL,
    target numeric,
    UNIQUE (tenant_id, objective_id, code, revision),
    CHECK (revision >= 0)
);

-- Resultado con cobertura y linaje
CREATE TABLE metric_value (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    definition_id uuid NOT NULL,
    period_start date NOT NULL,
    period_end date NOT NULL,
    numerator numeric,
    denominator numeric,
    value numeric,
    coverage_state text NOT NULL,
    provenance jsonb NOT NULL,
    UNIQUE (tenant_id, definition_id, period_start, period_end),
    CHECK (period_end >= period_start),
    CHECK (denominator >= 0),
    CHECK (denominator IS DISTINCT FROM 0 OR value IS NULL),
    CHECK (coverage_state IN ('unknown','no_observations','incomplete','confirmed')),
    CHECK (coverage_state = 'confirmed' OR value IS NULL)
);

-- Exposición en unidad homogénea
CREATE TABLE exposure_record (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    unit_type text NOT NULL,
    period_start date NOT NULL,
    period_end date NOT NULL,
    quantity numeric,
    source text NOT NULL,
    coverage text NOT NULL,
    verified_at timestamptz,
    CHECK (period_end >= period_start),
    CHECK (quantity >= 0)
);

-- Sesión y acta de Junta
CREATE TABLE meeting (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    kind text NOT NULL,
    scheduled_at timestamptz NOT NULL,
    minutes_id uuid
);

-- Asistencia con calidad de participación
CREATE TABLE meeting_attendee (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    meeting_id uuid NOT NULL,
    member_id uuid NOT NULL,
    capacity text NOT NULL,
    attended boolean NOT NULL,
    UNIQUE (tenant_id, meeting_id, member_id)
);

-- Acuerdo y responsable
CREATE TABLE decision (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    meeting_id uuid NOT NULL,
    description text NOT NULL,
    owner_id uuid NOT NULL,
    due_at timestamptz,
    action_id uuid
);

-- Sesión de formación
CREATE TABLE training (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    subject text NOT NULL,
    role_id uuid NOT NULL,
    scheduled_at timestamptz NOT NULL,
    provider text NOT NULL,
    content_id uuid NOT NULL
);

-- Evidencia de competencia
CREATE TABLE qualification (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    training_id uuid NOT NULL,
    member_id uuid NOT NULL,
    completed_at timestamptz NOT NULL,
    evidence_id uuid NOT NULL,
    expires_at timestamptz
);

-- Comunicación y audiencia
CREATE TABLE communication (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    title text NOT NULL,
    document_id uuid NOT NULL,
    role_id uuid,
    published_at timestamptz
);

-- Acuse de comunicación
CREATE TABLE acknowledgement (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    communication_id uuid NOT NULL,
    member_id uuid NOT NULL,
    acknowledged_at timestamptz NOT NULL,
    UNIQUE (tenant_id, communication_id, member_id)
);

-- Riesgo y aprobación de cambio
CREATE TABLE change_request (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    description text NOT NULL,
    impact_scope text NOT NULL,
    planned_date date,
    plan_id uuid,
    approved_by uuid,
    implemented_at timestamptz,
    review_at timestamptz,
    status text NOT NULL,
    CHECK (status IN ('approved', 'draft', 'implemented', 'review', 'reviewed'))
);

-- Peligros asociados al cambio
CREATE TABLE change_hazard (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    change_id uuid NOT NULL,
    hazard_id uuid NOT NULL,
    UNIQUE (tenant_id, change_id, hazard_id)
);

-- Plan y coordinación
CREATE TABLE emergency_plan (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    document_id uuid NOT NULL,
    coordinator_id uuid NOT NULL,
    approved_at timestamptz
);

-- Simulacro documentado
CREATE TABLE exercise (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    plan_id uuid NOT NULL,
    kind text NOT NULL,
    scheduled_at timestamptz NOT NULL,
    performed_at timestamptz,
    outcomes text,
    evidence_id uuid
);

-- Metadatos de dataset público
CREATE TABLE external_source (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (id),
    url text NOT NULL,
    license_note text NOT NULL,
    geography text NOT NULL,
    dataset_version text NOT NULL,
    retrieved_at timestamptz NOT NULL,
    schema_version text NOT NULL,
    UNIQUE (url, dataset_version)
);

-- Caso público con atribución
CREATE TABLE external_case (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (id),
    source_id uuid NOT NULL,
    external_id text NOT NULL,
    revision text NOT NULL,
    narrative text,
    fields jsonb NOT NULL,
    attribution text NOT NULL,
    data_quality text NOT NULL,
    source_hash text NOT NULL,
    UNIQUE (source_id, external_id, revision),
    CHECK (source_hash ~ '^[0-9a-f]{64}$')
);

-- Pertinencia local
CREATE TABLE external_case_review (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    case_id uuid NOT NULL,
    reviewed_by uuid NOT NULL,
    rationale text NOT NULL,
    relevance text NOT NULL,
    hazard_id uuid
);

-- Preparación y ejecución de importación
CREATE TABLE import_batch (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    file_id uuid NOT NULL,
    mapping_version text NOT NULL,
    status text NOT NULL,
    preview_hash text,
    committed_at timestamptz,
    CHECK (status IN ('committed', 'previewed', 'reconciled', 'staged')),
    CHECK (preview_hash ~ '^[0-9a-f]{64}$')
);

-- Reconciliación por fila
CREATE TABLE import_row (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    batch_id uuid NOT NULL,
    row_index integer NOT NULL,
    validation_state text NOT NULL,
    errors jsonb NOT NULL,
    target_ref text,
    UNIQUE (tenant_id, batch_id, row_index),
    CHECK (row_index >= 0)
);

-- Versión y puerta de evaluación
CREATE TABLE model_version (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    use_case text NOT NULL,
    revision text NOT NULL,
    artifact_hash text NOT NULL,
    metrics jsonb NOT NULL,
    corpus_version text NOT NULL,
    status text NOT NULL,
    CHECK (artifact_hash ~ '^[0-9a-f]{64}$'),
    CHECK (status IN ('candidate', 'disabled', 'enabled', 'validated'))
);

-- Decisión humana sobre sugerencia
CREATE TABLE model_review (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    model_id uuid NOT NULL,
    reviewer_id uuid NOT NULL,
    outcome text NOT NULL,
    rationale text NOT NULL
);

-- Ejecución asistida con revisión humana
CREATE TABLE ai_run (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    use_case text NOT NULL,
    model_version text NOT NULL,
    prompt_version text NOT NULL,
    status text NOT NULL,
    review_state text NOT NULL,
    cost_mxn numeric NOT NULL,
    input_refs jsonb NOT NULL,
    output text,
    CHECK (status IN ('failed', 'queued', 'running', 'succeeded')),
    CHECK (review_state IN ('accepted', 'awaiting', 'modified', 'rejected'))
);

-- Cita autorizada y localizable
CREATE TABLE retrieval_citation (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    run_id uuid NOT NULL,
    document_id uuid,
    case_id uuid,
    locator text NOT NULL,
    excerpt_hash text NOT NULL,
    CHECK (num_nonnulls(document_id, case_id) = 1),
    CHECK (excerpt_hash ~ '^[0-9a-f]{64}$')
);

-- Decisión y revisión inmutable
CREATE TABLE ai_review_event (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    run_id uuid NOT NULL,
    reviewer_id uuid NOT NULL,
    disposition text NOT NULL,
    reason text NOT NULL
);

-- Medición agregada de tarea
CREATE TABLE value_measurement (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    task_type text NOT NULL,
    duration_ms integer NOT NULL,
    baseline_flag boolean NOT NULL,
    quality_result text NOT NULL,
    study_id text NOT NULL,
    CHECK (duration_ms >= 0)
);

-- Costo atribuible por período
CREATE TABLE usage_cost (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    cost_type text NOT NULL,
    period_start date NOT NULL,
    units numeric NOT NULL,
    cost_mxn numeric NOT NULL,
    method text NOT NULL,
    CHECK (units >= 0 AND cost_mxn >= 0)
);

-- Presupuesto y límite por capacidad
CREATE TABLE usage_budget (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    cost_type text NOT NULL,
    period_start date NOT NULL,
    limit_mxn numeric NOT NULL,
    UNIQUE (tenant_id, cost_type, period_start),
    CHECK (limit_mxn >= 0)
);

-- Bitácora sin contenido sensible
CREATE TABLE audit_event (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    actor_id uuid,
    action text NOT NULL,
    aggregate_type text NOT NULL,
    aggregate_id uuid NOT NULL,
    correlation_id uuid NOT NULL,
    occurred_at timestamptz NOT NULL,
    before_hash text,
    after_hash text,
    outcome text NOT NULL,
    CHECK (before_hash ~ '^[0-9a-f]{64}$'),
    CHECK (after_hash ~ '^[0-9a-f]{64}$')
);

-- Evento comprometido con la mutación
CREATE TABLE outbox (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    event_type text NOT NULL,
    payload_refs jsonb NOT NULL,
    attempts integer NOT NULL,
    next_attempt timestamptz NOT NULL,
    lease_until timestamptz,
    lease_token uuid,
    status text NOT NULL,
    CHECK (num_nonnulls(lease_until,lease_token) = (CASE WHEN status='running' THEN 2 ELSE 0 END)),
    CHECK (attempts >= 0),
    CHECK (status IN ('failed', 'queued', 'running', 'succeeded'))
);

-- Trabajo duradero e idempotente
CREATE TABLE job (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    outbox_id uuid,
    job_type text NOT NULL,
    dedupe_key text NOT NULL,
    status text NOT NULL,
    lease_until timestamptz,
    lease_token uuid,
    result_ref text,
    error_code text,
    UNIQUE (tenant_id, job_type, dedupe_key),
    CHECK (num_nonnulls(lease_until,lease_token) = (CASE WHEN status='running' THEN 2 ELSE 0 END)),
    CHECK (dedupe_key ~ '^[0-9a-f]{64}$'),
    CHECK (status IN ('failed', 'queued', 'running', 'succeeded'))
);

-- Entrega gestionada por canal
CREATE TABLE notification (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    job_id uuid NOT NULL,
    channel text NOT NULL,
    recipient_id uuid NOT NULL,
    template_id uuid NOT NULL,
    delivery_status text NOT NULL,
    CHECK (delivery_status IN ('failed', 'queued', 'running', 'succeeded'))
);

-- Proyección de pendientes
CREATE TABLE task_inbox (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    resource_type text NOT NULL,
    resource_id uuid NOT NULL,
    assignee_id uuid,
    due_at timestamptz,
    source_version integer NOT NULL,
    UNIQUE (tenant_id, resource_type, resource_id),
    CHECK (source_version >= 0)
);

-- Huella de comando y resultado
CREATE TABLE idempotency_key (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    principal_scope text NOT NULL,
    endpoint text NOT NULL,
    key_digest text NOT NULL,
    payload_hash text NOT NULL,
    result_ref text,
    expires_at timestamptz NOT NULL,
    UNIQUE (tenant_id, principal_scope, endpoint, key_digest),
    CHECK (key_digest ~ '^[0-9a-f]{64}$'),
    CHECK (payload_hash ~ '^[0-9a-f]{64}$')
);

-- Archivo asociado al reporte con propósito y visibilidad
CREATE TABLE report_evidence (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    report_id uuid NOT NULL,
    evidence_id uuid NOT NULL,
    purpose text NOT NULL,
    visibility text NOT NULL,
    is_original boolean NOT NULL,
    UNIQUE (tenant_id, report_id, evidence_id, purpose)
);

-- Evidencia del expediente de investigación
CREATE TABLE investigation_evidence (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    investigation_id uuid NOT NULL,
    evidence_id uuid NOT NULL,
    purpose text NOT NULL,
    UNIQUE (tenant_id, investigation_id, evidence_id, purpose)
);

-- Evidencia de evaluación preservada
CREATE TABLE assessment_evidence (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    assessment_id uuid NOT NULL,
    evidence_id uuid NOT NULL,
    purpose text NOT NULL,
    UNIQUE (tenant_id, assessment_id, evidence_id, purpose)
);

-- Evidencia de ejecución o reapertura
CREATE TABLE action_evidence (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    action_id uuid NOT NULL,
    evidence_id uuid NOT NULL,
    purpose text NOT NULL,
    UNIQUE (tenant_id, action_id, evidence_id, purpose)
);

-- Secreto de alta, ligado a identidad OIDC esperada
CREATE TABLE membership_invitation (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    membership_id uuid NOT NULL,
    expected_user_id uuid NOT NULL,
    digest text NOT NULL,
    status text NOT NULL,
    expires_at timestamptz NOT NULL,
    resolved_at timestamptz,
    resolution_key text,
    UNIQUE (tenant_id, digest),
    CHECK (expires_at > created_at),
    CHECK ((status = 'pending') = (resolved_at IS NULL)),
    CHECK ((status NOT IN ('accepted','declined')) = (resolution_key IS NULL)),
    CHECK (digest ~ '^[0-9a-f]{64}$'),
    CHECK (status IN ('accepted', 'declined', 'pending', 'revoked')),
    CHECK (resolution_key ~ '^[0-9a-f]{64}$')
);

-- Ubicación persistente del QR físico
CREATE TABLE capture_qr (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    site_id uuid,
    team_id uuid,
    label text NOT NULL,
    UNIQUE (tenant_id, id, site_id),
    CHECK (team_id IS NULL OR site_id IS NOT NULL)
);

-- Generación revocable de secreto reutilizable
CREATE TABLE capture_credential (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    qr_id uuid NOT NULL,
    digest text NOT NULL,
    expires_at timestamptz NOT NULL,
    revoked_at timestamptz,
    use_limit integer,
    use_count integer NOT NULL,
    UNIQUE (tenant_id, digest),
    CHECK (expires_at > created_at),
    CHECK (use_limit IS NULL OR (use_limit > 0 AND use_count <= use_limit)),
    CHECK (digest ~ '^[0-9a-f]{64}$'),
    CHECK (use_limit >= 0),
    CHECK (use_count >= 0)
);

-- Autorización efímera individual, un envío
CREATE TABLE capture_session (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    credential_id uuid NOT NULL,
    digest text NOT NULL,
    expires_at timestamptz NOT NULL,
    revoked_at timestamptz,
    consumed_at timestamptz,
    request_key text,
    payload_hash text,
    report_id uuid,
    encrypted_receipt bytea,
    UNIQUE (tenant_id, digest),
    UNIQUE (tenant_id, report_id),
    UNIQUE (tenant_id, id, credential_id),
    CHECK (expires_at > created_at),
    CHECK (num_nonnulls(consumed_at, request_key, payload_hash, report_id, encrypted_receipt) IN (0,5)),
    CHECK (digest ~ '^[0-9a-f]{64}$'),
    CHECK (request_key ~ '^[0-9a-f]{64}$'),
    CHECK (payload_hash ~ '^[0-9a-f]{64}$')
);

-- Reserva temporal vinculada a un único principal
CREATE TABLE upload_reservation (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    session_id uuid,
    member_id uuid,
    evidence_id uuid,
    blob_key text NOT NULL,
    expected_sha256 text NOT NULL,
    expected_size bigint NOT NULL,
    content_type text NOT NULL,
    expires_at timestamptz NOT NULL,
    finalized_at timestamptz,
    UNIQUE (tenant_id, blob_key),
    CHECK (num_nonnulls(session_id, member_id) = 1),
    CHECK (expected_size > 0),
    CHECK (expires_at > created_at),
    CHECK ((finalized_at IS NULL) = (evidence_id IS NULL)),
    CHECK (expected_sha256 ~ '^[0-9a-f]{64}$')
);

-- Resultado idempotente del intercambio QR, secreto cifrado y efímero
CREATE TABLE capture_exchange (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    credential_id uuid NOT NULL,
    request_key text NOT NULL,
    session_id uuid NOT NULL,
    encrypted_response bytea NOT NULL,
    UNIQUE (tenant_id, credential_id, request_key),
    CHECK (request_key ~ '^[0-9a-f]{64}$')
);

-- Pertenencia efímera de borrador; se retira en recepción
CREATE TABLE report_draft_access (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    report_id uuid NOT NULL,
    member_id uuid NOT NULL,
    expires_at timestamptz NOT NULL,
    UNIQUE (tenant_id, report_id),
    CHECK (expires_at > created_at)
);

-- Dedupe duradero por consumidor y evento
CREATE TABLE consumer_receipt (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    PRIMARY KEY (tenant_id, id),
    tenant_id uuid NOT NULL REFERENCES tenant(id),
    event_id uuid NOT NULL,
    consumer_code text NOT NULL,
    completed_at timestamptz NOT NULL,
    UNIQUE (tenant_id, event_id, consumer_code)
);

ALTER TABLE team ADD FOREIGN KEY (tenant_id, site_id) REFERENCES site (tenant_id, id);

CREATE INDEX ON team (tenant_id, site_id);

ALTER TABLE membership ADD FOREIGN KEY (user_id) REFERENCES user_ref (id);

CREATE INDEX ON membership (user_id);

ALTER TABLE role_permission ADD FOREIGN KEY (tenant_id, role_id) REFERENCES role (tenant_id, id);

CREATE INDEX ON role_permission (tenant_id, role_id);

ALTER TABLE role_permission ADD FOREIGN KEY (tenant_id, permission_id) REFERENCES permission (tenant_id, id);

CREATE INDEX ON role_permission (tenant_id, permission_id);

ALTER TABLE authority_grant ADD FOREIGN KEY (tenant_id, member_id) REFERENCES membership (tenant_id, id);

CREATE INDEX ON authority_grant (tenant_id, member_id);

ALTER TABLE authority_grant ADD FOREIGN KEY (tenant_id, role_id) REFERENCES role (tenant_id, id);

CREATE INDEX ON authority_grant (tenant_id, role_id);

ALTER TABLE authority_grant ADD FOREIGN KEY (tenant_id, site_id) REFERENCES site (tenant_id, id);

CREATE INDEX ON authority_grant (tenant_id, site_id);

ALTER TABLE delegation ADD FOREIGN KEY (tenant_id, grant_id) REFERENCES authority_grant (tenant_id, id);

CREATE INDEX ON delegation (tenant_id, grant_id);

ALTER TABLE delegation ADD FOREIGN KEY (tenant_id, delegate_id) REFERENCES membership (tenant_id, id);

CREATE INDEX ON delegation (tenant_id, delegate_id);

ALTER TABLE delegation ADD FOREIGN KEY (tenant_id, approved_by) REFERENCES membership (tenant_id, id);

CREATE INDEX ON delegation (tenant_id, approved_by);

ALTER TABLE policy_version ADD FOREIGN KEY (tenant_id, document_id) REFERENCES document_version (tenant_id, id);

CREATE INDEX ON policy_version (tenant_id, document_id);

ALTER TABLE policy_version ADD FOREIGN KEY (tenant_id, approved_by) REFERENCES membership (tenant_id, id);

CREATE INDEX ON policy_version (tenant_id, approved_by);

ALTER TABLE policy_version ADD FOREIGN KEY (tenant_id, supersedes_id) REFERENCES policy_version (tenant_id, id);

CREATE INDEX ON policy_version (tenant_id, supersedes_id);

ALTER TABLE taxonomy_version ADD FOREIGN KEY (tenant_id, reviewed_by) REFERENCES membership (tenant_id, id);

CREATE INDEX ON taxonomy_version (tenant_id, reviewed_by);

ALTER TABLE taxonomy_term ADD FOREIGN KEY (tenant_id, taxonomy_id) REFERENCES taxonomy_version (tenant_id, id);

CREATE INDEX ON taxonomy_term (tenant_id, taxonomy_id);

ALTER TABLE taxonomy_term ADD FOREIGN KEY (tenant_id, parent_id) REFERENCES taxonomy_term (tenant_id, id);

CREATE INDEX ON taxonomy_term (tenant_id, parent_id);

ALTER TABLE report ADD FOREIGN KEY (tenant_id, site_id) REFERENCES site (tenant_id, id);

CREATE INDEX ON report (tenant_id, site_id);

ALTER TABLE report ADD FOREIGN KEY (tenant_id, team_id) REFERENCES team (tenant_id, id);

CREATE INDEX ON report (tenant_id, team_id);

ALTER TABLE report ADD FOREIGN KEY (tenant_id, policy_id) REFERENCES policy_version (tenant_id, id);

CREATE INDEX ON report (tenant_id, policy_id);

ALTER TABLE reporter_identity ADD FOREIGN KEY (tenant_id, report_id) REFERENCES report (tenant_id, id);

CREATE INDEX ON reporter_identity (tenant_id, report_id);

ALTER TABLE reporter_identity ADD FOREIGN KEY (tenant_id, disclosure_policy_id) REFERENCES policy_version (tenant_id, id);

CREATE INDEX ON reporter_identity (tenant_id, disclosure_policy_id);

ALTER TABLE report_event ADD FOREIGN KEY (tenant_id, report_id) REFERENCES report (tenant_id, id);

CREATE INDEX ON report_event (tenant_id, report_id);

ALTER TABLE report_event ADD FOREIGN KEY (tenant_id, author_id) REFERENCES membership (tenant_id, id);

CREATE INDEX ON report_event (tenant_id, author_id);

ALTER TABLE report_access_token ADD FOREIGN KEY (tenant_id, report_id) REFERENCES report (tenant_id, id);

CREATE INDEX ON report_access_token (tenant_id, report_id);

ALTER TABLE followup_message ADD FOREIGN KEY (tenant_id, report_id) REFERENCES report (tenant_id, id);

CREATE INDEX ON followup_message (tenant_id, report_id);

ALTER TABLE followup_message ADD FOREIGN KEY (tenant_id, approved_by) REFERENCES membership (tenant_id, id);

CREATE INDEX ON followup_message (tenant_id, approved_by);

ALTER TABLE hazard_identification ADD FOREIGN KEY (tenant_id, reviewed_by) REFERENCES membership (tenant_id, id);

CREATE INDEX ON hazard_identification (tenant_id, reviewed_by);

ALTER TABLE hazard ADD FOREIGN KEY (tenant_id, taxonomy_term_id) REFERENCES taxonomy_term (tenant_id, id);

CREATE INDEX ON hazard (tenant_id, taxonomy_term_id);

ALTER TABLE hazard ADD FOREIGN KEY (tenant_id, site_id) REFERENCES site (tenant_id, id);

CREATE INDEX ON hazard (tenant_id, site_id);

ALTER TABLE hazard ADD FOREIGN KEY (tenant_id, asset_id) REFERENCES asset_reference (tenant_id, id);

CREATE INDEX ON hazard (tenant_id, asset_id);

ALTER TABLE hazard ADD FOREIGN KEY (tenant_id, owner_id) REFERENCES membership (tenant_id, id);

CREATE INDEX ON hazard (tenant_id, owner_id);

ALTER TABLE report_hazard ADD FOREIGN KEY (tenant_id, report_id) REFERENCES report (tenant_id, id);

CREATE INDEX ON report_hazard (tenant_id, report_id);

ALTER TABLE report_hazard ADD FOREIGN KEY (tenant_id, hazard_id) REFERENCES hazard (tenant_id, id);

CREATE INDEX ON report_hazard (tenant_id, hazard_id);

ALTER TABLE report_hazard ADD FOREIGN KEY (tenant_id, linked_by) REFERENCES membership (tenant_id, id);

CREATE INDEX ON report_hazard (tenant_id, linked_by);

ALTER TABLE identification_hazard ADD FOREIGN KEY (tenant_id, identification_id) REFERENCES hazard_identification (tenant_id, id);

CREATE INDEX ON identification_hazard (tenant_id, identification_id);

ALTER TABLE identification_hazard ADD FOREIGN KEY (tenant_id, hazard_id) REFERENCES hazard (tenant_id, id);

CREATE INDEX ON identification_hazard (tenant_id, hazard_id);

ALTER TABLE identification_hazard ADD FOREIGN KEY (tenant_id, linked_by) REFERENCES membership (tenant_id, id);

CREATE INDEX ON identification_hazard (tenant_id, linked_by);

ALTER TABLE consequence ADD FOREIGN KEY (tenant_id, hazard_id) REFERENCES hazard (tenant_id, id);

CREATE INDEX ON consequence (tenant_id, hazard_id);

ALTER TABLE investigation ADD FOREIGN KEY (tenant_id, assigned_to) REFERENCES membership (tenant_id, id);

CREATE INDEX ON investigation (tenant_id, assigned_to);

ALTER TABLE investigation_revision ADD FOREIGN KEY (tenant_id, investigation_id) REFERENCES investigation (tenant_id, id);

CREATE INDEX ON investigation_revision (tenant_id, investigation_id);

ALTER TABLE investigation_revision ADD FOREIGN KEY (tenant_id, approved_by) REFERENCES membership (tenant_id, id);

CREATE INDEX ON investigation_revision (tenant_id, approved_by);

ALTER TABLE investigation_report ADD FOREIGN KEY (tenant_id, investigation_id) REFERENCES investigation (tenant_id, id);

CREATE INDEX ON investigation_report (tenant_id, investigation_id);

ALTER TABLE investigation_report ADD FOREIGN KEY (tenant_id, report_id) REFERENCES report (tenant_id, id);

CREATE INDEX ON investigation_report (tenant_id, report_id);

ALTER TABLE investigation_hazard ADD FOREIGN KEY (tenant_id, investigation_id) REFERENCES investigation (tenant_id, id);

CREATE INDEX ON investigation_hazard (tenant_id, investigation_id);

ALTER TABLE investigation_hazard ADD FOREIGN KEY (tenant_id, hazard_id) REFERENCES hazard (tenant_id, id);

CREATE INDEX ON investigation_hazard (tenant_id, hazard_id);

ALTER TABLE timeline_event ADD FOREIGN KEY (tenant_id, investigation_id) REFERENCES investigation (tenant_id, id);

CREATE INDEX ON timeline_event (tenant_id, investigation_id);

ALTER TABLE finding ADD FOREIGN KEY (tenant_id, investigation_id) REFERENCES investigation (tenant_id, id);

CREATE INDEX ON finding (tenant_id, investigation_id);

ALTER TABLE finding ADD FOREIGN KEY (tenant_id, audit_item_id) REFERENCES audit_item (tenant_id, id);

CREATE INDEX ON finding (tenant_id, audit_item_id);

ALTER TABLE finding ADD FOREIGN KEY (tenant_id, evidence_id) REFERENCES evidence (tenant_id, id);

CREATE INDEX ON finding (tenant_id, evidence_id);

ALTER TABLE finding ADD FOREIGN KEY (tenant_id, reviewed_by) REFERENCES membership (tenant_id, id);

CREATE INDEX ON finding (tenant_id, reviewed_by);

ALTER TABLE risk_matrix_version ADD FOREIGN KEY (tenant_id, method_id) REFERENCES risk_method (tenant_id, id);

CREATE INDEX ON risk_matrix_version (tenant_id, method_id);

ALTER TABLE risk_matrix_version ADD FOREIGN KEY (tenant_id, authority_policy_id) REFERENCES policy_version (tenant_id, id);

CREATE INDEX ON risk_matrix_version (tenant_id, authority_policy_id);

ALTER TABLE risk_matrix_version ADD FOREIGN KEY (tenant_id, approved_by) REFERENCES membership (tenant_id, id);

CREATE INDEX ON risk_matrix_version (tenant_id, approved_by);

ALTER TABLE risk_matrix_version ADD FOREIGN KEY (tenant_id, approval_id) REFERENCES evidence (tenant_id, id);

CREATE INDEX ON risk_matrix_version (tenant_id, approval_id);

ALTER TABLE risk_probability ADD FOREIGN KEY (tenant_id, matrix_id) REFERENCES risk_matrix_version (tenant_id, id);

CREATE INDEX ON risk_probability (tenant_id, matrix_id);

ALTER TABLE risk_severity ADD FOREIGN KEY (tenant_id, matrix_id) REFERENCES risk_matrix_version (tenant_id, id);

CREATE INDEX ON risk_severity (tenant_id, matrix_id);

ALTER TABLE risk_cell ADD FOREIGN KEY (tenant_id, matrix_id) REFERENCES risk_matrix_version (tenant_id, id);

CREATE INDEX ON risk_cell (tenant_id, matrix_id);

ALTER TABLE risk_assessment ADD FOREIGN KEY (tenant_id, consequence_id) REFERENCES consequence (tenant_id, id);

CREATE INDEX ON risk_assessment (tenant_id, consequence_id);

ALTER TABLE risk_assessment ADD FOREIGN KEY (tenant_id, matrix_id) REFERENCES risk_matrix_version (tenant_id, id);

CREATE INDEX ON risk_assessment (tenant_id, matrix_id);

ALTER TABLE risk_assessment ADD FOREIGN KEY (tenant_id, previous_id) REFERENCES risk_assessment (tenant_id, id);

CREATE INDEX ON risk_assessment (tenant_id, previous_id);

ALTER TABLE risk_assessment ADD FOREIGN KEY (tenant_id, risk_cell_id) REFERENCES risk_cell (tenant_id, id);

CREATE INDEX ON risk_assessment (tenant_id, risk_cell_id);

ALTER TABLE risk_assessment ADD FOREIGN KEY (tenant_id, assessor_id) REFERENCES membership (tenant_id, id);

CREATE INDEX ON risk_assessment (tenant_id, assessor_id);

ALTER TABLE assessment_control ADD FOREIGN KEY (tenant_id, assessment_id) REFERENCES risk_assessment (tenant_id, id);

CREATE INDEX ON assessment_control (tenant_id, assessment_id);

ALTER TABLE assessment_control ADD FOREIGN KEY (tenant_id, control_id) REFERENCES control (tenant_id, id);

CREATE INDEX ON assessment_control (tenant_id, control_id);

ALTER TABLE assessment_control ADD FOREIGN KEY (tenant_id, application_id) REFERENCES control_application (tenant_id, id);

CREATE INDEX ON assessment_control (tenant_id, application_id);

ALTER TABLE assessment_decision ADD FOREIGN KEY (tenant_id, assessment_id) REFERENCES risk_assessment (tenant_id, id);

CREATE INDEX ON assessment_decision (tenant_id, assessment_id);

ALTER TABLE assessment_decision ADD FOREIGN KEY (tenant_id, authority_policy_id) REFERENCES policy_version (tenant_id, id);

CREATE INDEX ON assessment_decision (tenant_id, authority_policy_id);

ALTER TABLE assessment_decision ADD FOREIGN KEY (tenant_id, grant_id) REFERENCES authority_grant (tenant_id, id);

CREATE INDEX ON assessment_decision (tenant_id, grant_id);

ALTER TABLE assessment_decision ADD FOREIGN KEY (tenant_id, approver_id) REFERENCES membership (tenant_id, id);

CREATE INDEX ON assessment_decision (tenant_id, approver_id);

ALTER TABLE control ADD FOREIGN KEY (tenant_id, owner_id) REFERENCES membership (tenant_id, id);

CREATE INDEX ON control (tenant_id, owner_id);

ALTER TABLE control ADD FOREIGN KEY (tenant_id, supersedes_id) REFERENCES control (tenant_id, id);

CREATE INDEX ON control (tenant_id, supersedes_id);

ALTER TABLE control_application ADD FOREIGN KEY (tenant_id, control_id) REFERENCES control (tenant_id, id);

CREATE INDEX ON control_application (tenant_id, control_id);

ALTER TABLE control_application ADD FOREIGN KEY (tenant_id, consequence_id) REFERENCES consequence (tenant_id, id);

CREATE INDEX ON control_application (tenant_id, consequence_id);

ALTER TABLE control_application ADD FOREIGN KEY (tenant_id, evidence_id) REFERENCES evidence (tenant_id, id);

CREATE INDEX ON control_application (tenant_id, evidence_id);

ALTER TABLE action ADD FOREIGN KEY (tenant_id, control_id) REFERENCES control (tenant_id, id);

CREATE INDEX ON action (tenant_id, control_id);

ALTER TABLE action ADD FOREIGN KEY (tenant_id, owner_id) REFERENCES membership (tenant_id, id);

CREATE INDEX ON action (tenant_id, owner_id);

ALTER TABLE effectiveness_check ADD FOREIGN KEY (tenant_id, action_id) REFERENCES action (tenant_id, id);

CREATE INDEX ON effectiveness_check (tenant_id, action_id);

ALTER TABLE effectiveness_check ADD FOREIGN KEY (tenant_id, application_id) REFERENCES control_application (tenant_id, id);

CREATE INDEX ON effectiveness_check (tenant_id, application_id);

ALTER TABLE effectiveness_check ADD FOREIGN KEY (tenant_id, verifier_id) REFERENCES membership (tenant_id, id);

CREATE INDEX ON effectiveness_check (tenant_id, verifier_id);

ALTER TABLE effectiveness_check ADD FOREIGN KEY (tenant_id, evidence_id) REFERENCES evidence (tenant_id, id);

CREATE INDEX ON effectiveness_check (tenant_id, evidence_id);

ALTER TABLE authority_notice ADD FOREIGN KEY (tenant_id, report_id) REFERENCES report (tenant_id, id);

CREATE INDEX ON authority_notice (tenant_id, report_id);

ALTER TABLE authority_notice ADD FOREIGN KEY (tenant_id, receipt_id) REFERENCES evidence (tenant_id, id);

CREATE INDEX ON authority_notice (tenant_id, receipt_id);

ALTER TABLE authority_notice ADD FOREIGN KEY (tenant_id, submitted_by) REFERENCES membership (tenant_id, id);

CREATE INDEX ON authority_notice (tenant_id, submitted_by);

ALTER TABLE authority_notice ADD FOREIGN KEY (tenant_id, outcome_id) REFERENCES evidence (tenant_id, id);

CREATE INDEX ON authority_notice (tenant_id, outcome_id);

ALTER TABLE regulatory_revision ADD FOREIGN KEY (source_id) REFERENCES regulatory_source (id);

CREATE INDEX ON regulatory_revision (source_id);

ALTER TABLE requirement_version ADD FOREIGN KEY (revision_id) REFERENCES regulatory_revision (id);

CREATE INDEX ON requirement_version (revision_id);

ALTER TABLE requirement_version ADD FOREIGN KEY (supersedes_id) REFERENCES requirement_version (id);

CREATE INDEX ON requirement_version (supersedes_id);

ALTER TABLE applicability ADD FOREIGN KEY (requirement_id) REFERENCES requirement_version (id);

CREATE INDEX ON applicability (requirement_id);

ALTER TABLE applicability ADD FOREIGN KEY (tenant_id, approved_by) REFERENCES membership (tenant_id, id);

CREATE INDEX ON applicability (tenant_id, approved_by);

ALTER TABLE compliance_evidence ADD FOREIGN KEY (tenant_id, applicability_id) REFERENCES applicability (tenant_id, id);

CREATE INDEX ON compliance_evidence (tenant_id, applicability_id);

ALTER TABLE compliance_evidence ADD FOREIGN KEY (tenant_id, evidence_id) REFERENCES evidence (tenant_id, id);

CREATE INDEX ON compliance_evidence (tenant_id, evidence_id);

ALTER TABLE compliance_evidence ADD FOREIGN KEY (tenant_id, document_id) REFERENCES document_version (tenant_id, id);

CREATE INDEX ON compliance_evidence (tenant_id, document_id);

ALTER TABLE compliance_evidence ADD FOREIGN KEY (tenant_id, reviewer_id) REFERENCES membership (tenant_id, id);

CREATE INDEX ON compliance_evidence (tenant_id, reviewer_id);

ALTER TABLE gap_item ADD FOREIGN KEY (tenant_id, applicability_id) REFERENCES applicability (tenant_id, id);

CREATE INDEX ON gap_item (tenant_id, applicability_id);

ALTER TABLE gap_item ADD FOREIGN KEY (tenant_id, owner_id) REFERENCES membership (tenant_id, id);

CREATE INDEX ON gap_item (tenant_id, owner_id);

ALTER TABLE implementation_milestone ADD FOREIGN KEY (tenant_id, owner_id) REFERENCES membership (tenant_id, id);

CREATE INDEX ON implementation_milestone (tenant_id, owner_id);

ALTER TABLE implementation_milestone ADD FOREIGN KEY (tenant_id, approval_evidence_id) REFERENCES evidence (tenant_id, id);

CREATE INDEX ON implementation_milestone (tenant_id, approval_evidence_id);

ALTER TABLE milestone_dependency ADD FOREIGN KEY (tenant_id, milestone_id) REFERENCES implementation_milestone (tenant_id, id);

CREATE INDEX ON milestone_dependency (tenant_id, milestone_id);

ALTER TABLE milestone_dependency ADD FOREIGN KEY (tenant_id, predecessor_id) REFERENCES implementation_milestone (tenant_id, id);

CREATE INDEX ON milestone_dependency (tenant_id, predecessor_id);

ALTER TABLE authority_observation ADD FOREIGN KEY (tenant_id, owner_id) REFERENCES membership (tenant_id, id);

CREATE INDEX ON authority_observation (tenant_id, owner_id);

ALTER TABLE authority_observation ADD FOREIGN KEY (tenant_id, closure_id) REFERENCES evidence (tenant_id, id);

CREATE INDEX ON authority_observation (tenant_id, closure_id);

ALTER TABLE response_evidence ADD FOREIGN KEY (tenant_id, observation_id) REFERENCES authority_observation (tenant_id, id);

CREATE INDEX ON response_evidence (tenant_id, observation_id);

ALTER TABLE response_evidence ADD FOREIGN KEY (tenant_id, document_id) REFERENCES document_version (tenant_id, id);

CREATE INDEX ON response_evidence (tenant_id, document_id);

ALTER TABLE response_evidence ADD FOREIGN KEY (tenant_id, receipt_id) REFERENCES evidence (tenant_id, id);

CREATE INDEX ON response_evidence (tenant_id, receipt_id);

ALTER TABLE document ADD FOREIGN KEY (tenant_id, owner_id) REFERENCES membership (tenant_id, id);

CREATE INDEX ON document (tenant_id, owner_id);

ALTER TABLE document_version ADD FOREIGN KEY (tenant_id, document_id) REFERENCES document (tenant_id, id);

CREATE INDEX ON document_version (tenant_id, document_id);

ALTER TABLE document_version ADD FOREIGN KEY (tenant_id, evidence_id) REFERENCES evidence (tenant_id, id);

CREATE INDEX ON document_version (tenant_id, evidence_id);

ALTER TABLE document_version ADD FOREIGN KEY (tenant_id, approved_by) REFERENCES membership (tenant_id, id);

CREATE INDEX ON document_version (tenant_id, approved_by);

ALTER TABLE document_version ADD FOREIGN KEY (tenant_id, filing_id) REFERENCES evidence (tenant_id, id);

CREATE INDEX ON document_version (tenant_id, filing_id);

ALTER TABLE document_version ADD FOREIGN KEY (tenant_id, official_id) REFERENCES evidence (tenant_id, id);

CREATE INDEX ON document_version (tenant_id, official_id);

ALTER TABLE document_version ADD FOREIGN KEY (tenant_id, supersedes_id) REFERENCES document_version (tenant_id, id);

CREATE INDEX ON document_version (tenant_id, supersedes_id);

ALTER TABLE document_section ADD FOREIGN KEY (tenant_id, version_id) REFERENCES document_version (tenant_id, id);

CREATE INDEX ON document_section (tenant_id, version_id);

ALTER TABLE amendment ADD FOREIGN KEY (tenant_id, previous_id) REFERENCES document_version (tenant_id, id);

CREATE INDEX ON amendment (tenant_id, previous_id);

ALTER TABLE amendment ADD FOREIGN KEY (tenant_id, version_id) REFERENCES document_version (tenant_id, id);

CREATE INDEX ON amendment (tenant_id, version_id);

ALTER TABLE effective_page ADD FOREIGN KEY (tenant_id, version_id) REFERENCES document_version (tenant_id, id);

CREATE INDEX ON effective_page (tenant_id, version_id);

ALTER TABLE generated_artifact ADD FOREIGN KEY (tenant_id, template_id) REFERENCES template_version (tenant_id, id);

CREATE INDEX ON generated_artifact (tenant_id, template_id);

ALTER TABLE generated_artifact ADD FOREIGN KEY (tenant_id, file_id) REFERENCES evidence (tenant_id, id);

CREATE INDEX ON generated_artifact (tenant_id, file_id);

ALTER TABLE generated_artifact ADD FOREIGN KEY (tenant_id, generated_by) REFERENCES membership (tenant_id, id);

CREATE INDEX ON generated_artifact (tenant_id, generated_by);

ALTER TABLE retention_policy ADD FOREIGN KEY (tenant_id, policy_id) REFERENCES policy_version (tenant_id, id);

CREATE INDEX ON retention_policy (tenant_id, policy_id);

ALTER TABLE legal_hold ADD FOREIGN KEY (tenant_id, evidence_id) REFERENCES evidence (tenant_id, id);

CREATE INDEX ON legal_hold (tenant_id, evidence_id);

ALTER TABLE checklist_item ADD FOREIGN KEY (tenant_id, checklist_id) REFERENCES checklist_version (tenant_id, id);

CREATE INDEX ON checklist_item (tenant_id, checklist_id);

ALTER TABLE audit ADD FOREIGN KEY (tenant_id, checklist_id) REFERENCES checklist_version (tenant_id, id);

CREATE INDEX ON audit (tenant_id, checklist_id);

ALTER TABLE audit ADD FOREIGN KEY (tenant_id, auditor_id) REFERENCES membership (tenant_id, id);

CREATE INDEX ON audit (tenant_id, auditor_id);

ALTER TABLE audit_item ADD FOREIGN KEY (tenant_id, audit_id) REFERENCES audit (tenant_id, id);

CREATE INDEX ON audit_item (tenant_id, audit_id);

ALTER TABLE audit_item ADD FOREIGN KEY (tenant_id, checklist_id) REFERENCES checklist_version (tenant_id, id);

CREATE INDEX ON audit_item (tenant_id, checklist_id);

ALTER TABLE audit_item ADD FOREIGN KEY (tenant_id, checklist_item_id) REFERENCES checklist_item (tenant_id, id);

CREATE INDEX ON audit_item (tenant_id, checklist_item_id);

ALTER TABLE audit_item ADD FOREIGN KEY (tenant_id, evidence_id) REFERENCES evidence (tenant_id, id);

CREATE INDEX ON audit_item (tenant_id, evidence_id);

ALTER TABLE objective ADD FOREIGN KEY (tenant_id, owner_id) REFERENCES membership (tenant_id, id);

CREATE INDEX ON objective (tenant_id, owner_id);

ALTER TABLE metric_definition ADD FOREIGN KEY (tenant_id, objective_id) REFERENCES objective (tenant_id, id);

CREATE INDEX ON metric_definition (tenant_id, objective_id);

ALTER TABLE metric_value ADD FOREIGN KEY (tenant_id, definition_id) REFERENCES metric_definition (tenant_id, id);

CREATE INDEX ON metric_value (tenant_id, definition_id);

ALTER TABLE meeting ADD FOREIGN KEY (tenant_id, minutes_id) REFERENCES document_version (tenant_id, id);

CREATE INDEX ON meeting (tenant_id, minutes_id);

ALTER TABLE meeting_attendee ADD FOREIGN KEY (tenant_id, meeting_id) REFERENCES meeting (tenant_id, id);

CREATE INDEX ON meeting_attendee (tenant_id, meeting_id);

ALTER TABLE meeting_attendee ADD FOREIGN KEY (tenant_id, member_id) REFERENCES membership (tenant_id, id);

CREATE INDEX ON meeting_attendee (tenant_id, member_id);

ALTER TABLE decision ADD FOREIGN KEY (tenant_id, meeting_id) REFERENCES meeting (tenant_id, id);

CREATE INDEX ON decision (tenant_id, meeting_id);

ALTER TABLE decision ADD FOREIGN KEY (tenant_id, owner_id) REFERENCES membership (tenant_id, id);

CREATE INDEX ON decision (tenant_id, owner_id);

ALTER TABLE decision ADD FOREIGN KEY (tenant_id, action_id) REFERENCES action (tenant_id, id);

CREATE INDEX ON decision (tenant_id, action_id);

ALTER TABLE training ADD FOREIGN KEY (tenant_id, role_id) REFERENCES role (tenant_id, id);

CREATE INDEX ON training (tenant_id, role_id);

ALTER TABLE training ADD FOREIGN KEY (tenant_id, content_id) REFERENCES document_version (tenant_id, id);

CREATE INDEX ON training (tenant_id, content_id);

ALTER TABLE qualification ADD FOREIGN KEY (tenant_id, training_id) REFERENCES training (tenant_id, id);

CREATE INDEX ON qualification (tenant_id, training_id);

ALTER TABLE qualification ADD FOREIGN KEY (tenant_id, member_id) REFERENCES membership (tenant_id, id);

CREATE INDEX ON qualification (tenant_id, member_id);

ALTER TABLE qualification ADD FOREIGN KEY (tenant_id, evidence_id) REFERENCES evidence (tenant_id, id);

CREATE INDEX ON qualification (tenant_id, evidence_id);

ALTER TABLE communication ADD FOREIGN KEY (tenant_id, document_id) REFERENCES document_version (tenant_id, id);

CREATE INDEX ON communication (tenant_id, document_id);

ALTER TABLE communication ADD FOREIGN KEY (tenant_id, role_id) REFERENCES role (tenant_id, id);

CREATE INDEX ON communication (tenant_id, role_id);

ALTER TABLE acknowledgement ADD FOREIGN KEY (tenant_id, communication_id) REFERENCES communication (tenant_id, id);

CREATE INDEX ON acknowledgement (tenant_id, communication_id);

ALTER TABLE acknowledgement ADD FOREIGN KEY (tenant_id, member_id) REFERENCES membership (tenant_id, id);

CREATE INDEX ON acknowledgement (tenant_id, member_id);

ALTER TABLE change_request ADD FOREIGN KEY (tenant_id, plan_id) REFERENCES document_version (tenant_id, id);

CREATE INDEX ON change_request (tenant_id, plan_id);

ALTER TABLE change_request ADD FOREIGN KEY (tenant_id, approved_by) REFERENCES membership (tenant_id, id);

CREATE INDEX ON change_request (tenant_id, approved_by);

ALTER TABLE change_hazard ADD FOREIGN KEY (tenant_id, change_id) REFERENCES change_request (tenant_id, id);

CREATE INDEX ON change_hazard (tenant_id, change_id);

ALTER TABLE change_hazard ADD FOREIGN KEY (tenant_id, hazard_id) REFERENCES hazard (tenant_id, id);

CREATE INDEX ON change_hazard (tenant_id, hazard_id);

ALTER TABLE emergency_plan ADD FOREIGN KEY (tenant_id, document_id) REFERENCES document_version (tenant_id, id);

CREATE INDEX ON emergency_plan (tenant_id, document_id);

ALTER TABLE emergency_plan ADD FOREIGN KEY (tenant_id, coordinator_id) REFERENCES membership (tenant_id, id);

CREATE INDEX ON emergency_plan (tenant_id, coordinator_id);

ALTER TABLE exercise ADD FOREIGN KEY (tenant_id, plan_id) REFERENCES emergency_plan (tenant_id, id);

CREATE INDEX ON exercise (tenant_id, plan_id);

ALTER TABLE exercise ADD FOREIGN KEY (tenant_id, evidence_id) REFERENCES evidence (tenant_id, id);

CREATE INDEX ON exercise (tenant_id, evidence_id);

ALTER TABLE external_case ADD FOREIGN KEY (source_id) REFERENCES external_source (id);

CREATE INDEX ON external_case (source_id);

ALTER TABLE external_case_review ADD FOREIGN KEY (case_id) REFERENCES external_case (id);

CREATE INDEX ON external_case_review (case_id);

ALTER TABLE external_case_review ADD FOREIGN KEY (tenant_id, reviewed_by) REFERENCES membership (tenant_id, id);

CREATE INDEX ON external_case_review (tenant_id, reviewed_by);

ALTER TABLE external_case_review ADD FOREIGN KEY (tenant_id, hazard_id) REFERENCES hazard (tenant_id, id);

CREATE INDEX ON external_case_review (tenant_id, hazard_id);

ALTER TABLE import_batch ADD FOREIGN KEY (tenant_id, file_id) REFERENCES evidence (tenant_id, id);

CREATE INDEX ON import_batch (tenant_id, file_id);

ALTER TABLE import_row ADD FOREIGN KEY (tenant_id, batch_id) REFERENCES import_batch (tenant_id, id);

CREATE INDEX ON import_row (tenant_id, batch_id);

ALTER TABLE model_review ADD FOREIGN KEY (tenant_id, model_id) REFERENCES model_version (tenant_id, id);

CREATE INDEX ON model_review (tenant_id, model_id);

ALTER TABLE model_review ADD FOREIGN KEY (tenant_id, reviewer_id) REFERENCES membership (tenant_id, id);

CREATE INDEX ON model_review (tenant_id, reviewer_id);

ALTER TABLE retrieval_citation ADD FOREIGN KEY (tenant_id, run_id) REFERENCES ai_run (tenant_id, id);

CREATE INDEX ON retrieval_citation (tenant_id, run_id);

ALTER TABLE retrieval_citation ADD FOREIGN KEY (tenant_id, document_id) REFERENCES document_version (tenant_id, id);

CREATE INDEX ON retrieval_citation (tenant_id, document_id);

ALTER TABLE retrieval_citation ADD FOREIGN KEY (case_id) REFERENCES external_case (id);

CREATE INDEX ON retrieval_citation (case_id);

ALTER TABLE ai_review_event ADD FOREIGN KEY (tenant_id, run_id) REFERENCES ai_run (tenant_id, id);

CREATE INDEX ON ai_review_event (tenant_id, run_id);

ALTER TABLE ai_review_event ADD FOREIGN KEY (tenant_id, reviewer_id) REFERENCES membership (tenant_id, id);

CREATE INDEX ON ai_review_event (tenant_id, reviewer_id);

ALTER TABLE audit_event ADD FOREIGN KEY (tenant_id, actor_id) REFERENCES membership (tenant_id, id);

CREATE INDEX ON audit_event (tenant_id, actor_id);

ALTER TABLE job ADD FOREIGN KEY (tenant_id, outbox_id) REFERENCES outbox (tenant_id, id);

CREATE INDEX ON job (tenant_id, outbox_id);

ALTER TABLE notification ADD FOREIGN KEY (tenant_id, job_id) REFERENCES job (tenant_id, id);

CREATE INDEX ON notification (tenant_id, job_id);

ALTER TABLE notification ADD FOREIGN KEY (tenant_id, recipient_id) REFERENCES membership (tenant_id, id);

CREATE INDEX ON notification (tenant_id, recipient_id);

ALTER TABLE notification ADD FOREIGN KEY (tenant_id, template_id) REFERENCES template_version (tenant_id, id);

CREATE INDEX ON notification (tenant_id, template_id);

ALTER TABLE task_inbox ADD FOREIGN KEY (tenant_id, assignee_id) REFERENCES membership (tenant_id, id);

CREATE INDEX ON task_inbox (tenant_id, assignee_id);

ALTER TABLE report_evidence ADD FOREIGN KEY (tenant_id, report_id) REFERENCES report (tenant_id, id);

CREATE INDEX ON report_evidence (tenant_id, report_id);

ALTER TABLE report_evidence ADD FOREIGN KEY (tenant_id, evidence_id) REFERENCES evidence (tenant_id, id);

CREATE INDEX ON report_evidence (tenant_id, evidence_id);

ALTER TABLE investigation_evidence ADD FOREIGN KEY (tenant_id, investigation_id) REFERENCES investigation (tenant_id, id);

CREATE INDEX ON investigation_evidence (tenant_id, investigation_id);

ALTER TABLE investigation_evidence ADD FOREIGN KEY (tenant_id, evidence_id) REFERENCES evidence (tenant_id, id);

CREATE INDEX ON investigation_evidence (tenant_id, evidence_id);

ALTER TABLE assessment_evidence ADD FOREIGN KEY (tenant_id, assessment_id) REFERENCES risk_assessment (tenant_id, id);

CREATE INDEX ON assessment_evidence (tenant_id, assessment_id);

ALTER TABLE assessment_evidence ADD FOREIGN KEY (tenant_id, evidence_id) REFERENCES evidence (tenant_id, id);

CREATE INDEX ON assessment_evidence (tenant_id, evidence_id);

ALTER TABLE action_evidence ADD FOREIGN KEY (tenant_id, action_id) REFERENCES action (tenant_id, id);

CREATE INDEX ON action_evidence (tenant_id, action_id);

ALTER TABLE action_evidence ADD FOREIGN KEY (tenant_id, evidence_id) REFERENCES evidence (tenant_id, id);

CREATE INDEX ON action_evidence (tenant_id, evidence_id);

ALTER TABLE membership_invitation ADD FOREIGN KEY (tenant_id, membership_id) REFERENCES membership (tenant_id, id);

CREATE INDEX ON membership_invitation (tenant_id, membership_id);

ALTER TABLE membership_invitation ADD FOREIGN KEY (expected_user_id) REFERENCES user_ref (id);

CREATE INDEX ON membership_invitation (expected_user_id);

ALTER TABLE capture_qr ADD FOREIGN KEY (tenant_id, site_id) REFERENCES site (tenant_id, id);

CREATE INDEX ON capture_qr (tenant_id, site_id);

ALTER TABLE capture_qr ADD FOREIGN KEY (tenant_id, team_id) REFERENCES team (tenant_id, id);

CREATE INDEX ON capture_qr (tenant_id, team_id);

ALTER TABLE capture_credential ADD FOREIGN KEY (tenant_id, qr_id) REFERENCES capture_qr (tenant_id, id);

CREATE INDEX ON capture_credential (tenant_id, qr_id);

ALTER TABLE capture_session ADD FOREIGN KEY (tenant_id, credential_id) REFERENCES capture_credential (tenant_id, id);

CREATE INDEX ON capture_session (tenant_id, credential_id);

ALTER TABLE capture_session ADD FOREIGN KEY (tenant_id, report_id) REFERENCES report (tenant_id, id);

CREATE INDEX ON capture_session (tenant_id, report_id);

ALTER TABLE upload_reservation ADD FOREIGN KEY (tenant_id, session_id) REFERENCES capture_session (tenant_id, id);

CREATE INDEX ON upload_reservation (tenant_id, session_id);

ALTER TABLE upload_reservation ADD FOREIGN KEY (tenant_id, member_id) REFERENCES membership (tenant_id, id);

CREATE INDEX ON upload_reservation (tenant_id, member_id);

ALTER TABLE upload_reservation ADD FOREIGN KEY (tenant_id, evidence_id) REFERENCES evidence (tenant_id, id);

CREATE INDEX ON upload_reservation (tenant_id, evidence_id);

ALTER TABLE capture_exchange ADD FOREIGN KEY (tenant_id, credential_id) REFERENCES capture_credential (tenant_id, id);

CREATE INDEX ON capture_exchange (tenant_id, credential_id);

ALTER TABLE capture_exchange ADD FOREIGN KEY (tenant_id, session_id) REFERENCES capture_session (tenant_id, id);

CREATE INDEX ON capture_exchange (tenant_id, session_id);

ALTER TABLE report_draft_access ADD FOREIGN KEY (tenant_id, report_id) REFERENCES report (tenant_id, id);

CREATE INDEX ON report_draft_access (tenant_id, report_id);

ALTER TABLE report_draft_access ADD FOREIGN KEY (tenant_id, member_id) REFERENCES membership (tenant_id, id);

CREATE INDEX ON report_draft_access (tenant_id, member_id);

ALTER TABLE consumer_receipt ADD FOREIGN KEY (tenant_id, event_id) REFERENCES outbox (tenant_id, id);

CREATE INDEX ON consumer_receipt (tenant_id, event_id);

ALTER TABLE reporter_identity ADD FOREIGN KEY (tenant_id, report_id, report_mode) REFERENCES report (tenant_id, id, mode);

CREATE INDEX ON reporter_identity (tenant_id, report_id, report_mode);

ALTER TABLE membership_invitation ADD FOREIGN KEY (tenant_id, membership_id, expected_user_id) REFERENCES membership (tenant_id, id, user_id);

CREATE INDEX ON membership_invitation (tenant_id, membership_id, expected_user_id);

ALTER TABLE capture_qr ADD FOREIGN KEY (tenant_id, site_id, team_id) REFERENCES team (tenant_id, site_id, id);

CREATE INDEX ON capture_qr (tenant_id, site_id, team_id);

ALTER TABLE document_version ADD FOREIGN KEY (tenant_id, document_id, supersedes_id) REFERENCES document_version (tenant_id, document_id, id);

CREATE INDEX ON document_version (tenant_id, document_id, supersedes_id);

ALTER TABLE policy_version ADD FOREIGN KEY (tenant_id, kind, supersedes_id) REFERENCES policy_version (tenant_id, kind, id);

CREATE INDEX ON policy_version (tenant_id, kind, supersedes_id);

ALTER TABLE capture_exchange ADD FOREIGN KEY (tenant_id, session_id, credential_id) REFERENCES capture_session (tenant_id, id, credential_id);

CREATE INDEX ON capture_exchange (tenant_id, session_id, credential_id);

ALTER TABLE report ADD FOREIGN KEY (tenant_id, site_id, team_id) REFERENCES team (tenant_id, site_id, id);

CREATE INDEX ON report (tenant_id, site_id, team_id);

ALTER TABLE taxonomy_term ADD FOREIGN KEY (tenant_id, taxonomy_id, parent_id) REFERENCES taxonomy_term (tenant_id, taxonomy_id, id);

CREATE INDEX ON taxonomy_term (tenant_id, taxonomy_id, parent_id);

ALTER TABLE audit_item ADD FOREIGN KEY (tenant_id, checklist_id, audit_id) REFERENCES audit (tenant_id, checklist_id, id);

CREATE INDEX ON audit_item (tenant_id, checklist_id, audit_id);

ALTER TABLE audit_item ADD FOREIGN KEY (tenant_id, checklist_id, checklist_item_id) REFERENCES checklist_item (tenant_id, checklist_id, id);

CREATE INDEX ON audit_item (tenant_id, checklist_id, checklist_item_id);

ALTER TABLE risk_cell ADD FOREIGN KEY (tenant_id, matrix_id, probability_code) REFERENCES risk_probability (tenant_id, matrix_id, code);

CREATE INDEX ON risk_cell (tenant_id, matrix_id, probability_code);

ALTER TABLE risk_cell ADD FOREIGN KEY (tenant_id, matrix_id, severity_code) REFERENCES risk_severity (tenant_id, matrix_id, code);

CREATE INDEX ON risk_cell (tenant_id, matrix_id, severity_code);

ALTER TABLE risk_assessment ADD FOREIGN KEY (tenant_id, matrix_id, risk_cell_id) REFERENCES risk_cell (tenant_id, matrix_id, id);

CREATE INDEX ON risk_assessment (tenant_id, matrix_id, risk_cell_id);

ALTER TABLE risk_assessment ADD FOREIGN KEY (tenant_id, consequence_id, previous_id) REFERENCES risk_assessment (tenant_id, consequence_id, id);

CREATE INDEX ON risk_assessment (tenant_id, consequence_id, previous_id);

ALTER TABLE assessment_control ADD FOREIGN KEY (tenant_id, control_id, application_id) REFERENCES control_application (tenant_id, control_id, id);

CREATE INDEX ON assessment_control (tenant_id, control_id, application_id);

ALTER TABLE tenant ENABLE ROW LEVEL SECURITY;

ALTER TABLE tenant FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON tenant TO icarus_runtime USING (id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON tenant TO icarus_runtime;

GRANT SELECT, INSERT ON user_ref TO icarus_identity;

ALTER TABLE site ENABLE ROW LEVEL SECURITY;

ALTER TABLE site FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON site TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON site TO icarus_runtime;

ALTER TABLE team ENABLE ROW LEVEL SECURITY;

ALTER TABLE team FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON team TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON team TO icarus_runtime;

ALTER TABLE membership ENABLE ROW LEVEL SECURITY;

ALTER TABLE membership FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON membership TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT ON membership TO icarus_runtime;

ALTER TABLE role ENABLE ROW LEVEL SECURITY;

ALTER TABLE role FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON role TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON role TO icarus_runtime;

ALTER TABLE permission ENABLE ROW LEVEL SECURITY;

ALTER TABLE permission FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON permission TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON permission TO icarus_runtime;

ALTER TABLE role_permission ENABLE ROW LEVEL SECURITY;

ALTER TABLE role_permission FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON role_permission TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON role_permission TO icarus_runtime;

ALTER TABLE authority_grant ENABLE ROW LEVEL SECURITY;

ALTER TABLE authority_grant FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON authority_grant TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON authority_grant TO icarus_runtime;

ALTER TABLE delegation ENABLE ROW LEVEL SECURITY;

ALTER TABLE delegation FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON delegation TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON delegation TO icarus_runtime;

ALTER TABLE policy_version ENABLE ROW LEVEL SECURITY;

ALTER TABLE policy_version FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON policy_version TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON policy_version TO icarus_runtime;

ALTER TABLE taxonomy_version ENABLE ROW LEVEL SECURITY;

ALTER TABLE taxonomy_version FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON taxonomy_version TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON taxonomy_version TO icarus_runtime;

ALTER TABLE taxonomy_term ENABLE ROW LEVEL SECURITY;

ALTER TABLE taxonomy_term FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON taxonomy_term TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON taxonomy_term TO icarus_runtime;

ALTER TABLE asset_reference ENABLE ROW LEVEL SECURITY;

ALTER TABLE asset_reference FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON asset_reference TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON asset_reference TO icarus_runtime;

ALTER TABLE report ENABLE ROW LEVEL SECURITY;

ALTER TABLE report FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON report TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON report TO icarus_runtime;

ALTER TABLE reporter_identity ENABLE ROW LEVEL SECURITY;

ALTER TABLE reporter_identity FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON reporter_identity TO icarus_vault USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT ON reporter_identity TO icarus_vault;

ALTER TABLE report_event ENABLE ROW LEVEL SECURITY;

ALTER TABLE report_event FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON report_event TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT ON report_event TO icarus_runtime;

ALTER TABLE report_access_token ENABLE ROW LEVEL SECURITY;

ALTER TABLE report_access_token FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON report_access_token TO icarus_capture USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON report_access_token TO icarus_capture;

ALTER TABLE followup_message ENABLE ROW LEVEL SECURITY;

ALTER TABLE followup_message FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON followup_message TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON followup_message TO icarus_runtime;

ALTER TABLE hazard_identification ENABLE ROW LEVEL SECURITY;

ALTER TABLE hazard_identification FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON hazard_identification TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON hazard_identification TO icarus_runtime;

ALTER TABLE hazard ENABLE ROW LEVEL SECURITY;

ALTER TABLE hazard FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON hazard TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON hazard TO icarus_runtime;

ALTER TABLE report_hazard ENABLE ROW LEVEL SECURITY;

ALTER TABLE report_hazard FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON report_hazard TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON report_hazard TO icarus_runtime;

ALTER TABLE identification_hazard ENABLE ROW LEVEL SECURITY;

ALTER TABLE identification_hazard FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON identification_hazard TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON identification_hazard TO icarus_runtime;

ALTER TABLE consequence ENABLE ROW LEVEL SECURITY;

ALTER TABLE consequence FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON consequence TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON consequence TO icarus_runtime;

ALTER TABLE investigation ENABLE ROW LEVEL SECURITY;

ALTER TABLE investigation FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON investigation TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON investigation TO icarus_runtime;

ALTER TABLE investigation_revision ENABLE ROW LEVEL SECURITY;

ALTER TABLE investigation_revision FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON investigation_revision TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT ON investigation_revision TO icarus_runtime;

ALTER TABLE investigation_report ENABLE ROW LEVEL SECURITY;

ALTER TABLE investigation_report FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON investigation_report TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON investigation_report TO icarus_runtime;

ALTER TABLE investigation_hazard ENABLE ROW LEVEL SECURITY;

ALTER TABLE investigation_hazard FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON investigation_hazard TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON investigation_hazard TO icarus_runtime;

ALTER TABLE timeline_event ENABLE ROW LEVEL SECURITY;

ALTER TABLE timeline_event FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON timeline_event TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON timeline_event TO icarus_runtime;

ALTER TABLE finding ENABLE ROW LEVEL SECURITY;

ALTER TABLE finding FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON finding TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON finding TO icarus_runtime;

ALTER TABLE evidence ENABLE ROW LEVEL SECURITY;

ALTER TABLE evidence FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON evidence TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT ON evidence TO icarus_runtime;

ALTER TABLE risk_method ENABLE ROW LEVEL SECURITY;

ALTER TABLE risk_method FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON risk_method TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON risk_method TO icarus_runtime;

ALTER TABLE risk_matrix_version ENABLE ROW LEVEL SECURITY;

ALTER TABLE risk_matrix_version FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON risk_matrix_version TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON risk_matrix_version TO icarus_runtime;

ALTER TABLE risk_probability ENABLE ROW LEVEL SECURITY;

ALTER TABLE risk_probability FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON risk_probability TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON risk_probability TO icarus_runtime;

ALTER TABLE risk_severity ENABLE ROW LEVEL SECURITY;

ALTER TABLE risk_severity FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON risk_severity TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON risk_severity TO icarus_runtime;

ALTER TABLE risk_cell ENABLE ROW LEVEL SECURITY;

ALTER TABLE risk_cell FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON risk_cell TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON risk_cell TO icarus_runtime;

ALTER TABLE risk_assessment ENABLE ROW LEVEL SECURITY;

ALTER TABLE risk_assessment FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON risk_assessment TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON risk_assessment TO icarus_runtime;

ALTER TABLE assessment_control ENABLE ROW LEVEL SECURITY;

ALTER TABLE assessment_control FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON assessment_control TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON assessment_control TO icarus_runtime;

ALTER TABLE assessment_decision ENABLE ROW LEVEL SECURITY;

ALTER TABLE assessment_decision FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON assessment_decision TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT ON assessment_decision TO icarus_runtime;

ALTER TABLE control ENABLE ROW LEVEL SECURITY;

ALTER TABLE control FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON control TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON control TO icarus_runtime;

ALTER TABLE control_application ENABLE ROW LEVEL SECURITY;

ALTER TABLE control_application FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON control_application TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON control_application TO icarus_runtime;

ALTER TABLE action ENABLE ROW LEVEL SECURITY;

ALTER TABLE action FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON action TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON action TO icarus_runtime;

ALTER TABLE effectiveness_check ENABLE ROW LEVEL SECURITY;

ALTER TABLE effectiveness_check FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON effectiveness_check TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON effectiveness_check TO icarus_runtime;

ALTER TABLE authority_notice ENABLE ROW LEVEL SECURITY;

ALTER TABLE authority_notice FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON authority_notice TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON authority_notice TO icarus_runtime;

GRANT SELECT ON regulatory_source TO icarus_runtime;

GRANT SELECT, INSERT ON regulatory_source TO icarus_public_ingest;

GRANT SELECT ON regulatory_revision TO icarus_runtime;

GRANT SELECT, INSERT ON regulatory_revision TO icarus_public_ingest;

GRANT SELECT ON requirement_version TO icarus_runtime;

GRANT SELECT, INSERT ON requirement_version TO icarus_public_ingest;

ALTER TABLE applicability ENABLE ROW LEVEL SECURITY;

ALTER TABLE applicability FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON applicability TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON applicability TO icarus_runtime;

ALTER TABLE compliance_evidence ENABLE ROW LEVEL SECURITY;

ALTER TABLE compliance_evidence FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON compliance_evidence TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON compliance_evidence TO icarus_runtime;

ALTER TABLE gap_item ENABLE ROW LEVEL SECURITY;

ALTER TABLE gap_item FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON gap_item TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON gap_item TO icarus_runtime;

ALTER TABLE implementation_milestone ENABLE ROW LEVEL SECURITY;

ALTER TABLE implementation_milestone FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON implementation_milestone TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON implementation_milestone TO icarus_runtime;

ALTER TABLE milestone_dependency ENABLE ROW LEVEL SECURITY;

ALTER TABLE milestone_dependency FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON milestone_dependency TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON milestone_dependency TO icarus_runtime;

ALTER TABLE authority_observation ENABLE ROW LEVEL SECURITY;

ALTER TABLE authority_observation FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON authority_observation TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON authority_observation TO icarus_runtime;

ALTER TABLE response_evidence ENABLE ROW LEVEL SECURITY;

ALTER TABLE response_evidence FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON response_evidence TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON response_evidence TO icarus_runtime;

ALTER TABLE document ENABLE ROW LEVEL SECURITY;

ALTER TABLE document FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON document TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON document TO icarus_runtime;

ALTER TABLE document_version ENABLE ROW LEVEL SECURITY;

ALTER TABLE document_version FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON document_version TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON document_version TO icarus_runtime;

ALTER TABLE document_section ENABLE ROW LEVEL SECURITY;

ALTER TABLE document_section FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON document_section TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON document_section TO icarus_runtime;

ALTER TABLE amendment ENABLE ROW LEVEL SECURITY;

ALTER TABLE amendment FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON amendment TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON amendment TO icarus_runtime;

ALTER TABLE effective_page ENABLE ROW LEVEL SECURITY;

ALTER TABLE effective_page FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON effective_page TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON effective_page TO icarus_runtime;

ALTER TABLE template_version ENABLE ROW LEVEL SECURITY;

ALTER TABLE template_version FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON template_version TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON template_version TO icarus_runtime;

ALTER TABLE generated_artifact ENABLE ROW LEVEL SECURITY;

ALTER TABLE generated_artifact FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON generated_artifact TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT ON generated_artifact TO icarus_runtime;

ALTER TABLE retention_policy ENABLE ROW LEVEL SECURITY;

ALTER TABLE retention_policy FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON retention_policy TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON retention_policy TO icarus_runtime;

ALTER TABLE legal_hold ENABLE ROW LEVEL SECURITY;

ALTER TABLE legal_hold FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON legal_hold TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON legal_hold TO icarus_runtime;

ALTER TABLE checklist_version ENABLE ROW LEVEL SECURITY;

ALTER TABLE checklist_version FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON checklist_version TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON checklist_version TO icarus_runtime;

ALTER TABLE checklist_item ENABLE ROW LEVEL SECURITY;

ALTER TABLE checklist_item FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON checklist_item TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON checklist_item TO icarus_runtime;

ALTER TABLE audit ENABLE ROW LEVEL SECURITY;

ALTER TABLE audit FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON audit TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON audit TO icarus_runtime;

ALTER TABLE audit_item ENABLE ROW LEVEL SECURITY;

ALTER TABLE audit_item FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON audit_item TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON audit_item TO icarus_runtime;

ALTER TABLE objective ENABLE ROW LEVEL SECURITY;

ALTER TABLE objective FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON objective TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON objective TO icarus_runtime;

ALTER TABLE metric_definition ENABLE ROW LEVEL SECURITY;

ALTER TABLE metric_definition FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON metric_definition TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON metric_definition TO icarus_runtime;

ALTER TABLE metric_value ENABLE ROW LEVEL SECURITY;

ALTER TABLE metric_value FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON metric_value TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON metric_value TO icarus_runtime;

ALTER TABLE exposure_record ENABLE ROW LEVEL SECURITY;

ALTER TABLE exposure_record FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON exposure_record TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON exposure_record TO icarus_runtime;

ALTER TABLE meeting ENABLE ROW LEVEL SECURITY;

ALTER TABLE meeting FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON meeting TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON meeting TO icarus_runtime;

ALTER TABLE meeting_attendee ENABLE ROW LEVEL SECURITY;

ALTER TABLE meeting_attendee FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON meeting_attendee TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON meeting_attendee TO icarus_runtime;

ALTER TABLE decision ENABLE ROW LEVEL SECURITY;

ALTER TABLE decision FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON decision TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON decision TO icarus_runtime;

ALTER TABLE training ENABLE ROW LEVEL SECURITY;

ALTER TABLE training FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON training TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON training TO icarus_runtime;

ALTER TABLE qualification ENABLE ROW LEVEL SECURITY;

ALTER TABLE qualification FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON qualification TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON qualification TO icarus_runtime;

ALTER TABLE communication ENABLE ROW LEVEL SECURITY;

ALTER TABLE communication FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON communication TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON communication TO icarus_runtime;

ALTER TABLE acknowledgement ENABLE ROW LEVEL SECURITY;

ALTER TABLE acknowledgement FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON acknowledgement TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON acknowledgement TO icarus_runtime;

ALTER TABLE change_request ENABLE ROW LEVEL SECURITY;

ALTER TABLE change_request FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON change_request TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON change_request TO icarus_runtime;

ALTER TABLE change_hazard ENABLE ROW LEVEL SECURITY;

ALTER TABLE change_hazard FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON change_hazard TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON change_hazard TO icarus_runtime;

ALTER TABLE emergency_plan ENABLE ROW LEVEL SECURITY;

ALTER TABLE emergency_plan FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON emergency_plan TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON emergency_plan TO icarus_runtime;

ALTER TABLE exercise ENABLE ROW LEVEL SECURITY;

ALTER TABLE exercise FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON exercise TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON exercise TO icarus_runtime;

GRANT SELECT ON external_source TO icarus_runtime;

GRANT SELECT, INSERT ON external_source TO icarus_public_ingest;

GRANT SELECT ON external_case TO icarus_runtime;

GRANT SELECT, INSERT ON external_case TO icarus_public_ingest;

ALTER TABLE external_case_review ENABLE ROW LEVEL SECURITY;

ALTER TABLE external_case_review FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON external_case_review TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON external_case_review TO icarus_runtime;

ALTER TABLE import_batch ENABLE ROW LEVEL SECURITY;

ALTER TABLE import_batch FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON import_batch TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON import_batch TO icarus_runtime;

ALTER TABLE import_row ENABLE ROW LEVEL SECURITY;

ALTER TABLE import_row FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON import_row TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON import_row TO icarus_runtime;

ALTER TABLE model_version ENABLE ROW LEVEL SECURITY;

ALTER TABLE model_version FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON model_version TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON model_version TO icarus_runtime;

ALTER TABLE model_review ENABLE ROW LEVEL SECURITY;

ALTER TABLE model_review FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON model_review TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON model_review TO icarus_runtime;

ALTER TABLE ai_run ENABLE ROW LEVEL SECURITY;

ALTER TABLE ai_run FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON ai_run TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON ai_run TO icarus_runtime;

ALTER TABLE retrieval_citation ENABLE ROW LEVEL SECURITY;

ALTER TABLE retrieval_citation FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON retrieval_citation TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON retrieval_citation TO icarus_runtime;

ALTER TABLE ai_review_event ENABLE ROW LEVEL SECURITY;

ALTER TABLE ai_review_event FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON ai_review_event TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT ON ai_review_event TO icarus_runtime;

ALTER TABLE value_measurement ENABLE ROW LEVEL SECURITY;

ALTER TABLE value_measurement FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON value_measurement TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON value_measurement TO icarus_runtime;

ALTER TABLE usage_cost ENABLE ROW LEVEL SECURITY;

ALTER TABLE usage_cost FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON usage_cost TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON usage_cost TO icarus_runtime;

ALTER TABLE usage_budget ENABLE ROW LEVEL SECURITY;

ALTER TABLE usage_budget FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON usage_budget TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON usage_budget TO icarus_runtime;

ALTER TABLE audit_event ENABLE ROW LEVEL SECURITY;

ALTER TABLE audit_event FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON audit_event TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT ON audit_event TO icarus_runtime;

ALTER TABLE outbox ENABLE ROW LEVEL SECURITY;

ALTER TABLE outbox FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON outbox TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON outbox TO icarus_runtime;

ALTER TABLE job ENABLE ROW LEVEL SECURITY;

ALTER TABLE job FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON job TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON job TO icarus_runtime;

ALTER TABLE notification ENABLE ROW LEVEL SECURITY;

ALTER TABLE notification FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON notification TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON notification TO icarus_runtime;

ALTER TABLE task_inbox ENABLE ROW LEVEL SECURITY;

ALTER TABLE task_inbox FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON task_inbox TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON task_inbox TO icarus_runtime;

ALTER TABLE idempotency_key ENABLE ROW LEVEL SECURITY;

ALTER TABLE idempotency_key FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON idempotency_key TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON idempotency_key TO icarus_runtime;

ALTER TABLE report_evidence ENABLE ROW LEVEL SECURITY;

ALTER TABLE report_evidence FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON report_evidence TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT ON report_evidence TO icarus_runtime;

ALTER TABLE investigation_evidence ENABLE ROW LEVEL SECURITY;

ALTER TABLE investigation_evidence FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON investigation_evidence TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT ON investigation_evidence TO icarus_runtime;

ALTER TABLE assessment_evidence ENABLE ROW LEVEL SECURITY;

ALTER TABLE assessment_evidence FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON assessment_evidence TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT ON assessment_evidence TO icarus_runtime;

ALTER TABLE action_evidence ENABLE ROW LEVEL SECURITY;

ALTER TABLE action_evidence FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON action_evidence TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT ON action_evidence TO icarus_runtime;

ALTER TABLE membership_invitation ENABLE ROW LEVEL SECURITY;

ALTER TABLE membership_invitation FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON membership_invitation TO icarus_invitation USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT ON membership_invitation TO icarus_invitation;

ALTER TABLE capture_qr ENABLE ROW LEVEL SECURITY;

ALTER TABLE capture_qr FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON capture_qr TO icarus_capture USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE ON capture_qr TO icarus_capture;

ALTER TABLE capture_credential ENABLE ROW LEVEL SECURITY;

ALTER TABLE capture_credential FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON capture_credential TO icarus_capture USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT ON capture_credential TO icarus_capture;

ALTER TABLE capture_session ENABLE ROW LEVEL SECURITY;

ALTER TABLE capture_session FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON capture_session TO icarus_capture USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT ON capture_session TO icarus_capture;

ALTER TABLE upload_reservation ENABLE ROW LEVEL SECURITY;

ALTER TABLE upload_reservation FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON upload_reservation TO icarus_upload USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT ON upload_reservation TO icarus_upload;

ALTER TABLE capture_exchange ENABLE ROW LEVEL SECURITY;

ALTER TABLE capture_exchange FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON capture_exchange TO icarus_capture USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT ON capture_exchange TO icarus_capture;

ALTER TABLE report_draft_access ENABLE ROW LEVEL SECURITY;

ALTER TABLE report_draft_access FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON report_draft_access TO icarus_vault USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT ON report_draft_access TO icarus_vault;

ALTER TABLE consumer_receipt ENABLE ROW LEVEL SECURITY;

ALTER TABLE consumer_receipt FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_scope ON consumer_receipt TO icarus_runtime USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid) WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT ON consumer_receipt TO icarus_runtime;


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


-- Fragmento canónico incorporado por contracts.py. Funciones de ámbito transaccional.
CREATE POLICY report_privileged_check ON report TO icarus_schema
USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);
CREATE POLICY vault_privileged_check ON reporter_identity TO icarus_schema
USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);

CREATE FUNCTION guard_report() RETURNS trigger
LANGUAGE plpgsql SET search_path = pg_catalog, icarus, pg_temp AS $$
BEGIN
    IF TG_OP = 'UPDATE' AND OLD.status <> 'draft' AND
       (to_jsonb(NEW) - ARRAY['status','version']) IS DISTINCT FROM
       (to_jsonb(OLD) - ARRAY['status','version']) THEN
        RAISE EXCEPTION 'Original de reporte inmutable' USING ERRCODE = '23514';
    END IF;
    IF NEW.status='received' AND (TG_OP='INSERT' OR OLD.status='draft') THEN
        NEW.received_at := statement_timestamp();
    END IF;
    IF NEW.status = 'received' AND (TG_OP='INSERT' OR OLD.status='draft') AND NOT EXISTS (
        SELECT FROM policy_version p WHERE p.tenant_id=NEW.tenant_id AND p.id=NEW.policy_id
            AND p.kind='reporting' AND p.status='approved' AND p.effective_from <= statement_timestamp()
            AND p.rules->'modes' ? NEW.mode
    ) THEN
        RAISE EXCEPTION 'REPORTING_POLICY_NOT_ACTIVE' USING ERRCODE = '23514';
    END IF;
    RETURN NEW;
END;
$$;
CREATE TRIGGER report_original BEFORE INSERT OR UPDATE ON report
FOR EACH ROW EXECUTE FUNCTION guard_report();

-- El trigger sólo comprueba existencia. La cuenta que originó el comando no puede invocarlo ni leer la bóveda.
CREATE FUNCTION require_identified_identity() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, icarus, pg_temp AS $$
BEGIN
    IF NEW.mode = 'identified' AND NEW.status <> 'draft' AND NOT EXISTS (
        SELECT FROM reporter_identity v WHERE v.tenant_id=NEW.tenant_id AND v.report_id=NEW.id
    ) THEN
        RAISE EXCEPTION 'Identidad requerida' USING ERRCODE = '23514';
    END IF;
    RETURN NULL;
END;
$$;
CREATE CONSTRAINT TRIGGER report_identity_required AFTER INSERT OR UPDATE ON report
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION require_identified_identity();

CREATE FUNCTION guard_report_history() RETURNS trigger
LANGUAGE plpgsql SET search_path = pg_catalog, icarus, pg_temp AS $$
DECLARE current_state text;
BEGIN
    SELECT status INTO STRICT current_state FROM report
        WHERE tenant_id=NEW.tenant_id AND id=NEW.report_id FOR UPDATE;
    IF TG_TABLE_NAME = 'report_evidence' THEN
        IF NEW.is_original <> (current_state = 'draft') THEN
            RAISE EXCEPTION 'Evidencia original sólo durante recepción' USING ERRCODE = '23514';
        END IF;
    ELSIF NEW.event_type IN ('correction','supplement') AND
          (current_state='draft' OR NEW.author_id IS NULL OR btrim(NEW.reason)='' OR
           jsonb_typeof(NEW.revision_payload)<>'object' OR NEW.revision_payload='{}'::jsonb OR
           NEW.revision_payload-ARRAY['narrative','location_text','source_note']<>'{}'::jsonb) THEN
        RAISE EXCEPTION 'Corrección requiere reporte sellado, autor, motivo y contenido' USING ERRCODE = '23514';
    END IF;
    RETURN NEW;
END;
$$;
CREATE TRIGGER report_original_links BEFORE INSERT ON report_evidence
FOR EACH ROW EXECUTE FUNCTION guard_report_history();
CREATE TRIGGER report_history_validation BEFORE INSERT ON report_event
FOR EACH ROW EXECUTE FUNCTION guard_report_history();

CREATE POLICY scanner_scope ON evidence TO icarus_scanner
USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid)
WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);
GRANT SELECT, UPDATE(status, version) ON evidence TO icarus_scanner;

CREATE FUNCTION guard_assessment_links() RETURNS trigger
LANGUAGE plpgsql SET search_path = pg_catalog, icarus, pg_temp AS $$
DECLARE
    key_id uuid;
    key_tenant uuid;
    current_state text;
BEGIN
    IF TG_OP = 'DELETE' THEN
        key_id := OLD.assessment_id;
        key_tenant := OLD.tenant_id;
    ELSE
        key_id := NEW.assessment_id;
        key_tenant := NEW.tenant_id;
    END IF;
    IF TG_OP = 'UPDATE' AND (OLD.tenant_id, OLD.assessment_id) <> (NEW.tenant_id, NEW.assessment_id) THEN
        RAISE EXCEPTION 'Asociación no trasladable' USING ERRCODE = '23514';
    END IF;
    SELECT status INTO STRICT current_state FROM risk_assessment
        WHERE tenant_id=key_tenant AND id=key_id FOR UPDATE;
    IF TG_TABLE_NAME='assessment_control' AND TG_OP<>'DELETE' THEN
        IF NEW.application_id IS NOT NULL AND NOT EXISTS (
            SELECT FROM control_application ca JOIN risk_assessment a
              ON (a.tenant_id,a.consequence_id)=(ca.tenant_id,ca.consequence_id)
            WHERE (ca.tenant_id,ca.id,a.id)=(key_tenant,NEW.application_id,key_id)
        ) THEN
            RAISE EXCEPTION 'Aplicación de control fuera de consecuencia' USING ERRCODE='23514';
        END IF;
    END IF;
    IF current_state <> 'pending' OR EXISTS (
        SELECT FROM assessment_decision WHERE tenant_id=key_tenant AND assessment_id=key_id
    ) THEN
        RAISE EXCEPTION 'Contexto de evaluación sellado' USING ERRCODE = '23514';
    END IF;
    IF TG_OP = 'DELETE' THEN RETURN OLD; END IF;
    RETURN NEW;
END;
$$;
CREATE TRIGGER assessment_control_guard BEFORE INSERT OR UPDATE OR DELETE ON assessment_control
FOR EACH ROW EXECUTE FUNCTION guard_assessment_links();
CREATE TRIGGER assessment_evidence_guard BEFORE INSERT OR UPDATE OR DELETE ON assessment_evidence
FOR EACH ROW EXECUTE FUNCTION guard_assessment_links();

CREATE FUNCTION snapshot_risk_decision() RETURNS trigger
LANGUAGE plpgsql SET search_path = pg_catalog, icarus, pg_temp AS $$
DECLARE
    subject risk_assessment%ROWTYPE;
    policy policy_version%ROWTYPE;
    grant_record authority_grant%ROWTYPE;
    approver membership%ROWTYPE;
BEGIN
    SELECT * INTO STRICT subject FROM risk_assessment
        WHERE tenant_id=NEW.tenant_id AND id=NEW.assessment_id FOR UPDATE;
    SELECT p.* INTO STRICT policy FROM risk_matrix_version m JOIN policy_version p
        ON (p.tenant_id,p.id)=(m.tenant_id,m.authority_policy_id)
        WHERE (m.tenant_id,m.id)=(subject.tenant_id,subject.matrix_id)
          AND m.status='active' FOR SHARE OF m,p;
    SELECT * INTO STRICT grant_record FROM authority_grant
        WHERE (tenant_id,id)=(NEW.tenant_id,NEW.grant_id) FOR SHARE;
    SELECT * INTO STRICT approver FROM membership
        WHERE (tenant_id,id)=(NEW.tenant_id,NEW.approver_id) FOR SHARE;
    NEW.decided_at := statement_timestamp();
    IF subject.status <> 'pending' OR subject.assessor_id=NEW.approver_id OR
       policy.id<>NEW.authority_policy_id OR policy.kind<>'authority' OR policy.status<>'approved' OR
       policy.effective_from IS NULL OR policy.effective_from>NEW.decided_at OR approver.status<>'active' OR
       grant_record.revoked_at IS NOT NULL OR grant_record.valid_from>NEW.decided_at OR
       (grant_record.valid_to IS NOT NULL AND grant_record.valid_to<=NEW.decided_at) OR
       (grant_record.member_id<>NEW.approver_id AND NOT EXISTS (
          SELECT FROM delegation d JOIN membership original
            ON (original.tenant_id,original.id)=(d.tenant_id,grant_record.member_id)
          WHERE d.tenant_id=NEW.tenant_id AND d.grant_id=grant_record.id AND d.delegate_id=NEW.approver_id
            AND d.revoked_at IS NULL AND d.valid_from<=NEW.decided_at AND NEW.decided_at<d.valid_to
            AND original.status='active' FOR SHARE OF d,original
       )) THEN
        RAISE EXCEPTION 'Autoridad de decisión incompatible' USING ERRCODE = '23514';
    END IF;
    IF NOT EXISTS (
        SELECT FROM role_permission rp JOIN permission p
          ON (p.tenant_id,p.id)=(rp.tenant_id,rp.permission_id)
        WHERE (rp.tenant_id,rp.role_id)=(NEW.tenant_id,grant_record.role_id) AND p.code='accept'
    ) OR (grant_record.site_id IS NOT NULL AND NOT EXISTS (
        SELECT FROM consequence c JOIN hazard h ON (h.tenant_id,h.id)=(c.tenant_id,c.hazard_id)
        WHERE (c.tenant_id,c.id)=(subject.tenant_id,subject.consequence_id) AND h.site_id=grant_record.site_id
    )) THEN
        RAISE EXCEPTION 'Ámbito de autoridad incompatible' USING ERRCODE='23514';
    END IF;
    IF EXISTS (
        SELECT FROM assessment_evidence ae JOIN evidence e ON (e.tenant_id,e.id)=(ae.tenant_id,ae.evidence_id)
        WHERE (ae.tenant_id,ae.assessment_id)=(subject.tenant_id,subject.id) AND e.status<>'clean'
    ) THEN
        RAISE EXCEPTION 'EVIDENCE_QUARANTINED' USING ERRCODE='23514';
    END IF;
    NEW.snapshot := jsonb_build_object(
        'assessment', to_jsonb(subject),
        'policy', to_jsonb(policy),
        'policy_document', (SELECT jsonb_build_object('version',to_jsonb(d),'artifact',to_jsonb(e))
            FROM document_version d JOIN evidence e ON (e.tenant_id,e.id)=(d.tenant_id,d.evidence_id)
            WHERE (d.tenant_id,d.id)=(policy.tenant_id,policy.document_id)),
        'grant', to_jsonb(grant_record),
        'delegation', (SELECT coalesce(jsonb_agg(to_jsonb(d) ORDER BY d.id),'[]'::jsonb)
            FROM delegation d WHERE d.tenant_id=NEW.tenant_id AND d.grant_id=grant_record.id
                AND d.delegate_id=NEW.approver_id AND d.revoked_at IS NULL
                AND d.valid_from<=NEW.decided_at AND NEW.decided_at<d.valid_to),
        'consequence', (SELECT to_jsonb(c) FROM consequence c
            WHERE (c.tenant_id,c.id)=(subject.tenant_id,subject.consequence_id)),
        'controls', (SELECT coalesce(jsonb_agg(jsonb_build_object(
            'link',to_jsonb(ac),'control',to_jsonb(c),'application',to_jsonb(ca),'evidence',to_jsonb(ce))
            ORDER BY ac.id),'[]'::jsonb)
            FROM assessment_control ac JOIN control c ON (c.tenant_id,c.id)=(ac.tenant_id,ac.control_id)
            LEFT JOIN control_application ca ON (ca.tenant_id,ca.id)=(ac.tenant_id,ac.application_id)
            LEFT JOIN evidence ce ON (ce.tenant_id,ce.id)=(ca.tenant_id,ca.evidence_id)
            WHERE (ac.tenant_id,ac.assessment_id)=(subject.tenant_id,subject.id)),
        'evidence', (SELECT coalesce(jsonb_agg(jsonb_build_object(
            'link',to_jsonb(ae),'artifact',to_jsonb(e)) ORDER BY ae.id),'[]'::jsonb)
            FROM assessment_evidence ae JOIN evidence e ON (e.tenant_id,e.id)=(ae.tenant_id,ae.evidence_id)
            WHERE (ae.tenant_id,ae.assessment_id)=(subject.tenant_id,subject.id))
    );
    RETURN NEW;
END;
$$;
CREATE TRIGGER assessment_snapshot BEFORE INSERT ON assessment_decision
FOR EACH ROW EXECUTE FUNCTION snapshot_risk_decision();

CREATE FUNCTION require_sealed_assessment() RETURNS trigger
LANGUAGE plpgsql SET search_path = pg_catalog, icarus, pg_temp AS $$
BEGIN
    IF NOT EXISTS (SELECT FROM risk_assessment a WHERE (a.tenant_id,a.id)=(NEW.tenant_id,NEW.assessment_id)
                   AND a.status=CASE NEW.decision WHEN 'approve' THEN 'approved' ELSE 'rejected' END
                   AND (to_jsonb(a)-ARRAY['status','version'])=((NEW.snapshot->'assessment')-ARRAY['status','version'])) THEN
        RAISE EXCEPTION 'Sellar evaluación en la misma transacción de decisión' USING ERRCODE = '23514';
    END IF;
    RETURN NULL;
END;
$$;
CREATE CONSTRAINT TRIGGER decision_atomic AFTER INSERT ON assessment_decision
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION require_sealed_assessment();

CREATE FUNCTION guard_policy() RETURNS trigger
LANGUAGE plpgsql SET search_path = pg_catalog, icarus, pg_temp AS $$
BEGIN
    IF OLD.status <> 'draft' AND
       (to_jsonb(NEW)-ARRAY['status','version']) IS DISTINCT FROM (to_jsonb(OLD)-ARRAY['status','version']) THEN
        RAISE EXCEPTION 'Política publicada inmutable' USING ERRCODE = '23514';
    END IF;
    IF NEW.status='approved' AND (
        NOT EXISTS (
            SELECT FROM document_version d JOIN evidence e ON (e.tenant_id,e.id)=(d.tenant_id,d.evidence_id)
              WHERE (d.tenant_id,d.id)=(NEW.tenant_id,NEW.document_id)
                AND d.status IN ('internal','filed','official') AND e.status='clean' FOR SHARE OF d
        ) OR
        num_nonnulls(NEW.approved_by,NEW.approved_at,NEW.effective_from)<>3 OR
        (NEW.kind='reporting' AND (
           jsonb_typeof(NEW.rules->'modes') IS DISTINCT FROM 'array' OR
           NOT (NEW.rules->'modes' <@ '["identified","confidential","anonymous"]'::jsonb) OR
           NEW.rules->'modes'='[]'::jsonb
        ))
    ) THEN
        RAISE EXCEPTION 'Política incompleta' USING ERRCODE = '23514';
    END IF;
    RETURN NEW;
END;
$$;
CREATE TRIGGER published_policy BEFORE UPDATE ON policy_version
FOR EACH ROW EXECUTE FUNCTION guard_policy();

CREATE FUNCTION guard_published_document() RETURNS trigger
LANGUAGE plpgsql SET search_path = pg_catalog, icarus, pg_temp AS $$
BEGIN
    IF OLD.status IN ('internal','filed','official','superseded') AND
       (to_jsonb(NEW)-ARRAY['status','version','filing_id','official_id']) IS DISTINCT FROM
       (to_jsonb(OLD)-ARRAY['status','version','filing_id','official_id']) THEN
        RAISE EXCEPTION 'Documento aprobado inmutable' USING ERRCODE = '23514';
    END IF;
    IF (OLD.filing_id IS NOT NULL AND NEW.filing_id IS DISTINCT FROM OLD.filing_id) OR
       (OLD.official_id IS NOT NULL AND NEW.official_id IS DISTINCT FROM OLD.official_id) THEN
        RAISE EXCEPTION 'Constancia registrada inmutable' USING ERRCODE = '23514';
    END IF;
    RETURN NEW;
END;
$$;
CREATE TRIGGER approved_document BEFORE UPDATE ON document_version
FOR EACH ROW EXECUTE FUNCTION guard_published_document();

CREATE POLICY invitation_membership_scope ON membership TO icarus_invitation
USING (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid)
WITH CHECK (tenant_id = nullif(current_setting('icarus.tenant_id', true), '')::uuid);
GRANT SELECT, UPDATE(status, revoked_at, version) ON membership TO icarus_invitation;
GRANT UPDATE(version) ON membership TO icarus_runtime;
GRANT UPDATE(status, resolved_at, resolution_key, version) ON membership_invitation TO icarus_invitation;
CREATE UNIQUE INDEX membership_one_pending_invitation ON membership_invitation (tenant_id,membership_id)
WHERE status='pending';

CREATE FUNCTION resolve_invitation(p_tenant uuid, p_digest text, p_user uuid, p_key text, p_accept boolean)
RETURNS uuid LANGUAGE plpgsql SET search_path = pg_catalog, icarus, pg_temp AS $$
DECLARE
    invitation membership_invitation%ROWTYPE;
    current_membership membership%ROWTYPE;
    target_state text := CASE WHEN p_accept THEN 'accepted' ELSE 'declined' END;
BEGIN
    SELECT * INTO invitation FROM membership_invitation
        WHERE tenant_id=p_tenant AND digest=p_digest AND expected_user_id=p_user;
    IF NOT FOUND THEN RAISE EXCEPTION 'INVITATION_INVALID' USING ERRCODE='23514'; END IF;
    SELECT * INTO STRICT current_membership FROM membership
        WHERE (tenant_id,id)=(p_tenant,invitation.membership_id) FOR UPDATE;
    SELECT * INTO STRICT invitation FROM membership_invitation
        WHERE (tenant_id,id)=(p_tenant,invitation.id) FOR UPDATE;
    IF invitation.status=target_state AND invitation.resolution_key=p_key AND
       current_membership.status=(CASE WHEN p_accept THEN 'active' ELSE 'invited' END) THEN
        RETURN invitation.membership_id;
    END IF;
    IF invitation.status<>'pending' OR invitation.expires_at<=clock_timestamp() OR
       current_membership.status<>'invited' OR p_key IS NULL THEN
        RAISE EXCEPTION 'INVITATION_INVALID' USING ERRCODE='23514';
    END IF;
    UPDATE membership_invitation SET status=target_state,resolved_at=clock_timestamp(),
        resolution_key=p_key,version=version+1 WHERE (tenant_id,id)=(p_tenant,invitation.id);
    IF p_accept THEN
        UPDATE membership SET status='active',version=version+1
            WHERE (tenant_id,id)=(p_tenant,invitation.membership_id);
    END IF;
    RETURN invitation.membership_id;
END;
$$;
GRANT EXECUTE ON FUNCTION resolve_invitation(uuid,text,uuid,text,boolean) TO icarus_invitation;

CREATE FUNCTION guard_membership_activation() RETURNS trigger
LANGUAGE plpgsql SET search_path = pg_catalog, icarus, pg_temp AS $$
BEGIN
    IF NEW.status='active' AND OLD.status<>'active' AND NOT EXISTS (
        SELECT FROM membership_invitation i WHERE (i.tenant_id,i.membership_id)=(NEW.tenant_id,NEW.id)
            AND i.expected_user_id=NEW.user_id AND i.status='accepted'
    ) THEN
        RAISE EXCEPTION 'INVITATION_INVALID' USING ERRCODE='23514';
    END IF;
    RETURN NEW;
END;
$$;
CREATE TRIGGER membership_activation BEFORE UPDATE ON membership
FOR EACH ROW EXECUTE FUNCTION guard_membership_activation();

GRANT UPDATE(revoked_at, use_count, version) ON capture_credential TO icarus_capture;
GRANT UPDATE(revoked_at, consumed_at, request_key, payload_hash, report_id, encrypted_receipt, version) ON capture_session TO icarus_capture;
CREATE UNIQUE INDEX qr_one_current_credential ON capture_credential(tenant_id,qr_id) WHERE revoked_at IS NULL;

CREATE FUNCTION exchange_capture_credential(
    p_tenant uuid, p_digest text, p_request_key text, p_session_digest text, p_encrypted_response bytea
) RETURNS uuid LANGUAGE plpgsql SET search_path = pg_catalog, icarus, pg_temp AS $$
DECLARE
    credential capture_credential%ROWTYPE;
    session_id uuid;
    issued_at timestamptz;
BEGIN
    SELECT * INTO credential FROM capture_credential
        WHERE tenant_id=p_tenant AND digest=p_digest FOR UPDATE;
    issued_at := clock_timestamp();
    IF NOT FOUND OR credential.revoked_at IS NOT NULL OR credential.expires_at<=issued_at THEN
        RAISE EXCEPTION 'CAPTURE_CREDENTIAL_INVALID' USING ERRCODE='23514';
    END IF;
    SELECT e.session_id INTO session_id FROM capture_exchange e JOIN capture_session s
        ON (s.tenant_id,s.id)=(e.tenant_id,e.session_id)
        WHERE (e.tenant_id,e.credential_id,e.request_key)=(p_tenant,credential.id,p_request_key)
          AND s.expires_at>issued_at AND s.revoked_at IS NULL;
    IF FOUND THEN RETURN session_id; END IF;
    IF EXISTS (SELECT FROM capture_exchange e WHERE
        (e.tenant_id,e.credential_id,e.request_key)=(p_tenant,credential.id,p_request_key)) THEN
        RAISE EXCEPTION 'CAPTURE_SESSION_INVALID' USING ERRCODE='23514';
    END IF;
    IF credential.use_limit IS NOT NULL AND credential.use_count>=credential.use_limit THEN
        RAISE EXCEPTION 'CAPTURE_CREDENTIAL_INVALID' USING ERRCODE='23514';
    END IF;
    UPDATE capture_credential SET use_count=use_count+1, version=version+1
        WHERE (tenant_id,id)=(p_tenant,credential.id);
    INSERT INTO capture_session(tenant_id,credential_id,digest,expires_at)
        VALUES(p_tenant,credential.id,p_session_digest,least(credential.expires_at,issued_at+interval '15 minutes'))
        RETURNING id INTO session_id;
    INSERT INTO capture_exchange(tenant_id,credential_id,request_key,session_id,encrypted_response)
        VALUES(p_tenant,credential.id,p_request_key,session_id,p_encrypted_response);
    RETURN session_id;
END;
$$;
GRANT EXECUTE ON FUNCTION exchange_capture_credential(uuid,text,text,text,bytea) TO icarus_capture;

CREATE FUNCTION consume_capture_session(
    p_tenant uuid, p_digest text, p_request_key text, p_payload_hash text, p_report uuid, p_encrypted_receipt bytea
) RETURNS uuid LANGUAGE plpgsql SET search_path = pg_catalog, icarus, pg_temp AS $$
DECLARE
    captured capture_session%ROWTYPE;
    credential capture_credential%ROWTYPE;
BEGIN
    SELECT * INTO captured FROM capture_session WHERE tenant_id=p_tenant AND digest=p_digest;
    IF NOT FOUND THEN RAISE EXCEPTION 'CAPTURE_SESSION_INVALID' USING ERRCODE='23514'; END IF;
    SELECT * INTO STRICT credential FROM capture_credential
        WHERE (tenant_id,id)=(p_tenant,captured.credential_id) FOR UPDATE;
    SELECT * INTO STRICT captured FROM capture_session
        WHERE (tenant_id,id)=(p_tenant,captured.id) FOR UPDATE;
    IF credential.revoked_at IS NOT NULL OR credential.expires_at<=clock_timestamp() OR
       captured.revoked_at IS NOT NULL OR captured.expires_at<=clock_timestamp() THEN
        RAISE EXCEPTION 'CAPTURE_SESSION_INVALID' USING ERRCODE='23514';
    END IF;
    IF captured.consumed_at IS NOT NULL THEN
        IF captured.request_key=p_request_key AND captured.payload_hash=p_payload_hash THEN
            RETURN captured.report_id;
        END IF;
        RAISE EXCEPTION 'IDEMPOTENCY_CONFLICT' USING ERRCODE='23514';
    END IF;
    UPDATE capture_session SET consumed_at=clock_timestamp(),request_key=p_request_key,
        payload_hash=p_payload_hash,report_id=p_report,encrypted_receipt=p_encrypted_receipt,version=version+1
        WHERE (tenant_id,id)=(p_tenant,captured.id);
    RETURN p_report;
END;
$$;
GRANT EXECUTE ON FUNCTION consume_capture_session(uuid,text,text,text,uuid,bytea) TO icarus_capture;

CREATE FUNCTION tracking_matches(p_tenant uuid, p_digest text, p_report uuid)
RETURNS boolean LANGUAGE sql STABLE SET search_path = pg_catalog, icarus, pg_temp AS $$
    SELECT EXISTS (SELECT FROM report_access_token
        WHERE tenant_id=p_tenant AND digest=p_digest AND report_id=p_report
            AND revoked_at IS NULL AND expires_at>statement_timestamp());
$$;
GRANT EXECUTE ON FUNCTION tracking_matches(uuid,text,uuid) TO icarus_capture;

CREATE FUNCTION require_clean_evidence() RETURNS trigger
LANGUAGE plpgsql SET search_path = pg_catalog, icarus, pg_temp AS $$
DECLARE
    field text;
    candidate uuid;
BEGIN
    FOREACH field IN ARRAY TG_ARGV LOOP
        candidate := (to_jsonb(NEW)->>field)::uuid;
        IF candidate IS NOT NULL AND NOT EXISTS (
            SELECT FROM evidence e WHERE (e.tenant_id,e.id)=(NEW.tenant_id,candidate) AND e.status='clean'
        ) THEN
            RAISE EXCEPTION 'EVIDENCE_QUARANTINED' USING ERRCODE='23514';
        END IF;
    END LOOP;
    RETURN NEW;
END;
$$;
CREATE TRIGGER effectiveness_evidence BEFORE INSERT OR UPDATE ON effectiveness_check
FOR EACH ROW EXECUTE FUNCTION require_clean_evidence('evidence_id');
CREATE TRIGGER official_notice_evidence BEFORE UPDATE ON authority_notice
FOR EACH ROW EXECUTE FUNCTION require_clean_evidence('receipt_id','outcome_id');
CREATE TRIGGER official_document_evidence BEFORE UPDATE ON document_version
FOR EACH ROW EXECUTE FUNCTION require_clean_evidence('filing_id','official_id');
CREATE TRIGGER official_milestone_evidence BEFORE UPDATE ON implementation_milestone
FOR EACH ROW EXECUTE FUNCTION require_clean_evidence('approval_evidence_id');
CREATE TRIGGER official_observation_evidence BEFORE UPDATE ON authority_observation
FOR EACH ROW EXECUTE FUNCTION require_clean_evidence('closure_id');
CREATE TRIGGER risk_approval_evidence BEFORE UPDATE ON risk_matrix_version
FOR EACH ROW EXECUTE FUNCTION require_clean_evidence('approval_id');

CREATE POLICY capture_scope_check ON capture_credential TO icarus_schema
USING (tenant_id=nullif(current_setting('icarus.tenant_id',true),'')::uuid);
CREATE POLICY qr_scope_check ON capture_qr TO icarus_schema
USING (tenant_id=nullif(current_setting('icarus.tenant_id',true),'')::uuid);
CREATE FUNCTION require_capture_report_scope() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, icarus, pg_temp AS $$
BEGIN
    IF NEW.report_id IS NOT NULL AND NOT EXISTS (
        SELECT FROM report r JOIN capture_credential c ON (c.tenant_id,c.id)=(NEW.tenant_id,NEW.credential_id)
        JOIN capture_qr q ON (q.tenant_id,q.id)=(c.tenant_id,c.qr_id)
        WHERE (r.tenant_id,r.id)=(NEW.tenant_id,NEW.report_id)
          AND r.status<>'draft'
          AND (q.site_id IS NULL OR q.site_id=r.site_id)
          AND (q.team_id IS NULL OR q.team_id=r.team_id)
    ) THEN
        RAISE EXCEPTION 'CAPTURE_SESSION_INVALID' USING ERRCODE='23514';
    END IF;
    RETURN NULL;
END;
$$;
CREATE CONSTRAINT TRIGGER capture_report_scope AFTER INSERT OR UPDATE ON capture_session
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION require_capture_report_scope();

CREATE FUNCTION freeze_effectiveness_result() RETURNS trigger
LANGUAGE plpgsql SET search_path = pg_catalog, icarus, pg_temp AS $$
BEGIN
    IF OLD.status<>'planned' THEN
        RAISE EXCEPTION 'Conservar resultado y planificar nueva comprobación' USING ERRCODE='23514';
    END IF;
    RETURN NEW;
END;
$$;
CREATE TRIGGER recorded_effectiveness BEFORE UPDATE ON effectiveness_check
FOR EACH ROW EXECUTE FUNCTION freeze_effectiveness_result();

CREATE POLICY membership_directory_check ON membership TO icarus_schema
USING (user_id = nullif(current_setting('icarus.verified_user_id',true),'')::uuid AND status='active');
CREATE FUNCTION active_memberships_for_principal(p_user uuid)
RETURNS TABLE(organization_id uuid, membership_id uuid)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, icarus, pg_temp AS $$
    SELECT tenant_id,id FROM membership WHERE user_id=p_user
      AND p_user=nullif(current_setting('icarus.verified_user_id',true),'')::uuid AND status='active';
$$;
GRANT EXECUTE ON FUNCTION active_memberships_for_principal(uuid) TO icarus_identity;

CREATE FUNCTION rotate_capture_credential(
    p_tenant uuid, p_qr uuid, p_version bigint, p_digest text, p_expires timestamptz, p_limit integer
) RETURNS uuid LANGUAGE plpgsql SET search_path = pg_catalog, icarus, pg_temp AS $$
DECLARE result_id uuid;
BEGIN
    UPDATE capture_qr SET version=version+1 WHERE (tenant_id,id)=(p_tenant,p_qr) AND version=p_version;
    IF NOT FOUND THEN RAISE EXCEPTION 'VERSION_MISMATCH' USING ERRCODE='23514'; END IF;
    UPDATE capture_credential SET revoked_at=clock_timestamp(),version=version+1
        WHERE (tenant_id,qr_id)=(p_tenant,p_qr) AND revoked_at IS NULL;
    IF p_digest IS NULL THEN RETURN NULL; END IF;
    IF p_expires IS NULL OR p_expires<=clock_timestamp() THEN
        RAISE EXCEPTION 'CAPTURE_CREDENTIAL_INVALID' USING ERRCODE='23514';
    END IF;
    INSERT INTO capture_credential(tenant_id,qr_id,digest,expires_at,use_limit,use_count)
    VALUES(p_tenant,p_qr,p_digest,p_expires,p_limit,0) RETURNING id INTO result_id;
    RETURN result_id;
END;
$$;
GRANT EXECUTE ON FUNCTION rotate_capture_credential(uuid,uuid,bigint,text,timestamptz,integer) TO icarus_capture;

CREATE FUNCTION freeze_resolved_invitation() RETURNS trigger
LANGUAGE plpgsql SET search_path = pg_catalog, icarus, pg_temp AS $$
BEGIN
    IF OLD.status<>'pending' THEN
        RAISE EXCEPTION 'Invitación resuelta, conservar historial' USING ERRCODE='23514';
    END IF;
    RETURN NEW;
END;
$$;
CREATE TRIGGER resolved_invitation BEFORE UPDATE ON membership_invitation
FOR EACH ROW EXECUTE FUNCTION freeze_resolved_invitation();

GRANT UPDATE(evidence_id,finalized_at,version) ON upload_reservation TO icarus_upload;
CREATE POLICY upload_evidence_validation ON evidence TO icarus_schema
USING (tenant_id=nullif(current_setting('icarus.tenant_id',true),'')::uuid);
CREATE FUNCTION match_reserved_evidence() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, icarus, pg_temp AS $$
BEGIN
    IF TG_OP='UPDATE' AND OLD.finalized_at IS NOT NULL THEN
        RAISE EXCEPTION 'Reserva finalizada' USING ERRCODE='23514';
    END IF;
    IF NEW.finalized_at IS NOT NULL AND (NEW.finalized_at>=NEW.expires_at OR NOT EXISTS(
        SELECT FROM evidence e WHERE (e.tenant_id,e.id)=(NEW.tenant_id,NEW.evidence_id)
          AND e.blob_key=NEW.blob_key AND e.sha256=NEW.expected_sha256
          AND e.size_bytes=NEW.expected_size AND e.content_type=NEW.content_type
    )) THEN
        RAISE EXCEPTION 'Evidencia incompatible con su reserva' USING ERRCODE='23514';
    END IF;
    RETURN NEW;
END;
$$;
CREATE TRIGGER upload_finalize BEFORE INSERT OR UPDATE ON upload_reservation
FOR EACH ROW EXECUTE FUNCTION match_reserved_evidence();

GRANT DELETE ON report_draft_access TO icarus_vault;
CREATE POLICY draft_reference_validation ON report_draft_access TO icarus_schema
USING (tenant_id=nullif(current_setting('icarus.tenant_id',true),'')::uuid);
CREATE FUNCTION draft_access_scope() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, icarus, pg_temp AS $$
BEGIN
    IF TG_TABLE_NAME='report_draft_access' THEN
        PERFORM FROM report WHERE (tenant_id,id)=(NEW.tenant_id,NEW.report_id) AND status='draft' FOR UPDATE;
        IF NOT FOUND THEN RAISE EXCEPTION 'Acceso de borrador fuera de estado' USING ERRCODE='23514'; END IF;
    ELSIF NEW.status<>'draft' AND EXISTS (
        SELECT FROM report_draft_access a WHERE (a.tenant_id,a.report_id)=(NEW.tenant_id,NEW.id)
    ) THEN
        RAISE EXCEPTION 'Retirar asociación de borrador antes de sellar' USING ERRCODE='23514';
    END IF;
    RETURN NEW;
END;
$$;
CREATE TRIGGER draft_access_before_insert BEFORE INSERT ON report_draft_access
FOR EACH ROW EXECUTE FUNCTION draft_access_scope();
CREATE TRIGGER draft_access_before_receipt BEFORE UPDATE ON report
FOR EACH ROW EXECUTE FUNCTION draft_access_scope();

CREATE FUNCTION freeze_outbox_payload() RETURNS trigger
LANGUAGE plpgsql SET search_path = pg_catalog, icarus, pg_temp AS $$
BEGIN
    IF (NEW.tenant_id,NEW.id,NEW.created_at,NEW.event_type,NEW.payload_refs) IS DISTINCT FROM
       (OLD.tenant_id,OLD.id,OLD.created_at,OLD.event_type,OLD.payload_refs) THEN
        RAISE EXCEPTION 'Contenido de evento inmutable' USING ERRCODE='23514';
    END IF;
    RETURN NEW;
END;
$$;
CREATE TRIGGER outbox_payload BEFORE UPDATE ON outbox FOR EACH ROW EXECUTE FUNCTION freeze_outbox_payload();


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
$$;

CREATE TRIGGER lifecycle_status BEFORE INSERT OR UPDATE ON tenant FOR EACH ROW EXECUTE FUNCTION enforce_lifecycle('status', 'draft', '["active:suspended", "draft:active", "suspended:active"]');

CREATE TRIGGER lifecycle_status BEFORE INSERT OR UPDATE ON membership FOR EACH ROW EXECUTE FUNCTION enforce_lifecycle('status', 'invited', '["active:revoked", "invited:active"]');

CREATE TRIGGER lifecycle_status BEFORE INSERT OR UPDATE ON policy_version FOR EACH ROW EXECUTE FUNCTION enforce_lifecycle('status', 'draft', '["approved:retired", "draft:approved"]');

CREATE TRIGGER lifecycle_status BEFORE INSERT OR UPDATE ON taxonomy_version FOR EACH ROW EXECUTE FUNCTION enforce_lifecycle('status', 'draft', '["approved:retired", "draft:approved"]');

CREATE TRIGGER lifecycle_status BEFORE INSERT OR UPDATE ON report FOR EACH ROW EXECUTE FUNCTION enforce_lifecycle('status', 'draft', '["closed:triaged", "draft:received", "received:triaged", "triaged:closed"]');

CREATE TRIGGER lifecycle_status BEFORE INSERT OR UPDATE ON hazard_identification FOR EACH ROW EXECUTE FUNCTION enforce_lifecycle('status', 'proposed', '["proposed:confirmed", "proposed:dismissed"]');

CREATE TRIGGER lifecycle_status BEFORE INSERT OR UPDATE ON hazard FOR EACH ROW EXECUTE FUNCTION enforce_lifecycle('status', 'candidate', '["candidate:confirmed", "candidate:dismissed", "confirmed:archived"]');

CREATE TRIGGER lifecycle_status BEFORE INSERT OR UPDATE ON investigation FOR EACH ROW EXECUTE FUNCTION enforce_lifecycle('status', 'opened', '["closed:investigating", "investigating:review", "opened:investigating", "review:closed", "review:investigating"]');

CREATE TRIGGER lifecycle_status BEFORE INSERT OR UPDATE ON finding FOR EACH ROW EXECUTE FUNCTION enforce_lifecycle('status', 'draft', '["draft:confirmed", "draft:rejected"]');

CREATE TRIGGER lifecycle_status BEFORE INSERT OR UPDATE ON evidence FOR EACH ROW EXECUTE FUNCTION enforce_lifecycle('status', 'quarantined', '["quarantined:blocked", "quarantined:clean"]');

CREATE TRIGGER lifecycle_status BEFORE INSERT OR UPDATE ON risk_matrix_version FOR EACH ROW EXECUTE FUNCTION enforce_lifecycle('status', 'draft', '["active:retired", "draft:active"]');

CREATE TRIGGER lifecycle_status BEFORE INSERT OR UPDATE ON risk_assessment FOR EACH ROW EXECUTE FUNCTION enforce_lifecycle('status', 'pending', '["pending:approved", "pending:rejected"]');

CREATE TRIGGER lifecycle_status BEFORE INSERT OR UPDATE ON control FOR EACH ROW EXECUTE FUNCTION enforce_lifecycle('status', 'proposed', '["active:retired", "proposed:active"]');

CREATE TRIGGER lifecycle_status BEFORE INSERT OR UPDATE ON control_application FOR EACH ROW EXECUTE FUNCTION enforce_lifecycle('status', 'planned', '["applied:withdrawn", "planned:applied"]');

CREATE TRIGGER lifecycle_status BEFORE INSERT OR UPDATE ON action FOR EACH ROW EXECUTE FUNCTION enforce_lifecycle('status', 'assigned', '["assigned:in_progress", "closed:in_progress", "executed:closed", "executed:in_progress", "in_progress:executed"]');

CREATE TRIGGER lifecycle_status BEFORE INSERT OR UPDATE ON effectiveness_check FOR EACH ROW EXECUTE FUNCTION enforce_lifecycle('status', 'planned', '["planned:effective", "planned:inconclusive", "planned:ineffective"]');

CREATE TRIGGER lifecycle_status BEFORE INSERT OR UPDATE ON authority_notice FOR EACH ROW EXECUTE FUNCTION enforce_lifecycle('status', 'draft', '["draft:prepared", "filed:resolved", "prepared:filed"]');

CREATE TRIGGER lifecycle_status BEFORE INSERT OR UPDATE ON gap_item FOR EACH ROW EXECUTE FUNCTION enforce_lifecycle('status', 'unreviewed', '["open:reviewed", "unreviewed:open"]');

CREATE TRIGGER lifecycle_status BEFORE INSERT OR UPDATE ON implementation_milestone FOR EACH ROW EXECUTE FUNCTION enforce_lifecycle('status', 'planned', '["planned:reviewed", "reviewed:official"]');

CREATE TRIGGER lifecycle_status BEFORE INSERT OR UPDATE ON authority_observation FOR EACH ROW EXECUTE FUNCTION enforce_lifecycle('status', 'received', '["filed:resolved", "prepared:filed", "received:prepared"]');

CREATE TRIGGER lifecycle_status BEFORE INSERT OR UPDATE ON document_version FOR EACH ROW EXECUTE FUNCTION enforce_lifecycle('status', 'draft', '["draft:reviewed", "filed:official", "internal:filed", "internal:superseded", "official:superseded", "reviewed:internal"]');

CREATE TRIGGER lifecycle_status BEFORE INSERT OR UPDATE ON audit FOR EACH ROW EXECUTE FUNCTION enforce_lifecycle('status', 'planned', '["planned:running", "review:closed", "running:review"]');

CREATE TRIGGER lifecycle_status BEFORE INSERT OR UPDATE ON change_request FOR EACH ROW EXECUTE FUNCTION enforce_lifecycle('status', 'draft', '["approved:implemented", "draft:review", "implemented:reviewed", "review:approved"]');

CREATE TRIGGER lifecycle_status BEFORE INSERT OR UPDATE ON import_batch FOR EACH ROW EXECUTE FUNCTION enforce_lifecycle('status', 'staged', '["committed:reconciled", "previewed:committed", "staged:previewed"]');

CREATE TRIGGER lifecycle_status BEFORE INSERT OR UPDATE ON model_version FOR EACH ROW EXECUTE FUNCTION enforce_lifecycle('status', 'candidate', '["candidate:validated", "enabled:disabled", "validated:enabled"]');

CREATE TRIGGER lifecycle_status BEFORE INSERT OR UPDATE ON ai_run FOR EACH ROW EXECUTE FUNCTION enforce_lifecycle('status', 'queued', '["queued:running", "running:failed", "running:queued", "running:succeeded"]');

CREATE TRIGGER lifecycle_review_state BEFORE INSERT OR UPDATE ON ai_run FOR EACH ROW EXECUTE FUNCTION enforce_lifecycle('review_state', 'awaiting', '["awaiting:accepted", "awaiting:modified", "awaiting:rejected"]');

CREATE TRIGGER lifecycle_status BEFORE INSERT OR UPDATE ON outbox FOR EACH ROW EXECUTE FUNCTION enforce_lifecycle('status', 'queued', '["queued:running", "running:failed", "running:queued", "running:succeeded"]');

CREATE TRIGGER lifecycle_status BEFORE INSERT OR UPDATE ON job FOR EACH ROW EXECUTE FUNCTION enforce_lifecycle('status', 'queued', '["queued:running", "running:failed", "running:queued", "running:succeeded"]');

CREATE TRIGGER lifecycle_delivery_status BEFORE INSERT OR UPDATE ON notification FOR EACH ROW EXECUTE FUNCTION enforce_lifecycle('delivery_status', 'queued', '["queued:running", "running:failed", "running:queued", "running:succeeded"]');

CREATE TRIGGER lifecycle_status BEFORE INSERT OR UPDATE ON membership_invitation FOR EACH ROW EXECUTE FUNCTION enforce_lifecycle('status', 'pending', '["pending:accepted", "pending:declined", "pending:revoked"]');

COMMIT;

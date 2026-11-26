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

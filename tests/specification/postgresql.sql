-- Todos los datos de esta prueba son sintéticos.
BEGIN;
SET LOCAL search_path = icarus, pg_catalog;
SET LOCAL ROLE icarus_runtime;
SELECT set_config('icarus.tenant_id','00000000-0000-4000-8000-000000000001',true);
INSERT INTO tenant(id,legal_name,display_name,timezone,status)
VALUES ('00000000-0000-4000-8000-000000000001','Sintético A','Sintético A','UTC','draft');
INSERT INTO site(id,tenant_id,name,code,timezone,active)
VALUES ('00000000-0000-4000-8000-000000000011','00000000-0000-4000-8000-000000000001','Sintético A','SYN','UTC',true);
SELECT set_config('icarus.tenant_id','00000000-0000-4000-8000-000000000002',true);
INSERT INTO tenant(id,legal_name,display_name,timezone,status)
VALUES ('00000000-0000-4000-8000-000000000002','Sintético B','Sintético B','UTC','draft');
INSERT INTO site(id,tenant_id,name,code,timezone,active)
VALUES ('00000000-0000-4000-8000-000000000012','00000000-0000-4000-8000-000000000002','Sintético B','SYN','UTC',true);
DO $$
BEGIN
    IF (SELECT count(*) FROM site) <> 1 THEN
        RAISE EXCEPTION 'RLS: lectura cruzada';
    END IF;
    UPDATE site SET name='Indebido' WHERE id='00000000-0000-4000-8000-000000000011';
    IF FOUND THEN RAISE EXCEPTION 'RLS: actualización cruzada'; END IF;

    BEGIN
        INSERT INTO team(tenant_id,site_id,name,active)
        VALUES ('00000000-0000-4000-8000-000000000002','00000000-0000-4000-8000-000000000011','Sintético',true);
        RAISE EXCEPTION 'FK: referencia cruzada aceptada';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;
    BEGIN
        INSERT INTO site(tenant_id,name,code,timezone,active)
        VALUES ('00000000-0000-4000-8000-000000000001','Sintético','SYN2','UTC',true);
        RAISE EXCEPTION 'RLS: inserción cruzada aceptada';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
    BEGIN
        PERFORM id FROM reporter_identity;
        RAISE EXCEPTION 'Bóveda visible a runtime';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
    BEGIN
        PERFORM subject FROM user_ref;
        RAISE EXCEPTION 'Directorio global visible a runtime';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
    BEGIN
        DELETE FROM audit_event;
        RAISE EXCEPTION 'Bitácora permite borrado';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
    BEGIN
        UPDATE audit_event SET action='Indebido';
        RAISE EXCEPTION 'Bitácora permite edición';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
    PERFORM set_config('icarus.tenant_id','',true);
    IF EXISTS (SELECT FROM site) THEN RAISE EXCEPTION 'RLS no falla cerrado'; END IF;
    IF has_function_privilege(current_user,'icarus.resolve_invitation(uuid,text,uuid,text,boolean)','EXECUTE') OR
       has_function_privilege(current_user,'icarus.require_identified_identity()','EXECUTE') OR
       has_table_privilege(current_user,'icarus.capture_session','SELECT') THEN
        RAISE EXCEPTION 'Runtime tiene acceso al broker o función de custodia';
    END IF;
END;
$$;
RESET ROLE;
DO $$
BEGIN
    IF EXISTS (
        SELECT FROM pg_roles WHERE rolname IN ('icarus_runtime','icarus_vault','icarus_identity')
            AND (rolbypassrls OR rolsuper)
    ) THEN RAISE EXCEPTION 'Rol de servicio privilegiado'; END IF;
    IF EXISTS (
        SELECT FROM pg_tables WHERE schemaname='icarus' AND tableowner <> 'icarus_schema'
    ) THEN RAISE EXCEPTION 'Dueño de tabla incorrecto'; END IF;
    IF EXISTS (
        SELECT FROM pg_class c JOIN pg_namespace n ON c.relnamespace=n.oid
        WHERE n.nspname='icarus' AND c.relkind='r' AND (c.relname='tenant' OR EXISTS (
            SELECT FROM pg_attribute WHERE attrelid=c.oid AND attname='tenant_id' AND NOT attisdropped
        )) AND NOT (c.relrowsecurity AND c.relforcerowsecurity)
    ) THEN RAISE EXCEPTION 'Tabla privada sin RLS forzado'; END IF;
END;
$$;
-- Separar el directorio de identidad de las filas de operación.
SET LOCAL ROLE icarus_identity;
INSERT INTO user_ref(id,issuer,subject)
VALUES ('00000000-0000-4000-8000-000000000030','https://id.example.invalid','synthetic-subject'),
       ('00000000-0000-4000-8000-000000000031','https://id.example.invalid','synthetic-approver');
SET LOCAL ROLE icarus_runtime;
SELECT set_config('icarus.tenant_id','00000000-0000-4000-8000-000000000002',true);
DO $$
DECLARE
    tenant_uuid constant uuid := '00000000-0000-4000-8000-000000000002';
    member_uuid uuid;
    approver_uuid uuid;
    report_policy uuid;
    anonymous_uuid uuid;
    permission_uuid uuid;
    control_uuid uuid;
    second_control uuid;
    another_assessment uuid;
    evidence_uuid uuid;
    document_uuid uuid;
    revision_uuid uuid;
    policy_uuid uuid;
    method_uuid uuid;
    matrix_uuid uuid;
    matrix2_uuid uuid;
    cell_uuid uuid;
    taxonomy_uuid uuid;
    term_uuid uuid;
    hazard_uuid uuid;
    consequence_uuid uuid;
    assessment_uuid uuid;
    report_uuid uuid;
    role_uuid uuid;
    grant_uuid uuid;
    event_uuid uuid;
BEGIN
    INSERT INTO membership(tenant_id,user_id,invited_at,status)
    VALUES (tenant_uuid,'00000000-0000-4000-8000-000000000030',now(),'invited') RETURNING id INTO member_uuid;
    INSERT INTO membership(tenant_id,user_id,invited_at,status)
    VALUES (tenant_uuid,'00000000-0000-4000-8000-000000000031',now(),'invited') RETURNING id INTO approver_uuid;
    SET LOCAL ROLE icarus_invitation;
    INSERT INTO membership_invitation(tenant_id,membership_id,expected_user_id,digest,status,expires_at)
    VALUES (tenant_uuid,member_uuid,'00000000-0000-4000-8000-000000000030',repeat('a',64),'pending',now()+interval '1 day'),
           (tenant_uuid,approver_uuid,'00000000-0000-4000-8000-000000000031',repeat('b',64),'pending',now()+interval '1 day');
    PERFORM resolve_invitation(tenant_uuid,repeat('a',64),'00000000-0000-4000-8000-000000000030',repeat('1',64),true);
    PERFORM resolve_invitation(tenant_uuid,repeat('b',64),'00000000-0000-4000-8000-000000000031',repeat('2',64),true);
    SET LOCAL ROLE icarus_runtime;
    INSERT INTO evidence(tenant_id,blob_key,sha256,size_bytes,content_type,status,classification,origin,retention_class)
    VALUES (tenant_uuid,'synthetic/blob',repeat('0',64),10,'application/pdf','quarantined','internal','synthetic','sms')
    RETURNING id INTO evidence_uuid;
    SET LOCAL ROLE icarus_scanner;
    UPDATE evidence SET status='clean',version=version+1 WHERE id=evidence_uuid;
    SET LOCAL ROLE icarus_runtime;
    INSERT INTO document(tenant_id,category,title,owner_id,classification)
    VALUES (tenant_uuid,'manual','Sintético',member_uuid,'internal') RETURNING id INTO document_uuid;
    INSERT INTO document_version(tenant_id,document_id,revision,evidence_id,status)
    VALUES (tenant_uuid,document_uuid,1,evidence_uuid,'draft') RETURNING id INTO revision_uuid;
    UPDATE document_version SET status='reviewed',version=version+1 WHERE id=revision_uuid;
    UPDATE document_version SET status='internal',approved_at=now(),approved_by=approver_uuid,
        version=version+1 WHERE id=revision_uuid;
    INSERT INTO policy_version(tenant_id,kind,revision,status,document_id,rules)
    VALUES (tenant_uuid,'authority',1,'draft',revision_uuid,'{}') RETURNING id INTO policy_uuid;
    INSERT INTO policy_version(tenant_id,kind,revision,status,document_id,rules)
    VALUES (tenant_uuid,'reporting',1,'draft',revision_uuid,'{"modes":["confidential","anonymous","identified"]}')
    RETURNING id INTO report_policy;
    UPDATE policy_version SET status='approved', effective_from=now(), approved_at=now(),
        approved_by=approver_uuid, version=version+1 WHERE id IN (policy_uuid,report_policy);
    INSERT INTO risk_method(tenant_id,name)
    VALUES (tenant_uuid,'Sintético') RETURNING id INTO method_uuid;
    INSERT INTO risk_matrix_version(tenant_id,method_id,revision,status,authority_policy_id)
    VALUES (tenant_uuid,method_uuid,1,'draft',policy_uuid) RETURNING id INTO matrix_uuid;
    INSERT INTO risk_matrix_version(tenant_id,method_id,revision,status,authority_policy_id)
    VALUES (tenant_uuid,method_uuid,2,'draft',policy_uuid) RETURNING id INTO matrix2_uuid;
    INSERT INTO risk_probability(tenant_id,matrix_id,code,label,criterion,ordinal)
    VALUES (tenant_uuid,matrix_uuid,'P','Sintético','Sintético',1);
    INSERT INTO risk_severity(tenant_id,matrix_id,code,label,criterion,ordinal)
    VALUES (tenant_uuid,matrix_uuid,'S','Sintético','Sintético',1);
    BEGIN
        UPDATE risk_matrix_version SET status='active', version=version+1, approved_by=member_uuid, approval_id=evidence_uuid, effective_at=now()
          WHERE id=matrix_uuid;
        RAISE EXCEPTION 'Activación aceptó una matriz incompleta';
    EXCEPTION WHEN raise_exception THEN
        IF SQLERRM <> 'Matriz incompleta' THEN RAISE; END IF;
    END;
    INSERT INTO risk_cell(tenant_id,matrix_id,probability_code,severity_code,risk_index,tolerability,escalation_rule)
    VALUES (tenant_uuid,matrix_uuid,'P','S','X','Sintético','Criterio sintético') RETURNING id INTO cell_uuid;
    UPDATE risk_matrix_version SET status='active', version=version+1, approved_by=member_uuid, approval_id=evidence_uuid, effective_at=now()
      WHERE id=matrix_uuid;
    BEGIN
        UPDATE risk_cell SET risk_index='Indebido' WHERE id=cell_uuid;
        RAISE EXCEPTION 'Celda activa editable';
    EXCEPTION WHEN raise_exception THEN
        IF SQLERRM <> 'Escalas y celdas congeladas' THEN RAISE; END IF;
    END;
    INSERT INTO taxonomy_version(tenant_id,revision,status)
    VALUES (tenant_uuid,1,'draft') RETURNING id INTO taxonomy_uuid;
    INSERT INTO taxonomy_term(tenant_id,taxonomy_id,code,label,domain,source_ref)
    VALUES (tenant_uuid,taxonomy_uuid,'SYN','Sintético','synthetic','synthetic') RETURNING id INTO term_uuid;
    INSERT INTO hazard(tenant_id,code,title,description,taxonomy_term_id,status)
    VALUES (tenant_uuid,'SYN','Sintético','Sintético',term_uuid,'candidate') RETURNING id INTO hazard_uuid;
    INSERT INTO consequence(tenant_id,hazard_id,context,possible_outcome)
    VALUES (tenant_uuid,hazard_uuid,'Sintético','Sintético') RETURNING id INTO consequence_uuid;
    BEGIN
        INSERT INTO risk_assessment(tenant_id,consequence_id,matrix_id,kind,risk_cell_id,rationale,status,assessed_at,assessor_id)
        VALUES (tenant_uuid,consequence_uuid,matrix2_uuid,'initial',cell_uuid,'Sintético','pending',now(),member_uuid);
        RAISE EXCEPTION 'Se aceptó matriz inactiva';
    EXCEPTION WHEN raise_exception THEN
        IF SQLERRM <> 'RISK_POLICY_NOT_ACTIVE o estado inicial inválido' THEN RAISE; END IF;
    END;
    INSERT INTO risk_assessment(tenant_id,consequence_id,matrix_id,kind,risk_cell_id,rationale,status,assessed_at,assessor_id)
    VALUES (tenant_uuid,consequence_uuid,matrix_uuid,'initial',cell_uuid,'Sintético','pending',now(),member_uuid)
    RETURNING id INTO assessment_uuid;
    BEGIN
        UPDATE risk_assessment SET status='approved', version=version+1 WHERE id=assessment_uuid;
        RAISE EXCEPTION 'Aprobación sin decisión';
    EXCEPTION WHEN raise_exception THEN
        IF SQLERRM <> 'Registrar decisión antes de sellar evaluación' THEN RAISE; END IF;
    END;
    INSERT INTO role(tenant_id,code,label) VALUES (tenant_uuid,'synthetic','Sintético') RETURNING id INTO role_uuid;
    INSERT INTO authority_grant(tenant_id,member_id,role_id,valid_from)
    VALUES (tenant_uuid,approver_uuid,role_uuid,now()) RETURNING id INTO grant_uuid;
    INSERT INTO permission(tenant_id,code) VALUES (tenant_uuid,'accept') RETURNING id INTO permission_uuid;
    INSERT INTO role_permission(tenant_id,role_id,permission_id) VALUES (tenant_uuid,role_uuid,permission_uuid);
    INSERT INTO control(tenant_id,description,objective,kind,expected_effect,status)
    VALUES (tenant_uuid,'Contexto original','Sintético','test','Sintético','proposed') RETURNING id INTO control_uuid;
    INSERT INTO control(tenant_id,description,objective,kind,expected_effect,status)
    VALUES (tenant_uuid,'Control posterior','Sintético','test','Sintético','proposed') RETURNING id INTO second_control;
    INSERT INTO assessment_control(tenant_id,assessment_id,control_id,justification)
    VALUES (tenant_uuid,assessment_uuid,control_uuid,'Sintético');
    INSERT INTO assessment_evidence(tenant_id,assessment_id,evidence_id,purpose)
    VALUES (tenant_uuid,assessment_uuid,evidence_uuid,'synthetic');
    BEGIN
        INSERT INTO assessment_decision(tenant_id,assessment_id,decision,authority_policy_id,grant_id,approver_id,reason,decided_at)
        VALUES (tenant_uuid,assessment_uuid,'approve',policy_uuid,grant_uuid,member_uuid,'Sintético',now());
        RAISE EXCEPTION 'Autoaprobación admitida';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    INSERT INTO assessment_decision(tenant_id,assessment_id,decision,authority_policy_id,grant_id,approver_id,reason,decided_at)
    VALUES (tenant_uuid,assessment_uuid,'approve',policy_uuid,grant_uuid,approver_uuid,'Sintético',now());
    UPDATE risk_assessment SET status='approved', version=version+1 WHERE id=assessment_uuid;
    BEGIN
        UPDATE risk_assessment SET rationale='Indebido' WHERE id=assessment_uuid;
        RAISE EXCEPTION 'Evaluación aprobada mutable';
    EXCEPTION WHEN raise_exception THEN
        IF SQLERRM <> 'Decisión de riesgo inmutable' THEN RAISE; END IF;
    END;
    INSERT INTO outbox(tenant_id,event_type,payload_refs,attempts,next_attempt,status)
    VALUES (tenant_uuid,'SyntheticEvent','{}',0,now(),'queued') RETURNING id INTO event_uuid;
    BEGIN
        UPDATE outbox SET payload_refs='{"unexpected":true}' WHERE id=event_uuid;
        RAISE EXCEPTION 'Payload outbox alterable';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    BEGIN
        UPDATE outbox SET status='running',version=version+1 WHERE id=event_uuid;
        RAISE EXCEPTION 'Lease incompleto aceptado';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    UPDATE outbox SET status='running',lease_until=now()+interval '1 minute',
        lease_token=gen_random_uuid(),version=version+1 WHERE id=event_uuid;
    INSERT INTO consumer_receipt(tenant_id,event_id,consumer_code,completed_at)
    VALUES (tenant_uuid,event_uuid,'synthetic',now());
    BEGIN
        INSERT INTO consumer_receipt(tenant_id,event_id,consumer_code,completed_at)
        VALUES (tenant_uuid,event_uuid,'synthetic',now());
        RAISE EXCEPTION 'Acuse de consumidor duplicado';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;
    UPDATE outbox SET status='succeeded',lease_until=NULL,lease_token=NULL,version=version+1 WHERE id=event_uuid;
    SET CONSTRAINTS decision_atomic IMMEDIATE;
    BEGIN
        UPDATE assessment_control SET justification='Indebido' WHERE assessment_id=assessment_uuid;
        RAISE EXCEPTION 'Asociación sellada mutable';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    BEGIN
        DELETE FROM assessment_control WHERE assessment_id=assessment_uuid;
        RAISE EXCEPTION 'Asociación sellada eliminable';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
    BEGIN
        INSERT INTO assessment_evidence(tenant_id,assessment_id,evidence_id,purpose)
        VALUES (tenant_uuid,assessment_uuid,evidence_uuid,'late');
        RAISE EXCEPTION 'Evidencia añadida después del sello';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    BEGIN
        UPDATE assessment_decision SET reason='Indebido' WHERE assessment_id=assessment_uuid;
        RAISE EXCEPTION 'Decisión mutable';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
    UPDATE control SET description='Evolución independiente' WHERE id=control_uuid;
    IF (SELECT snapshot #>> '{controls,0,control,description}' FROM assessment_decision
        WHERE assessment_id=assessment_uuid) IS DISTINCT FROM 'Contexto original' THEN
        RAISE EXCEPTION 'El snapshot cambió con el control';
    END IF;
    BEGIN
        UPDATE document_version SET revision=2 WHERE id=revision_uuid;
        RAISE EXCEPTION 'Revisión publicada transferible';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    INSERT INTO risk_assessment(tenant_id,consequence_id,matrix_id,kind,previous_id,risk_cell_id,rationale,status,assessed_at,assessor_id)
    VALUES (tenant_uuid,consequence_uuid,matrix_uuid,'residual',assessment_uuid,cell_uuid,'Sintético','pending',now(),member_uuid)
    RETURNING id INTO another_assessment;
    INSERT INTO assessment_control(tenant_id,assessment_id,control_id,justification)
    VALUES (tenant_uuid,another_assessment,second_control,'Sintético');
    INSERT INTO report(tenant_id,folio,mode,status,date_precision,subject,narrative,policy_id)
    VALUES (tenant_uuid,'SYN-01','confidential','draft','unknown','Sintético','Contenido original',report_policy)
    RETURNING id INTO report_uuid;
    INSERT INTO report_evidence(tenant_id,report_id,evidence_id,purpose,visibility,is_original)
    VALUES (tenant_uuid,report_uuid,evidence_uuid,'synthetic','internal',true);
    SET LOCAL ROLE icarus_vault;
    INSERT INTO report_draft_access(tenant_id,report_id,member_id,expires_at)
    VALUES (tenant_uuid,report_uuid,member_uuid,now()+interval '15 minutes');
    SET LOCAL ROLE icarus_runtime;
    BEGIN
        UPDATE report SET status='received',version=version+1 WHERE id=report_uuid;
        RAISE EXCEPTION 'Selló expediente con relación de borrador';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    SET LOCAL ROLE icarus_vault;
    DELETE FROM report_draft_access WHERE report_id=report_uuid;
    SET LOCAL ROLE icarus_runtime;
    UPDATE report SET status='received',version=version+1 WHERE id=report_uuid;
    BEGIN
        UPDATE report SET status='draft',version=version+1 WHERE id=report_uuid;
        RAISE EXCEPTION 'Regreso ilegítimo a borrador';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    BEGIN
        UPDATE report SET mode='identified', narrative='Indebido' WHERE id=report_uuid;
        RAISE EXCEPTION 'Original de reporte mutable';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    BEGIN
        INSERT INTO report_evidence(tenant_id,report_id,evidence_id,purpose,visibility,is_original)
        VALUES (tenant_uuid,report_uuid,evidence_uuid,'late','internal',true);
        RAISE EXCEPTION 'Evidencia original añadida fuera de recepción';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    BEGIN
        UPDATE evidence SET sha256=repeat('1',64) WHERE id=evidence_uuid;
        RAISE EXCEPTION 'Original alterable mediante metadatos';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
    BEGIN
        DELETE FROM report WHERE id=report_uuid;
        RAISE EXCEPTION 'Original eliminable';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
    BEGIN
        ALTER TABLE report DISABLE TRIGGER report_original;
        RAISE EXCEPTION 'Protección desactivable';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
    UPDATE report SET status='triaged',version=version+1 WHERE id=report_uuid;
    UPDATE report SET status='closed',version=version+1 WHERE id=report_uuid;
    UPDATE report SET status='triaged',version=version+1 WHERE id=report_uuid;
    BEGIN
        UPDATE report SET narrative='Indebido' WHERE id=report_uuid;
        RAISE EXCEPTION 'Reapertura revirtió el sello';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    INSERT INTO report_event(tenant_id,report_id,author_id,event_type,reason,revision_payload)
    VALUES (tenant_uuid,report_uuid,member_uuid,'correction','Aclaración sintética','{"location_text":"Área sintética"}');
    IF NOT EXISTS (SELECT FROM report WHERE id=report_uuid AND narrative='Contenido original' AND status='triaged') THEN
        RAISE EXCEPTION 'Corrección legítima cambió original';
    END IF;
    INSERT INTO report(tenant_id,folio,mode,status,date_precision,subject,narrative,policy_id)
    VALUES (tenant_uuid,'SYN-02','anonymous','draft','unknown','Sintético','Contenido sintético',report_policy)
    RETURNING id INTO anonymous_uuid;
    UPDATE report SET status='received',received_at=now(),version=version+1 WHERE id=anonymous_uuid;
    SET LOCAL ROLE icarus_vault;
    BEGIN
        INSERT INTO reporter_identity(tenant_id,report_id,report_mode,ciphertext,key_ref,disclosure_policy_id,identity_source)
        VALUES (tenant_uuid,anonymous_uuid,'confidential',decode('00','hex'),'synthetic',report_policy,'declared');
        RAISE EXCEPTION 'Identidad asociada a reporte anónimo';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;
    INSERT INTO reporter_identity(tenant_id,report_id,report_mode,ciphertext,key_ref,disclosure_policy_id,identity_source)
    VALUES (tenant_uuid,report_uuid,'confidential',decode('00','hex'),'synthetic',report_policy,'declared');
    SET LOCAL ROLE icarus_runtime;
    BEGIN
        INSERT INTO report(tenant_id,folio,mode,status,date_precision,subject,narrative,policy_id)
        VALUES (tenant_uuid,'SYN-03','identified','draft','unknown','Sintético','Contenido sintético',report_policy)
        RETURNING id INTO anonymous_uuid;
        UPDATE report SET status='received',received_at=now(),version=version+1 WHERE id=anonymous_uuid;
        SET CONSTRAINTS report_identity_required IMMEDIATE;
        RAISE EXCEPTION 'Identificado sin identidad asociada';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
END;
$$;
SET CONSTRAINTS ALL IMMEDIATE;
\if :{?keep_fixture}
COMMIT;
\else
ROLLBACK;
\endif

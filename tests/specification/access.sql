-- Fixtures sintéticos. Se ejecuta sólo en el clúster desechable.
BEGIN;
SET LOCAL search_path = icarus, pg_catalog;
SELECT set_config('icarus.tenant_id','00000000-0000-4000-8000-000000000002',true);
SET LOCAL ROLE icarus_identity;
INSERT INTO user_ref(id,issuer,subject)
VALUES ('00000000-0000-4000-8000-000000000040','https://id.example.invalid','synthetic-invite'),
       ('00000000-0000-4000-8000-000000000041','https://id.example.invalid','synthetic-race'),
       ('00000000-0000-4000-8000-000000000042','https://id.example.invalid','synthetic-expired');
SET LOCAL ROLE icarus_runtime;
INSERT INTO membership(tenant_id,user_id,invited_at,status)
SELECT '00000000-0000-4000-8000-000000000002',u,now(),'invited'
FROM unnest(ARRAY['00000000-0000-4000-8000-000000000040','00000000-0000-4000-8000-000000000041',
                  '00000000-0000-4000-8000-000000000042']::uuid[]) AS u;
SET LOCAL ROLE icarus_invitation;
INSERT INTO membership_invitation(tenant_id,membership_id,expected_user_id,digest,status,created_at,expires_at)
SELECT m.tenant_id,m.id,m.user_id,repeat(right(m.user_id::text,1),64),'pending', now()-interval '2 days',
       CASE WHEN right(m.user_id::text,1)='2' THEN now()-interval '1 second' ELSE now()+interval '1 day' END
FROM membership m WHERE right(m.user_id::text,2) IN ('40','41','42');
DO $$
DECLARE
    t constant uuid := '00000000-0000-4000-8000-000000000002';
    u constant uuid := '00000000-0000-4000-8000-000000000040';
    r uuid;
BEGIN
    BEGIN
        PERFORM resolve_invitation(t,repeat('0',64),'00000000-0000-4000-8000-000000000041',repeat('a',64),true);
        RAISE EXCEPTION 'Aceptó identidad distinta';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    BEGIN
        PERFORM resolve_invitation(t,repeat('2',64),'00000000-0000-4000-8000-000000000042',repeat('a',64),true);
        RAISE EXCEPTION 'Aceptó invitación vencida';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    BEGIN
        PERFORM resolve_invitation('00000000-0000-4000-8000-000000000001',repeat('0',64),u,repeat('a',64),true);
        RAISE EXCEPTION 'Aceptó invitación intertenant';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    UPDATE membership_invitation SET status='revoked',resolved_at=now(),version=version+1 WHERE digest=repeat('0',64);
    BEGIN
        PERFORM resolve_invitation(t,repeat('0',64),u,repeat('a',64),true);
        RAISE EXCEPTION 'Aceptó invitación revocada';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    INSERT INTO membership_invitation(tenant_id,membership_id,expected_user_id,digest,status,expires_at)
    SELECT tenant_id,id,user_id,repeat('e',64),'pending',now()+interval '1 day' FROM membership WHERE user_id=u;
    r := resolve_invitation(t,repeat('e',64),u,repeat('a',64),true);
    IF resolve_invitation(t,repeat('e',64),u,repeat('a',64),true) IS DISTINCT FROM r THEN
        RAISE EXCEPTION 'Replay no idempotente';
    END IF;
    BEGIN
        PERFORM resolve_invitation(t,repeat('e',64),u,repeat('b',64),true);
        RAISE EXCEPTION 'Aceptó invitar dos veces';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
END;
$$;
SET LOCAL ROLE icarus_runtime;
SELECT set_config('icarus.test_report',(SELECT id::text FROM report WHERE folio='SYN-01'),true);
SELECT set_config('icarus.other_report',(SELECT id::text FROM report WHERE folio='SYN-02'),true);
SET LOCAL ROLE icarus_capture;
DO $$
DECLARE
    t constant uuid := '00000000-0000-4000-8000-000000000002';
    qr uuid;
    session_key uuid;
    scoped_qr uuid;
    r constant uuid := current_setting('icarus.test_report')::uuid;
BEGIN
    INSERT INTO capture_qr(tenant_id,label) VALUES(t,'QR sintético') RETURNING id INTO qr;
    INSERT INTO capture_credential(tenant_id,qr_id,digest,expires_at,use_limit,use_count)
    VALUES(t,qr,repeat('3',64),now()+interval '1 day',1,0);
    session_key := exchange_capture_credential(t,repeat('3',64),repeat('4',64),repeat('5',64),decode('00','hex'));
    IF exchange_capture_credential(t,repeat('3',64),repeat('4',64),repeat('9',64),decode('00','hex'))<>session_key THEN
        RAISE EXCEPTION 'Intercambio QR no idempotente';
    END IF;
    BEGIN
        PERFORM exchange_capture_credential(t,repeat('3',64),repeat('f',64),repeat('9',64),decode('00','hex'));
        RAISE EXCEPTION 'Cuota excedida';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    IF consume_capture_session(t,repeat('5',64),repeat('a',64),repeat('b',64),r,decode('00','hex'))<>r OR
       consume_capture_session(t,repeat('5',64),repeat('a',64),repeat('b',64),r,decode('00','hex'))<>r THEN
        RAISE EXCEPTION 'Consumo no idempotente';
    END IF;
    BEGIN
        PERFORM consume_capture_session(t,repeat('5',64),repeat('a',64),repeat('c',64),r,decode('00','hex'));
        RAISE EXCEPTION 'Aceptó replay con contenido incompatible';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    INSERT INTO report_access_token(tenant_id,report_id,digest,expires_at)
    VALUES(t,r,repeat('6',64),now()+interval '1 day');
    IF NOT tracking_matches(t,repeat('6',64),r) OR
       tracking_matches(t,repeat('6',64),current_setting('icarus.other_report')::uuid) OR
       tracking_matches(t,repeat('3',64),r) OR
       tracking_matches('00000000-0000-4000-8000-000000000001',repeat('6',64),r) THEN
        RAISE EXCEPTION 'Ámbito de seguimiento incorrecto';
    END IF;
    UPDATE capture_credential SET revoked_at=now(),version=version+1 WHERE digest=repeat('3',64);
    BEGIN
        PERFORM exchange_capture_credential(t,repeat('3',64),repeat('4',64),repeat('5',64),decode('00','hex'));
        RAISE EXCEPTION 'Credencial revocada utilizable';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    BEGIN
        PERFORM consume_capture_session(t,repeat('5',64),repeat('a',64),repeat('b',64),r,decode('00','hex'));
        RAISE EXCEPTION 'Sesión de generación revocada utilizable';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    INSERT INTO capture_credential(tenant_id,qr_id,digest,created_at,expires_at,revoked_at,use_count)
    VALUES(t,qr,repeat('7',64),now()-interval '2 days',now()-interval '1 day',NULL,0);
    BEGIN
        PERFORM exchange_capture_credential(t,repeat('7',64),repeat('4',64),repeat('5',64),decode('00','hex'));
        RAISE EXCEPTION 'Credencial vencida utilizable';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    IF rotate_capture_credential(t,qr,1,repeat('8',64),now()+interval '1 day',1) IS NULL THEN
        RAISE EXCEPTION 'Rotación sin resultado';
    END IF;
    BEGIN
        PERFORM rotate_capture_credential(t,qr,1,NULL,NULL,NULL);
        RAISE EXCEPTION 'Rotación aceptó versión obsoleta';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    INSERT INTO capture_qr(tenant_id,site_id,label)
    VALUES(t,'00000000-0000-4000-8000-000000000012','QR de base sintética') RETURNING id INTO scoped_qr;
    PERFORM rotate_capture_credential(t,scoped_qr,1,repeat('9',64),now()+interval '1 day',NULL);
    PERFORM exchange_capture_credential(t,repeat('9',64),repeat('d',64),repeat('d',64),decode('00','hex'));
    BEGIN
        PERFORM consume_capture_session(t,repeat('d',64),repeat('b',64),repeat('c',64),
            current_setting('icarus.other_report')::uuid,decode('00','hex'));
        SET CONSTRAINTS capture_report_scope IMMEDIATE;
        RAISE EXCEPTION 'Aceptó reporte fuera del ámbito de base';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    BEGIN
        PERFORM id FROM report;
        RAISE EXCEPTION 'Broker público accedió al directorio de reportes';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
END;
$$;
SET LOCAL ROLE icarus_runtime;
SELECT set_config('icarus.fixture_evidence',(SELECT id::text FROM evidence WHERE blob_key='synthetic/blob'),true);
SELECT set_config('icarus.fixture_member',(SELECT id::text FROM membership
    WHERE user_id='00000000-0000-4000-8000-000000000040'),true);
SET LOCAL ROLE icarus_upload;
DO $$
DECLARE
    t constant uuid := '00000000-0000-4000-8000-000000000002';
    reservation uuid;
    artifact constant uuid := current_setting('icarus.fixture_evidence')::uuid;
BEGIN
    INSERT INTO upload_reservation(tenant_id,member_id,blob_key,expected_sha256,expected_size,content_type,expires_at)
    VALUES(t,current_setting('icarus.fixture_member')::uuid,'synthetic/wrong',repeat('0',64),10,
           'application/pdf',now()+interval '5 minutes') RETURNING id INTO reservation;
    BEGIN
        UPDATE upload_reservation SET evidence_id=artifact,finalized_at=now(),version=version+1 WHERE id=reservation;
        RAISE EXCEPTION 'Reserva finalizada con otro objeto';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    INSERT INTO upload_reservation(tenant_id,member_id,blob_key,expected_sha256,expected_size,content_type,expires_at)
    VALUES(t,current_setting('icarus.fixture_member')::uuid,'synthetic/blob',repeat('0',64),10,
           'application/pdf',now()+interval '5 minutes') RETURNING id INTO reservation;
    UPDATE upload_reservation SET evidence_id=artifact,finalized_at=now(),version=version+1 WHERE id=reservation;
    BEGIN
        UPDATE upload_reservation SET expected_size=11 WHERE id=reservation;
        RAISE EXCEPTION 'Reserva permite cambio de contenido';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
END;
$$;
COMMIT;

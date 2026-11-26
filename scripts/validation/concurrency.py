"""Race tests against the disposable PostgreSQL cluster, with independent connections."""
import os
import subprocess
import time

TENANT = "00000000-0000-4000-8000-000000000002"

def transaction(role, sql):
    return (f"BEGIN; SET LOCAL ROLE icarus_{role}; SET LOCAL search_path=icarus,pg_catalog; "
            f"SET LOCAL statement_timeout='12s'; "
            f"SELECT set_config('icarus.tenant_id','{TENANT}',true); {sql}; COMMIT;")

def race(psql, label, role, first, second, expected_error=None):
    def start(name, sql):
        return subprocess.Popen([*psql, "-U", f"icarus_test_{role}", "-Atc", transaction(role, sql)],
                                env={**os.environ, "PGAPPNAME":name},
                                stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)

    def wait_for(name, event):
        deadline = time.monotonic()+5
        while time.monotonic() < deadline:
            observation = subprocess.run([*psql,"-Atc",
                f"SELECT EXISTS (SELECT FROM pg_stat_activity WHERE application_name='{name}' AND wait_event_type='{event}')"],
                capture_output=True,text=True,check=True)
            if observation.stdout.strip()=="t":
                return
            time.sleep(0.03)
        raise AssertionError(f"{label}: no se observó contención {name}/{event}")

    leader = start("icarus_race_first", f"{first}; SELECT pg_sleep(2)")
    follower = None
    try:
        wait_for("icarus_race_first","Timeout")
        follower = start("icarus_race_second", second)
        wait_for("icarus_race_second","Lock")
        prior, initial_error = leader.communicate(timeout=12)
        later, error = follower.communicate(timeout=12)
        if leader.returncode:
            raise AssertionError(f"{label}: primera sesión falló: {initial_error}")
        if expected_error is not None and (not follower.returncode or expected_error not in error):
            raise AssertionError(f"{label}: resultado inesperado de segunda sesión: {later} {error}")
        if expected_error is None and follower.returncode:
            raise AssertionError(f"{label}: replay falló: {error}")
        return prior, later
    finally:
        for process in (leader,follower):
            if process and process.poll() is None:
                process.kill()
                process.communicate()

def validate_races(psql, record):
    for role in ("runtime","capture","invitation"):
        subprocess.run([*psql,"-c",f"CREATE ROLE icarus_test_{role} LOGIN NOINHERIT NOBYPASSRLS; "
                                   f"GRANT icarus_{role} TO icarus_test_{role};"],
                       check=True,capture_output=True,text=True)
    def exchange(request_digit, digest_digit):
        return (f"SELECT exchange_capture_credential('{TENANT}', repeat('8',64),"
                f"repeat('{request_digit}',64),repeat('{digest_digit}',64),decode('00','hex'))")
    race(psql, "QR", "capture", exchange("a","c"), exchange("b","d"), "CAPTURE_CREDENTIAL_INVALID")
    record("Carrera de cuota QR", True, "Dos sesiones bloquearon la misma fila; sólo una consumió la cuota")

    result = subprocess.run([*psql,"-Atc",transaction("runtime","SELECT id FROM report WHERE folio='SYN-02'")],
                            capture_output=True,text=True,check=True)
    report_id = result.stdout.splitlines()[-2]
    def submit(digit):
        return (f"SELECT consume_capture_session('{TENANT}',repeat('c',64),repeat('a',64),"
                f"repeat('{digit}',64),'{report_id}',decode('00','hex'))")
    race(psql, "Captura", "capture", submit("a"), submit("b"), "IDEMPOTENCY_CONFLICT")
    record("Carrera de consumo individual", True, "Una sesión aceptó un reporte; segundo hash recibió conflicto")

    accept = (f"SELECT resolve_invitation('{TENANT}',repeat('1',64),'00000000-0000-4000-8000-000000000041',"
              "repeat('b',64),true)")
    prior, later = race(psql, "Invitación", "invitation", accept, accept)
    first_result = prior.splitlines()[-3]
    second_result = later.splitlines()[-2]
    if first_result != second_result:
        raise AssertionError("Las dos sesiones devolvieron distinta membresía")
    record("Carrera de invitación", True, "Dos sesiones, mismo principal y clave; una membresía y replay idempotente")

    prior = """
        INSERT INTO assessment_decision(tenant_id,assessment_id,decision,authority_policy_id,grant_id,approver_id,reason,decided_at)
        SELECT a.tenant_id,a.id,'approve',p.authority_policy_id,p.grant_id,p.approver_id,'Sintético',now()
        FROM risk_assessment a JOIN assessment_decision p ON (p.tenant_id,p.assessment_id)=(a.tenant_id,a.previous_id)
        WHERE a.kind='residual';
        UPDATE risk_assessment SET status='approved',version=version+1 WHERE kind='residual'
    """
    later = """
        INSERT INTO assessment_evidence(tenant_id,assessment_id,evidence_id,purpose)
        SELECT a.tenant_id,a.id,e.id,'race' FROM risk_assessment a CROSS JOIN evidence e WHERE a.kind='residual'
    """
    race(psql, "Evaluación", "runtime", prior, later, "Contexto de evaluación sellado")
    record("Carrera de sello de riesgo", True, "El alta de evidencia esperó y se rechazó tras el sello")

    prior = "UPDATE report SET status='closed',version=version+1 WHERE folio='SYN-01'"
    later = """
        DO $$ BEGIN
            UPDATE report SET status='closed',version=version+1 WHERE folio='SYN-01' AND version=5;
            IF FOUND THEN RAISE EXCEPTION 'Versión anterior aceptada'; END IF;
        END $$
    """
    race(psql, "Reporte", "runtime", prior, later)
    record("Carrera de transición de reporte", True, "La actualización optimista obsoleta afectó cero filas")

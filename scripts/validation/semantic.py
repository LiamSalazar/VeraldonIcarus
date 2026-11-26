"""Canonical traceability and executable schema semantics."""
from copy import deepcopy

from jsonschema import Draft202012Validator, FormatChecker

from catalogs import catalogs, ids
from contracts import DOCS, MACHINES, MODEL, api_contract, rows, write_json

INTERNAL = {
    ("taxonomy_version","approve"):"taxonomy_version_approve",
    ("membership","accept"):"acceptInvitation",
    ("membership_invitation","accept"):"acceptInvitation",
    ("membership_invitation","decline"):"declineInvitation",
    ("membership_invitation","revoke"):"revokeInvitation",
    ("risk_assessment","approve"):"decideAssessment",
    ("risk_assessment","reject"):"decideAssessment",
    ("evidence","clear"):"::scanner",
    ("evidence","block"):"::scanner",
    ("import_batch","preview"):"previewImport",
    ("import_batch","commit"):"commitImport",
    ("import_batch","reconcile"):"::importReconciliation",
    ("model_version","validate"):"::evaluateModel",
    **{("ai_run", action):"reviewIntelligence" for action in ("accept","modify","reject")},
    **{(resource, action):"::leaseJob"
       for resource in ("ai_run","job","outbox","notification")
       for action in ("claim","succeed","retry","fail")},
}
# ai_run has two different state machines, with disjoint command names.

NON_FUNCTIONAL = {
    "NFR-01":"INV-11","NFR-02":"INV-07","NFR-03":"INV-01","NFR-04":"INV-13",
    "NFR-05":"INV-13","NFR-06":"INV-11","NFR-07":"INV-13","NFR-08":"INV-12",
    "NFR-09":"INV-07","NFR-10":"INV-13","NFR-11":"INV-11","NFR-12":"INV-13",
    "NFR-13":"INV-07","NFR-14":"INV-12","NFR-15":"INV-03","NFR-16":"INV-12",
    "DX-01":"INV-01","DX-02":"INV-06","DX-03":"INV-03","DX-04":"INV-08",
    "DX-05":"INV-09","DX-06":"INV-12","DX-07":"INV-13",
}
QUALITY_PROCESSES = {
    "INV-01":"::tenantIsolation","INV-07":"::measureCapture","INV-03":"exchangeQr submitQr trackReport",
    "INV-06":"requestAssessment decideAssessment","INV-08":"action_complete action_close",
    "INV-09":"authority_notice_record_filing","INV-11":"::measureBackend ::auditAppend",
    "INV-12":"::reserveAiBudget","INV-13":"::restoreAndOperate ::publishExport",
}
FORBIDDEN = {"digest","ciphertext","key_ref","expected_user_id","encrypted_response",
             "resolution_key","payload_hash","request_key","encrypted_receipt"}

def index_operations(api):
    items = {}
    for path, methods in api["paths"].items():
        for method, operation in methods.items():
            key = operation["operationId"]
            if key in items:
                raise ValueError(f"ID OpenAPI duplicado: {key}")
            items[key] = {"operation":operation,"path":path,"method":method}
    return items

def semantic_catalog(api=None, *, cases=None):
    api = api if api is not None else api_contract()
    operations = index_operations(api)
    requirements, tests, _, _ = catalogs()
    permits = {permit for permit, _, _ in rows("domain/permisos.txt")}
    phases = {"F"+str(i).zfill(2) for i in range(20)}
    internal = {key:(module,permit,contract) for key,module,permit,contract in rows("api/procesos-internos.txt")}
    invariants = {}
    for key,severity,entities,related,mechanisms,phase,guarantee,criterion in rows("domain/invariantes.txt"):
        references = criterion.split(": ",1)[0].split()
        layers = mechanisms.split()
        if key in invariants or not set(entities.split()) <= MODEL.keys() or not set(related.split()) <= requirements.keys():
            raise ValueError(f"Invariante inconsistente: {key}")
        if not set(references) <= tests.keys() or phase not in phases or not set(layers)<={"database","domain","authorization","workflow","infrastructure","external"}:
            raise ValueError(f"Pruebas o mecanismos inconsistentes: {key}")
        invariants[key] = dict(severity=severity, entities=entities.split(), requirements=related.split(),
                               phase=phase, mechanisms=layers, justification=guarantee,
                               criterion=criterion, tests=references,
                               status="restricciones seleccionadas probadas localmente; integración futura"
                               if "database" in layers else "contrato especificado, ejecución futura")

    def action(key):
        if key.startswith("::"):
            module, permit, contract = internal[key[2:]]
            if permit not in permits or module not in {entity[0] for entity in MODEL.values()} or not contract:
                raise ValueError(f"Proceso interno inconsistente: {key}")
            return dict(process=key[2:],module=module,permission=permit)
        item = operations[key]
        op = item["operation"]
        entity, permit = op["x-entity"], op["x-permission"]
        if entity not in MODEL or permit not in permits:
            raise ValueError(f"Permiso o entidad inválida: {key}")
        return dict(operation=key,entity=entity,permission=permit,path=item["path"],method=item["method"])

    coverage = {}
    for numbers,case,inv,steps in cases if cases is not None else rows("api/casos.txt"):
        for key in ids("FR",numbers,3):
            if key in coverage:
                raise ValueError(f"Requisito repetido: {key}")
            coverage[key] = dict(case=case,invariants=inv.split(),actions=[action(step) for step in steps.split()],
                                 tests=requirements[key]["tests"])
    for key,inv in NON_FUNCTIONAL.items():
        coverage[key] = dict(case=requirements[key]["statement"],invariants=[inv],
                             actions=[action(step) for step in QUALITY_PROCESSES[inv].split()],
                             tests=requirements[key]["tests"])
    if coverage.keys()!=requirements.keys() or any(not item["actions"] or not set(item["invariants"])<=invariants.keys()
                                                  for item in coverage.values()):
        raise ValueError("La cobertura debe vincular todos los requisitos con acciones e invariantes")

    lifecycles = {}
    for entity, (_,_,fields,_) in MODEL.items():
        for field, machine in fields.items():
            if machine not in MACHINES:
                continue
            edges = MACHINES[machine]
            key = f"{entity}.{field}"
            lifecycles[key] = [
                dict(source=origin,command=command,target=target,permission=permit,
                     guard=guard,execution=action(INTERNAL.get((entity,command),f"{entity}_{command}")))
                for origin,command,target,permit,guard in edges
            ]
            for edge in lifecycles[key]:
                if edge["permission"]!=edge["execution"]["permission"]:
                    raise ValueError(f"Permiso incoherente en transición: {key}.{edge['command']}")
    return dict(requirements=coverage, invariants=invariants, lifecycles=lifecycles)

def semantic_tests(api):
    operations = index_operations(api)
    schema = operations["submitQr"]["operation"]["requestBody"]["content"]["application/json"]["schema"]
    validator = Draft202012Validator(schema,format_checker=FormatChecker())
    base = {"narrative":"Observación sintética","mode":"anonymous"}
    positive = [base, base | {"date_precision":"day","occurred_on":"2026-11-26"},
                base | {"date_precision":"month","occurred_month":"2026-11"},
                base | {"date_precision":"instant","occurred_at":"2026-11-26T12:00:00Z"},
                base | {"mode":"identified","identity":{"name":"Persona sintética"}}]
    negative = [base | {"narrative":"  "}, base | {"identity":{"name":"Persona sintética"}},
                base | {"occurred_on":"2026-11-26"}, base | {"date_precision":"day"},
                base | {"date_precision":"month","occurred_month":"2026-13"},
                base | {"date_precision":"unknown","occurred_at":"2026-11-26T12:00:00Z"},
                base | {"date_precision":"day","occurred_on":"2026-02-30"},
                base | {"mode":"identified"}, base | {"status":"received"}]
    if not all(validator.is_valid(x) for x in positive) or any(validator.is_valid(x) for x in negative):
        raise AssertionError("Validación semántica de capturas")
    for key, expected in {"submitQr":{"CaptureSession"},"exchangeQr":{"QrToken"},
                          "trackReport":{"TrackingToken"},"acceptInvitation":{"InviteToken","OIDC"},
                          "discloseReportIdentity":{"OIDC"}}.items():
        if set(operations[key]["operation"]["security"][0])!=expected:
            raise AssertionError(f"Credenciales incompatibles: {key}")
    for name, projection in api["components"]["schemas"].items():
        if FORBIDDEN & projection.get("properties",{}).keys():
            raise AssertionError(f"Proyección con campo prohibido: {name}")
    for key, item in operations.items():
        operation = item["operation"]
        if not operation["security"] or not operation["x-authorization"]["object"]:
            raise AssertionError(f"Operación sin ámbito: {key}")
        if item["method"]=="post" and key!="trackReport":
            if not operation["x-audit-event"] or not any(
                p["name"]=="Idempotency-Key" and p["required"] for p in operation["parameters"]
            ):
                raise AssertionError(f"Mutación sin idempotencia o auditoría: {key}")
    mutation = deepcopy(api)
    del mutation["paths"]["/policies"]["post"]
    try:
        semantic_catalog(mutation)
    except KeyError as error:
        if error.args != ("createPolicy",):
            raise
    else:
        raise AssertionError("La matriz no detectó política sin creación")
    return len(positive),len(negative)

if __name__ == "__main__":
    write_json(DOCS/"api/cobertura.json",semantic_catalog())

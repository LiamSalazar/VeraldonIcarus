"""Consolidate traceability and publish the local UX resources."""
import csv
import json
from collections import defaultdict

from contracts import DOCS, ROOT, rows, write_json

REGULATORY_URLS = {
    "S03":["https://www.diputados.gob.mx/LeyesBiblio/pdf/LAC.pdf"],
    "S05":["https://sidof.segob.gob.mx/notas/docFuente/5730774"],
    "S13":["https://www.dof.gob.mx/nota_detalle.php?codigo=5752569&fecha=20/03/2025"],
    "S19":["https://www.gob.mx/afac/acciones-y-programas/programa-de-seguridad-operacional-del-estado-mexicano-ssp",
           "https://sidof.segob.gob.mx/notas/docFuente/5730774"],
    "S10–11":["https://platiica.economia.gob.mx/normalizacion/nom-145-1-sct3-2001/",
              "https://platiica.economia.gob.mx/normalizacion/nom-145-2-sct3-2001/"],
}

NFR = [
    ("workflow","datos","job","F04","AC-35"),
    ("workflow","captura","report job","F17","AC-19"),
    ("identity","alta","tenant membership","F17","AC-17"),
    ("documents","regulatorio","evidence document_version","F04","AC-18"),
    ("documents","regulatorio","evidence","F04","AC-18"),
    ("auditlog","alta","audit_event","F05","AC-06"),
    ("documents","datos","generated_artifact","F10","AC-37"),
    ("usage","datos","usage_budget usage_cost","F17","AC-35"),
    ("reporting","captura","report","F17","AC-19 AC-23"),
    ("workflow","alta","job","F04","AC-18"),
    ("auditlog","alta","audit_event job","F04","AC-18"),
    ("usage","datos","usage_cost","F18","AC-20"),
    ("reporting","captura","report idempotency_key","F06","AC-22 AC-23 AC-24"),
    ("analytics","garantia","metric_value","F17","AC-34 AC-35"),
    ("reporting","captura","report_access_token","F06","AC-22 AC-25"),
    ("usage","datos","usage_cost usage_budget","F17","AC-35"),
]

def ids(prefix, numbers, width):
    return [f"{prefix}-{int(number):0{width}d}" for number in numbers.split()]

def catalogs():
    original = next((ROOT / "documentation").glob("*Trazabilidad.csv"))
    with original.open(encoding="utf-8-sig", newline="") as stream:
        baseline = list(csv.reader(stream))[1:]
    assignments = {int(num):(module,flow,entities) for num,module,flow,entities in rows("requirements/asignaciones.txt")}
    legacy = {}
    requirements = {}
    for key,priority,statement,phase,tests,note in baseline:
        if key.startswith("AC-"):
            legacy[key] = {"statement":statement,"legacy_assignment":phase,"status":"futura sin ejecución"}
            continue
        number = int(key.split("-")[1])
        if key.startswith("FR-"):
            module, flow, entities = assignments[number]
            assigned_phase, originals = "F"+phase, tests.split(", ") if tests else []
        else:
            module, flow, entities, assigned_phase, related = NFR[number-1]
            originals = related.split()
        requirements[key] = dict(statement=statement, priority=priority, phase=assigned_phase,
            legacy_phase=phase, legacy_note=note, tests=originals, module=module, flow=flow,
            entities=entities.split(), sources=[], dependencies=[], screens=[],
            status="especificado", implementation="futura")
    for key,phase,module,flow,entities,parents,statement in rows("requirements/derivados.txt"):
        requirements[key] = dict(statement=statement, priority="derivado", phase=phase,
            parents=parents.split(), tests=[], module=module, flow=flow, entities=entities.split(),
            sources=[], dependencies=[], screens=[], status="especificado", implementation="futura")
    for key,phase,related,statement in rows("testing/complementarias.txt"):
        legacy[key] = dict(phase=phase,statement=statement,status="futura sin ejecución")
        for item in related.split():
            requirements[item]["tests"].append(key)
    for key, test in legacy.items():
        test["requirements"] = [rid for rid, req in requirements.items() if key in req["tests"]]
        test["phases"] = sorted({requirements[rid]["phase"] for rid in test["requirements"]} |
            {test.pop("phase", "F18")})
    dependency_data = json.loads((DOCS / "roadmap/dependencias.json").read_text())
    for dependency in dependency_data:
        for req in dependency["requirements"]:
            requirements[req]["dependencies"].append(dependency["id"])
    regulatory = {}
    for key,src,clause,element,summary,frs,nfrs,evidence,external,old in rows("regulatory/numerales.txt"):
        refs = ids("FR",frs,3) + ids("NFR",nfrs,2)
        for req in refs:
            requirements[req]["sources"].append(key)
            if external not in requirements[req]["dependencies"]:
                requirements[req]["dependencies"].append(external)
        regulatory[key] = dict(source=src, source_urls=REGULATORY_URLS[src], clause=clause, sms_element=element, summary=summary,
            requirements=refs, evidence=evidence, applicability="sujeta a permiso, alcance y revisión documentada",
            version={"S05":"NOM-064-SCT3-2023 vigente desde 2024-12-15",
                     "S03":"LAC última reforma indicada 2025-11-14", "S19":"2025; índice oficial",
                     "S13":"Ley publicada 2025-03-20","S10–11":"NOM-145/1 y /2 vigentes según fichas"}[src],
            entities=sorted({entity for req in refs for entity in requirements[req]["entities"]}),
            tests=sorted({test for req in refs for test in requirements[req]["tests"]}),
            phases=sorted({requirements[req]["phase"] for req in refs}), dependency=external, legacy=old.split(),
            verification="referencia localizada; ejecución y aplicabilidad pendientes",
            observation=("Sólo se verificó el índice de la circular; aplicar EXT-03 antes de habilitar."
                         if src=="S19" else "Aplicabilidad por organización, verificada por personal competente."))
    screens = []
    for route,group,title,actor,goal,data,action,permit,mapping,exception in rows("design/pantallas.txt"):
        *numbers,flow = mapping.split()
        refs = ids("FR"," ".join(numbers),3)
        for req in refs:
            requirements[req]["screens"].append(route)
        screens.append(dict(route=route,group=group,title=title,actor=actor,goal=goal,data=data,
            action=action,permit=permit,requirements=refs,flow=flow,exception=exception,
            tests=sorted({test for req in refs for test in requirements[req]["tests"]}),
            states=["carga","vacío","error","sin permiso",exception]))
    for req in requirements.values():
        req["validation_condition"] = "Ejecutar criterios en fase propietaria; repetir puertas pertinentes en F18."
    return requirements, legacy, regulatory, screens

def generated_catalogs():
    requirements, tests, regulatory, screens = catalogs()
    tokens = json.loads((DOCS / "design/tokens.json").read_text())
    css = ":root {\n" + "".join(f"  --{group}-{key}: {value};\n"
                            for group, values in tokens.items() for key, value in values.items()) + "}\n"
    for relative,data in [("requirements/trazabilidad.json",requirements),("testing/aceptacion.json",tests),
                          ("regulatory/matriz.json",regulatory),("design/inventario.json",screens)]:
        write_json(DOCS / relative,data)
    proto = ROOT / "prototypes/ux"
    (proto / "screens.js").write_text("const SCREENS = " + json.dumps(
        sorted(screens, key=lambda screen: screen["group"]),ensure_ascii=False,indent=2) + ";\n")
    (proto / "tokens.css").write_text(css)

if __name__ == "__main__":
    generated_catalogs()

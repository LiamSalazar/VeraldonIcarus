"""Validate controlled design artifacts and emit machine-readable evidence."""
import argparse
import csv
import hashlib
import json
from pathlib import Path
import re
import subprocess
import tempfile
from xml.etree import ElementTree
from zipfile import ZipFile

from openapi_spec_validator import validate

from catalogs import catalogs
from concurrency import validate_races
from semantic import semantic_catalog, semantic_tests
from contracts import DOCS, GLOBAL, MACHINES, MODEL, ROOT, SQL_TYPES
from contracts import api_contract, rows, sql_contract, write_json

RESULTS = []

def check(name, condition, evidence):
    RESULTS.append({"check":name, "status":"pass" if condition else "fail", "evidence":str(evidence)})

def read(path):
    return json.loads((DOCS / path).read_text())

def expand(prefix, count, width, start=1):
    return {f"{prefix}{n:0{width}d}" for n in range(start, start+count)}

def command(*parts):
    return subprocess.run(parts, cwd=ROOT, check=True, capture_output=True, text=True)

def validate_sources():
    manifest = read("research/manifiesto.json")
    check("Cinco fuentes rectoras", len(manifest)==5 and len({r["path"] for r in manifest})==5, "manifiesto.json")
    master = ""
    plan = ""
    for row in manifest:
        key = row["path"]
        path = ROOT / key
        check("SHA-256 " + path.suffix, path.is_file() and hashlib.sha256(path.read_bytes()).hexdigest()==row["sha256"], key)
        if path.suffix == ".pdf":
            pages = int(re.search(r"(?m)^Pages:\s+(\d+)", command("pdfinfo",str(path)).stdout)[1])
            extracted = command("pdftotext","-layout",str(path),"-").stdout
            check("Extracción PDF completa", sum(bool(page.strip()) for page in extracted.split("\f"))==pages, f"{key}, {pages} páginas")
            if "Maestra" in key:
                master = extracted
        if path.suffix == ".docx":
            with ZipFile(path) as archive:
                ns = {"w":"http://schemas.openxmlformats.org/wordprocessingml/2006/main"}
                root = ElementTree.fromstring(archive.read("word/document.xml"))
                plan = "\n".join("".join(t.text or "" for t in p.findall(".//w:t",ns))
                                 for p in root.findall(".//w:p",ns))
                check("DOCX íntegro", archive.testzip() is None and bool(plan), key)
    plan_phases = re.findall(r"(?m)^Fase (\d\d)\. (.+)$",plan)
    phases = read("roadmap/fases.json")
    check("20 fases cotejadas con DOCX", [(p["id"][1:],p["title"]) for p in phases]==plan_phases and
          {p["id"] for p in phases}==expand("F",20,2,0), "fases.json")
    csvfile = next((ROOT / "documentation").glob("*.csv"))
    with csvfile.open(encoding="utf-8-sig",newline="") as stream:
        baseline = list(csv.reader(stream))[1:]
    check("Identificadores CSV sin duplicado", len(baseline)==114 and len({r[0] for r in baseline})==114, csvfile.name)
    starts = {"FR":("ID       Prioridad","7.1 Reglas"),"NFR":("NFR-01","17.1 Operación"),"AC":("AC-01","18.2 Puertas")}
    for prefix,(start,end) in starts.items():
        left = master.index(start, master.index("17. Requisitos") if prefix!="FR" else 0)
        section = master[left:master.index(end,left)]
        section = re.sub(r"(?m)^.*(?:Documento controlado|VERALDON / ICARUS|Prioridad +Requisito|Objetivo de producto / aceptación|Prueba de aceptación).*$","",section)
        prefix_ids = re.findall(rf"\b{prefix}-\d{{2,3}}\b", section)
        statements = re.sub(r"\b(?:FR|NFR|AC)-\d{2,3}\s+(?:P[012]\s+)?"," ",section)
        statements = re.sub(r"multi-\s+tenant","multi-tenant",statements)
        expected = {row[0]:row[2] for row in baseline if row[0].startswith(prefix+"-")}
        mismatch = [rid for rid,statement in expected.items() if " ".join(statement.split()) not in " ".join(statements.split())]
        check("Cotejo PDF/CSV " + prefix, not mismatch and sorted(prefix_ids)==sorted(expected),
              mismatch or f"{len(expected)} textos e identificadores")

def validate_design():
    req, tests, regulatory, screens = catalogs()
    phases = {p["id"] for p in read("roadmap/fases.json")}
    external = {dep["id"] for dep in read("roadmap/dependencias.json")}
    permits = {permit for permit, _, _ in rows("domain/permisos.txt")}
    modules = {module for module, _, _, _ in MODEL.values()}
    for name, artifact, expected in [
        ("requisitos","requirements/trazabilidad.json",req), ("pruebas","testing/aceptacion.json",tests),
        ("regulación","regulatory/matriz.json",regulatory), ("UX","design/inventario.json",screens)]:
        check(f"Derivado consistente {name}", read(artifact)==expected, artifact)
    check("60 FR originales", {key for key in req if key.startswith("FR-")}==expand("FR-",60,3), "trazabilidad.json")
    check("16 NFR originales", {key for key in req if key.startswith("NFR-")}==expand("NFR-",16,2), "trazabilidad.json")
    check("38 AC originales", {key for key in tests if key.startswith("AC-")}==expand("AC-",38,2), "aceptacion.json")
    check("Doce elementos, cuatro componentes",
          {item["sms_element"] for item in regulatory.values()} ==
          {f"{component}.{i}" for component,count in [(1,5),(2,2),(3,3),(4,2)] for i in range(1,count+1)},
          "matriz.json")
    check("Referencias regulatorias resolubles", all(
        row["source_urls"] and all(url.startswith("https://") for url in row["source_urls"])
        and row["dependency"] in external and set(row["tests"])<=tests.keys() and set(row["entities"])<=MODEL.keys()
        for row in regulatory.values()), f"{len(regulatory)} obligaciones y referencias")
    check("18 filas REG conservadas", {key for item in regulatory.values() for key in item["legacy"]}==expand("REG-",18,2), "matriz.json")
    check("Dependencias verificables", all(set(dep["requirements"])<=req.keys() and dep["gate"] and dep["owner"]
                                           for dep in read("roadmap/dependencias.json")), "dependencias.json")
    missing = [key for key,row in req.items() if not (
        row["module"] in modules and row["phase"] in phases and set(row["entities"])<=MODEL.keys()
        and bool(row["tests"]) and set(row["tests"])<=tests.keys() and set(row["sources"])<=regulatory.keys()
        and set(row["dependencies"])<=external and set(row.get("parents",[]))<=req.keys() and row["validation_condition"])]
    check("Trazabilidad requisitos y entidades", not missing, missing or f"{len(req)} requisitos")
    orphan = [key for key,test in tests.items() if not (test["requirements"] and test["statement"]
              and set(test["phases"])<=phases and test["status"]=="futura sin ejecución")]
    check("Criterios futuros vinculados", not orphan, orphan or f"{len(tests)} pruebas")
    check("Modelo único y tipado", len(MODEL)==len(rows("domain/modelo.txt")) and all(
        len(fields)==len(set(fields)) and all(
            typ.rstrip("?") in SQL_TYPES or typ.rstrip("?") in MACHINES or
            typ.startswith("@") and typ[1:].rstrip("?") in MODEL and (name not in GLOBAL or typ[1:].rstrip("?") in GLOBAL)
            for typ in fields.values()) and all(set(unique.split("+")) <= fields.keys() | {"id"} for unique in uniques)
        for name,(_,_,fields,uniques) in MODEL.items()), f"{len(MODEL)} tablas")
    check("Permisos únicos y con alcance", len(permits)==len(rows("domain/permisos.txt")) and
          all(roles and scope for _,roles,scope in rows("domain/permisos.txt")), "permisos.txt")
    for name, edges in MACHINES.items():
        reachable = {edges[0][0]}
        for _ in edges:
            reachable |= {target for origin,_,target,_,_ in edges if origin in reachable}
        all_states = {state for source,_,target,_,_ in edges for state in (source,target)}
        check(f"Máquina {name}", all_states==reachable and len({(a,b) for a,b,*_ in edges})==len(edges)
              and all(permission in permits and guard and origin!=target for origin,_,target,permission,guard in edges),
              f"{len(all_states)} estados, {len(edges)} transiciones")
    check("Permisos y flujos UX", len({s["route"] for s in screens})==len(screens) and len(screens)>=32
          and {s["flow"] for s in screens}=={r["flow"] for r in req.values()}
          and all(item["screens"] for key,item in req.items() if key.startswith("FR-"))
          and all(s["permit"] in permits and s["tests"] and {"carga","vacío","error","sin permiso"}<=set(s["states"])
                  for s in screens), f"{len(screens)} rutas")
    tokens = read("design/tokens.json")
    check("Tokens completos", all(re.fullmatch(r"#[0-9a-fA-F]{6}",c) for c in tokens["color"].values())
          and set(tokens)=={"color","spacing","radius","font","breakpoint","shadow","grid"}, "tokens.json")
    def luminance(c):
        n = [int(c[i:i+2],16)/255 for i in (1,3,5)]
        linear = [v/12.92 if v<=0.04045 else ((v+0.055)/1.055)**2.4 for v in n]
        return sum(a*b for a,b in zip(linear,(0.2126,0.7152,0.0722)))
    for fg,bg in [("ink","canvas"),("ink","surface"),("nav-text","nav"),("surface","accent"),
                  ("muted","surface"),("warning","surface")]:
        values = sorted(luminance(tokens["color"][color]) for color in (fg,bg))
        ratio = (values[1]+0.05)/(values[0]+0.05)
        check(f"Contraste {fg}/{bg}", ratio>=4.5, f"{ratio:.2f}:1")
    adr = (DOCS / "architecture/adr/decisiones.md").read_text()
    check("Ocho ADR originales y dos ampliaciones", set(re.findall(r"ADR-\d{2}",adr))==expand("ADR-",10,2), "decisiones.md")
    api = read("api/openapi.json")
    validate(api)
    check("OpenAPI 3.1 y referencias", api==api_contract() and api["servers"]==[{"url":"/api/v1"}]
          and all(op["x-entity"] in MODEL and op["x-permission"] in permits
                  for path in api["paths"].values() for op in path.values()), f"{sum(map(len,api['paths'].values()))} operaciones")
    semantics = semantic_catalog(api)
    check("Cobertura semántica reproducible", semantics==read("api/cobertura.json"),
          f"{len(semantics['requirements'])} requisitos, {len(semantics['invariants'])} invariantes, "
          f"{sum(map(len, semantics['lifecycles'].values()))} asociaciones de transición")
    positive,negative = semantic_tests(api)
    check("Semántica de OpenAPI y mutación controlada", True,
          f"{positive} solicitudes válidas, {negative} inválidas, ACL, secretos, idempotencia y ausencia de creación de políticas detectada")
    schema_sql = (DOCS / "architecture/database/reference.sql").read_text()
    check("SQL reproducible", schema_sql==sql_contract(), f"Aislamiento de {len(MODEL)-len(GLOBAL)} tablas privadas y tenant")
    prototype = ROOT / "prototypes/ux"
    for js in prototype.glob("*.js"):
        command("node","--check",str(js))
    check("JavaScript y fixtures explícitos", "Datos sintéticos" in (prototype / "index.html").read_text()
          and "Fixture sintético" in json.dumps(api,ensure_ascii=False), "Prototipo y OpenAPI")
    checked = [p for path in (DOCS,prototype,ROOT/"scripts",ROOT/"tests") for p in path.rglob("*") if p.suffix in {".txt",".json",".md",".js",".html",".sql"}]
    pattern = re.compile(r"-----BEGIN .{0,30}PRIVATE KEY-----|\bsk-[A-Za-z0-9_\-]{24,}|\b(?:AKIA|ASIA)[A-Z0-9]{16}\b")
    flagged = [str(p.relative_to(ROOT)) for p in checked if pattern.search(p.read_text()) or
               re.search(r"\b(?:TODO|FIXME)\b\s*:",p.read_text())]
    check("Escaneo de secretos y pendientes críticos", not flagged, flagged or f"{len(checked)} archivos")
    outputs = {DOCS/"audits/validacion.md", DOCS/"audits/validacion.json"}
    for path in [ROOT/"README.md", *sorted(DOCS.rglob("*.md"))]:
        if path in outputs:
            continue
        missing = []
        for link in re.findall(r"\]\(([^)]+)\)",path.read_text()):
            if (not re.match(r"(?:https?:|#)",link) and not (path.parent / link.split("#")[0]).exists() and
                    (path.parent / link.split("#")[0]).resolve() not in outputs):
                missing.append(link)
        check("Referencias locales", not missing, missing or str(path.relative_to(ROOT)))

def validate_postgres():
    bindir = Path(command("pg_config","--bindir").stdout.strip())
    with tempfile.TemporaryDirectory(prefix="icarus-pg-") as work:
        db = Path(work) / "db"
        log = Path(work) / "postgres.log"
        pg_ctl = str(bindir / "pg_ctl")
        command(str(bindir / "initdb"),"-D",str(db),"-A","trust","--no-locale","-E","UTF8")
        command(pg_ctl,"-D",str(db),"-l",str(log),"-o",f"-k {work} -c listen_addresses=''","-w","start")
        try:
            psql = [str(bindir / "psql"),"-X","-h",work,"-p","5432","-v","ON_ERROR_STOP=1","-d","postgres"]
            command(*psql,"-f",str(DOCS / "architecture/database/reference.sql"))
            check("PostgreSQL DDL ejecutado", True, command(*psql,"-Atc","SHOW server_version").stdout.strip())
            command(*psql,"-v","keep_fixture=1","-f",str(ROOT / "tests/specification/postgresql.sql"))
            check("PostgreSQL invariantes ejecutadas", True, "tests/specification/postgresql.sql")
            command(*psql,"-f",str(ROOT / "tests/specification/access.sql"))
            check("PostgreSQL credenciales, invitaciones y ámbito", True, "tests/specification/access.sql")
            validate_races(psql,check)
        finally:
            command(pg_ctl,"-D",str(db),"-m","fast","-w","stop")

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--without-postgres",action="store_true",help="Omitir ensayo SQL y explicitarlo")
    parser.add_argument("--with-browser",action="store_true",help="Ejecutar ensayo de prototipo con Firefox y Node 22")
    args = parser.parse_args()
    for step in [validate_sources, validate_design] + ([] if args.without_postgres else [validate_postgres]):
        try:
            step()
        except Exception as error:
            check(step.__name__,False,getattr(error,"stderr",None) or str(error))
    if args.with_browser:
        try:
            outcome = command("node","tests/specification/prototipo.mjs")
            check("Navegador Firefox",True,outcome.stdout.strip())
        except (OSError, subprocess.CalledProcessError) as error:
            check("Navegador Firefox",False,getattr(error,"stderr",None) or str(error))
    if not args.with_browser:
        RESULTS.append({"check":"Navegador y UX","status":"deferred","evidence":"Decisión de producto backend-first"})
    if args.without_postgres:
        RESULTS.append({"check":"PostgreSQL","status":"skip","evidence":"Omitido por opción explícita"})
    counts = {status:sum(row["status"]==status for row in RESULTS) for status in ("pass","fail","skip","deferred")}
    directory = DOCS / "audits"
    write_json(directory / "validacion.json", {"counts":counts,"results":RESULTS})
    report = [f"# Validación del Bloque I\n\n{counts['pass']} aprobadas, {counts['fail']} fallidas, "
              f"{counts['skip']} omitidas, {counts['deferred']} diferidas. Pruebas de diseño\n\n| Comprobación | Estado | Evidencia |\n|---|---|---|\n"]
    for row in RESULTS:
        evidence = row["evidence"].replace("|","\\|").replace("\n"," ")
        report.append(f"| {row['check']} | {row['status']} | {evidence} |\n")
    (directory / "validacion.md").write_text("".join(report))
    print(f"Bloque I: {counts}")
    for row in RESULTS:
        if row["status"]=="fail":
            print(f"{row['check']}: {row['evidence']}")
    return bool(counts["fail"])

if __name__ == "__main__":
    raise SystemExit(main())

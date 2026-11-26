"use strict";

const main = document.querySelector("main");
const nav = document.querySelector("nav");
const navigation = document.querySelector("#navigation");
const wire = document.querySelector("#wire");
const compact = matchMedia("(max-width: 760px)");
const report = { narrative: "", location: "", date: "", attachment: "", mode: "confidencial" };
let received = false;
let reviewing = false;

function add(parent, tag, content) {
  const element = document.createElement(tag);
  if (content) element.textContent = content;
  parent.append(element);
  return element;
}

function link(parent, route, label) {
  const element = add(parent, "a", label);
  element.href = "#" + route;
  return element;
}

function button(parent, label, action) {
  const element = add(parent, "button", label);
  element.type = "button";
  element.className = "primary";
  element.addEventListener("click", action);
  return element;
}

function field(parent, key, label, tag, required) {
  const caption = add(parent, "label", label);
  const element = add(parent, tag);
  caption.htmlFor = element.id = key;
  element.required = required;
  element.maxLength = 2000;
  return element;
}

let lastGroup;
for (const screen of SCREENS) {
  if (screen.group !== lastGroup) add(nav, "h2", screen.group);
  link(nav, screen.route, screen.title);
  lastGroup = screen.group;
}

function capture(card) {
  add(card, "h2", reviewing ? "Revisar antes de enviar" : "Describe la observación");
  if (reviewing) {
    add(card, "p", report.narrative);
    add(card, "p", "Ubicación · " + (report.location || "Sin ubicación indicada"));
    add(card, "p", "Fecha · " + (report.date || "Desconocida"));
    add(card, "p", "Privacidad · " + report.mode);
    add(card, "p", report.attachment ? "Adjunto local · " + report.attachment : "Sin adjuntos");
    button(card, "Confirmar envío de ejemplo", () => {
      received = true;
      reviewing = false;
      report.narrative = report.location = report.date = report.attachment = "";
      location.hash = "seguimiento";
    });
    add(card, "p");
    button(card, "Volver a editar", () => {
      reviewing = false;
      render();
    });
    return;
  }
  const form = add(card, "form");
  const narrative = field(form, "narrative", "¿Qué observaste?", "textarea", true);
  const locationField = field(form, "location", "Ubicación (opcional)", "input", false);
  const date = field(form, "report-date", "Fecha (si la conoces)", "input", false);
  date.type = "date";
  date.value = report.date;
  const mode = field(form, "mode", "Privacidad de la identidad", "select", true);
  for (const option of ["confidencial", "identificado"]) add(mode, "option", option);
  const attachment = field(form, "attachment", "Evidencia de ejemplo (opcional)", "input", false);
  attachment.type = "file";
  attachment.accept = "image/jpeg,image/png,application/pdf";
  const attachmentStatus = add(form, "p", report.attachment || "Adjunta sólo un archivo de ejemplo. El prototipo muestra su nombre.");
  attachmentStatus.setAttribute("role", "status");
  attachment.addEventListener("change", () => {
    report.attachment = attachment.files[0]?.name || "";
    attachmentStatus.textContent = report.attachment || "Sin archivo seleccionado.";
  });
  narrative.value = report.narrative;
  locationField.value = report.location;
  mode.value = report.mode;
  add(form, "p", "Usa una descripción ficticia. El borrador de esta sesión vive en memoria.");
  form.addEventListener("input", () => {
    report.narrative = narrative.value;
    report.location = locationField.value;
    report.mode = mode.value;
    report.date = date.value;
  });
  const submit = add(form, "button", "Revisar reporte");
  submit.className = "primary";
  form.addEventListener("submit", event => {
    event.preventDefault();
    narrative.setCustomValidity(report.narrative.trim() ? "" : "Describe lo que observaste.");
    if (!form.reportValidity()) return;
    reviewing = true;
    render();
    main.focus();
  });
  narrative.addEventListener("input", () => narrative.setCustomValidity(""));
}

const next = {
  acceso: ["alta", "bandeja", "reportar"], alta: ["configuracion", "faltantes"],
  configuracion: ["reportar", "matriz"], bandeja: ["peligros", "observaciones", "mitigaciones"],
  peligros: ["investigacion", "evaluacion"], investigacion: ["evaluacion", "biblioteca"],
  evaluacion: ["matriz", "historial"], matriz: ["evaluacion", "historial"],
  historial: ["controles", "eficacia"], controles: ["mitigaciones", "eficacia"],
  mitigaciones: ["eficacia", "historial"], eficacia: ["historial", "mitigaciones"],
  implementacion: ["faltantes", "observaciones", "expedientes"],
  faltantes: ["implementacion", "biblioteca"], biblioteca: ["comparacion", "expedientes"],
  observaciones: ["expedientes", "notificaciones"], expedientes: ["exportaciones", "observaciones"],
  direccion: ["indicadores", "historial", "junta"]
};

function badge(parent, text) {
  add(parent, "span", text).className = "badge";
}

function table(parent, headings, records) {
  const region = add(parent, "div");
  region.className = "table-region";
  const tableElement = add(region, "table");
  const header = add(add(tableElement, "thead"), "tr");
  for (const text of headings) add(header, "th", text).scope = "col";
  const body = add(tableElement, "tbody");
  for (const record of records) {
    const row = add(body, "tr");
    for (const text of record) add(row, "td", text);
  }
}

function workbench(card, screen) {
  const route = screen.route;
  if (route === "bandeja") {
    add(card, "h2", "Tu bandeja");
    badge(card, "Asignadas a mí");
    badge(card, "Pendientes de revisión");
    table(card, ["Expediente", "Siguiente acción", "Vencimiento"], [
      ["Sin expedientes asignados", "Disponible al recibir el primer reporte", "Sin plazo confirmado"]
    ]);
    link(card, "reportar", "Recorrer la captura de ejemplo");
    return;
  }
  if (route === "direccion" || route === "indicadores") {
    add(card, "h2", route === "direccion" ? "Desempeño y decisiones" : "Cobertura del período");
    table(card, ["Indicador", "Resultado", "Fuente"], [
      ["Reportes recibidos", "Sin observaciones", "Registro interno"],
      ["Tasa de recurrencia", "Denominador no disponible", "Exposición por actividad"],
      ["Eficacia de controles", "Sin verificaciones", "Controles y mitigaciones"]
    ]);
    link(card, "historial", "Revisar historial de riesgo");
    return;
  }
  if (route === "evaluacion" || route === "matriz" || route === "historial") {
    add(card, "h2", route === "matriz" ? "Escalas y celdas" : "Consecuencia y metodología");
    badge(card, "Configuración pendiente");
    table(card, ["Etapa", "Metodología", "Decisión"], [
      ["Inicial", "Sin versión activa", "Pendiente"],
      ["Residual", "Depende de evaluación inicial", "Sin evaluación"]
    ]);
    add(card, "p", "La decisión requiere una metodología activa y un otorgamiento vigente.");
    link(card, route === "matriz" ? "configuracion" : "matriz", "Revisar configuración requerida");
    return;
  }
  if (route === "implementacion" || route === "faltantes" || route === "observaciones") {
    add(card, "h2", "Revisión y constancias");
    const rows = route === "implementacion"
      ? ["I · Manual y plan", "II · Gestión reactiva", "III · Identificación proactiva", "IV · Garantía y mejora"]
      : route === "faltantes" ? ["Política y objetivos", "Gestión de riesgos", "Garantía", "Promoción"] : ["Sin observaciones registradas"];
    table(card, ["Expediente", "Revisión interna", "Constancia oficial"],
          rows.map(label => [label, "Pendiente de revisión", "Sin constancia registrada"]));
    if (route === "implementacion") link(card, "faltantes", "Revisar análisis de faltantes");
    return;
  }
  const listing = ["peligros", "controles", "mitigaciones", "biblioteca", "auditorias", "cambios",
                  "capacitacion", "comunicaciones", "observatorio", "exportaciones"].includes(route);
  add(card, "h2", listing ? "Registros y filtros" : "Información de trabajo");
  const fields = screen.data.split(", ");
  if (listing) {
    table(card, fields, [fields.map((_, index) => index === 0 ? "Sin registros disponibles" : "—")]);
  } else {
    const details = add(card, "dl");
    for (const data of fields) {
      add(details, "dt", data);
      add(details, "dd", "Sin información registrada");
    }
  }
  const action = add(card, "button", screen.action);
  action.disabled = true;
  action.title = "Acción de diseño sin servicio conectado";
}

function render() {
  const screen = SCREENS.find(item => "#" + item.route === location.hash) || SCREENS[0];
  if (location.hash === "#main") return;
  main.replaceChildren();
  for (const item of nav.querySelectorAll("a")) {
    if (item.hash === "#" + screen.route) item.setAttribute("aria-current", "page");
    else item.removeAttribute("aria-current");
  }
  add(main, "div", screen.group).className = "eyebrow";
  add(main, "h1", screen.title);
  add(main, "p", screen.goal);
  const grid = add(main, "div");
  grid.className = "grid";
  const card = add(grid, "section");
  card.className = "card";
  if (screen.route === "reportar") capture(card);
  else if (screen.route === "seguimiento") {
    add(card, "h2", received ? "Recepción de ejemplo confirmada" : "Sin reporte de ejemplo");
    add(card, "p", received ? "Folio sintético DEMO-001 · Recibido · Sin retroalimentación."
                            : "Completa el flujo de captura para ver el acuse de ejemplo.");
    link(card, "reportar", "Abrir captura móvil");
  } else workbench(card, screen);
  const status = add(grid, "section");
  status.className = "card";
  add(status, "h2", "Estado y acceso");
  add(status, "p", screen.actor);
  add(status, "p", screen.exception).className = "notice";
  const list = add(status, "ul");
  for (const route of next[screen.route] || (screen.group === "Personal" ? ["reportar", "seguimiento"] : ["bandeja"])) {
    link(add(list, "li"), route, SCREENS.find(item => item.route === route).title);
  }
}
wire.addEventListener("click", () => {
  const enabled = document.body.classList.toggle("wire");
  wire.setAttribute("aria-pressed", String(enabled));
  wire.textContent = enabled ? "Ver alta fidelidad" : "Ver wireframe";
});
addEventListener("hashchange", () => {
  if (location.hash === "#main") {
    main.focus();
    return;
  }
  render();
  if (compact.matches) navigation.open = false;
  main.focus();
});
navigation.open = !compact.matches;
render();

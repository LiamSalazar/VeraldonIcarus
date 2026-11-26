/* Smoke test de diseño. Todos los textos ingresados son sintéticos. */
import assert from "node:assert/strict";
import { spawn } from "node:child_process";
import { mkdtemp, rm } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { once } from "node:events";
import { createServer } from "node:net";

const listener = createServer();
listener.listen(0, "127.0.0.1");
await once(listener, "listening");
const port = listener.address().port;
await new Promise(resolve => listener.close(resolve));
const profile = await mkdtemp(join(tmpdir(), "icarus-ux-"));
const browser = spawn("firefox", ["--headless", "--no-remote", "--profile", profile,
  "--remote-debugging-port", String(port), "about:blank"], { stdio: ["ignore", "pipe", "pipe"] });
const closed = once(browser, "close").catch(() => {});
let socket;
let total = 0;

function verify(value, label) {
  assert.ok(value, label);
  total += 1;
}

try {
  await Promise.race([
    new Promise((resolve, reject) => {
      browser.on("error", reject);
      browser.on("exit", code => reject(new Error("Firefox finalizó con código " + code)));
      for (const stream of [browser.stderr, browser.stdout]) {
        stream.on("data", data => {
          if (data.toString().includes("WebDriver BiDi listening")) resolve();
        });
      }
    }),
    new Promise((_, reject) => setTimeout(() => reject(new Error("Firefox sin conexión BiDi")), 15000).unref())
  ]);
  socket = new WebSocket("ws://127.0.0.1:" + port + "/session");
  await once(socket, "open");
  let id = 0;
  const requests = new Map();
  socket.addEventListener("message", event => {
    const message = JSON.parse(event.data);
    const promise = requests.get(message.id);
    if (!promise) return;
    requests.delete(message.id);
    if (message.type === "error") promise.reject(new Error(message.message));
    else promise.resolve(message.result);
  });
  function send(method, params = {}) {
    return new Promise((resolve, reject) => {
      const current = ++id;
      requests.set(current, { resolve, reject });
      socket.send(JSON.stringify({ id: current, method, params }));
    });
  }
  await send("session.new", { capabilities: { alwaysMatch: { browserName: "firefox" } } });
  const { contexts } = await send("browsingContext.getTree");
  const context = contexts[0].context;
  const base = new URL("../../prototypes/ux/index.html", import.meta.url).href;
  async function navigate(route) {
    await send("browsingContext.navigate", { context, url: base + "#" + route, wait: "complete" });
  }
  async function evaluate(expression) {
    const message = await send("script.evaluate", { target: { context }, expression, awaitPromise: true });
    assert.equal(message.type, "success", JSON.stringify(message.exceptionDetails));
    return message.result.value;
  }
  await navigate("bandeja");
  const routes = JSON.parse(await evaluate("JSON.stringify(SCREENS.map(({route,title}) => [route,title]))"));
  verify(routes.length === 34, "inventario de rutas");
  for (const width of [1366, 360]) {
    await send("browsingContext.setViewport", { context, viewport: { width, height: 850 } });
    for (const [route, title] of routes) {
      await navigate(route);
      verify(await evaluate("document.querySelector('h1').textContent") === title, route);
      verify(await evaluate("document.documentElement.scrollWidth <= innerWidth"), "desbordamiento: " + route);
    }
  }
  await navigate("reportar");
  await evaluate(`(() => {
    const input = document.querySelector('#narrative');
    input.value = 'Observación sintética de prueba';
    input.dispatchEvent(new InputEvent('input', { bubbles:true }));
    document.querySelector('form').requestSubmit();
  })()`);
  verify(await evaluate("document.body.textContent.includes('Revisar antes de enviar')"), "revisión de reporte");
  await evaluate("[...document.querySelectorAll('main button')].find(el => el.textContent==='Volver a editar').click()");
  verify(await evaluate("document.querySelector('#narrative').value.includes('sintética')"), "recuperación durante edición");
  await evaluate("document.querySelector('form').requestSubmit()");
  await evaluate("[...document.querySelectorAll('main button')].find(el => el.textContent==='Confirmar envío de ejemplo').click()");
  await navigate("seguimiento");
  verify(await evaluate("document.body.textContent.includes('Folio sintético DEMO-001')"), "acuse sintético");
  await evaluate("document.querySelector('#wire').click()");
  verify(await evaluate("document.querySelector('#wire').getAttribute('aria-pressed')==='true'"), "wireframe");
  console.log(`Prototipo Firefox BiDi: ${total} comprobaciones aprobadas.`);
} finally {
  if (socket) socket.close();
  browser.kill("SIGTERM");
  await closed;
  await rm(profile, { recursive: true, force: true });
}

/**
 * Runs the app's integration tests in Chromium against the Firebase
 * emulators (Phase 10). TEST ONLY: no web version of the app is published.
 *
 *   flutter build web --debug --no-web-resources-cdn \
 *     -t integration_test/journeys_test.dart -o build/journeys
 *   firebase emulators:exec --project demo-bilmarra \
 *     "npm --prefix functions run seed && node tool/journeys/run.mjs build/journeys"
 *
 * Needs Playwright (preinstalled on the cloud machine). The Firebase web
 * files come from functions/node_modules/firebase, not from the internet.
 * Options: names of journeys after the folder (default: all), and
 * SHOTS=<folder> for a picture at the end of each journey.
 */
import { createReadStream, existsSync, mkdirSync, readFileSync } from "node:fs";
import { execFile } from "node:child_process";
import { createServer } from "node:http";
import { createRequire } from "node:module";
import { extname, join, normalize, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const { chromium } = createRequire(import.meta.url)("playwright");
const [folder, ...names] = process.argv.slice(2);
if (!folder || !existsSync(join(folder, "index.html"))) {
  console.error("usage: node tool/journeys/run.mjs <web build folder> [journey ...]");
  process.exit(2);
}
const root = resolve(folder);
const firebase = resolve(fileURLToPath(import.meta.url), "../../../functions/node_modules/firebase");
const tick = resolve(firebase, "../../scripts/tick_emulator.mjs");
const version = JSON.parse(readFileSync(join(firebase, "package.json"), "utf8")).version;
const TYPES = { ".html": "text/html", ".js": "text/javascript", ".mjs": "text/javascript", ".json": "application/json", ".wasm": "application/wasm", ".png": "image/png", ".ttf": "font/ttf", ".otf": "font/otf" };
const LIMIT_MS = Number(process.env.JOURNEY_LIMIT_MS ?? 240_000);
const PARALLEL = Number(process.env.PARALLEL ?? 2);

const server = createServer((req, res) => {
  const path = normalize(decodeURIComponent(new URL(req.url, "http://x").pathname)).replace(/^(\.\.[/\\])+/, "");
  const file = join(root, path === "/" ? "index.html" : path);
  if (!file.startsWith(root) || !existsSync(file)) return void res.writeHead(404).end();
  res.writeHead(200, { "content-type": TYPES[extname(file)] ?? "application/octet-stream" });
  createReadStream(file).pipe(res);
});
await new Promise((done) => server.listen(0, "127.0.0.1", done));
const base = `http://127.0.0.1:${server.address().port}/`;

const browser = await chromium.launch();

async function run(name) {
  const context = await browser.newContext({ viewport: { width: 412, height: 915 }, timezoneId: "Asia/Qatar", locale: "en-GB" });
  const page = await context.newPage();
  await page.addInitScript((v) => {
    window.flutterfire_web_sdk_version = v;
    // The emulator's own warning bar would cover the buttons in pictures.
    addEventListener("DOMContentLoaded", () => {
      const style = document.createElement("style");
      style.textContent = ".firebase-emulator-warning { display: none }";
      document.head.append(style);
    });
  }, version);
  await page.route("https://www.gstatic.com/firebasejs/**", (route) => {
    const file = join(firebase, new URL(route.request().url()).pathname.split("/").pop());
    return existsSync(file)
      ? route.fulfill({ path: file, contentType: "text/javascript", headers: { "access-control-allow-origin": "*" } })
      : route.abort();
  });
  const log = [];
  const started = Date.now();
  const passed = await new Promise((done) => {
    const timer = setTimeout(() => done(false), LIMIT_MS);
    page.on("pageerror", (e) => log.push(`[page error] ${e}`));
    page.on("console", (m) => {
      const text = m.text();
      log.push(text);
      // The Functions emulator runs no schedules: do one round of the jobs.
      if (text.includes("JOURNEY NEEDS: tick")) {
        execFile(process.execPath, [tick], (error, out) => {
          log.push(error ? `tick failed: ${error}` : out);
          if (error) {
            clearTimeout(timer);
            done(false);
          }
        });
      }
      if (/All tests passed!|Some tests failed\.|No tests ran/.test(text)) {
        clearTimeout(timer);
        done(text.includes("All tests passed!"));
      }
    });
    void page.goto(`${base}?journey=${encodeURIComponent(name)}`);
  });
  if (process.env.SHOTS || !passed) {
    const shots = process.env.SHOTS ?? join(root, "failed");
    mkdirSync(shots, { recursive: true });
    await page.screenshot({ path: join(shots, `${name || "all"}.png`) }).catch(() => undefined);
  }
  await context.close();
  console.log(`${passed ? "PASS" : "FAIL"}  ${name || "all"}  (${Math.round((Date.now() - started) / 1000)} s)`);
  if (!passed || process.env.VERBOSE) console.log(log.slice(-Number(process.env.LINES ?? 60)).join("\n"));
  return passed;
}

// One page per journey: the app starts fresh each time.
const source = readFileSync(resolve(fileURLToPath(import.meta.url), "../../../integration_test/journeys_test.dart"), "utf8");
const all = [...source.matchAll(/^  journey\('([^']+)'/gm)].map((m) => m[1]);
const calls = [...source.matchAll(/^  journey\(/gm)].length;
if (all.length === 0 || all.length !== calls) {
  console.error(`Found ${all.length} names for ${calls} journeys: write the name on the same line as journey(`);
  process.exit(2);
}
const queue = names.length > 0 ? [...names] : all;
let failed = 0;
await Promise.all(
  Array.from({ length: Math.min(PARALLEL, queue.length) }, async () => {
    for (let name = queue.shift(); name !== undefined; name = queue.shift()) if (!(await run(name))) failed++;
  }),
);
await browser.close();
server.close();
process.exit(failed > 0 ? 1 : 0);

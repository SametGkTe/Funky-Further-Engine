import assert from "node:assert/strict";
import { spawn } from "node:child_process";
import { once } from "node:events";
import { createServer } from "node:net";
import { after, before, test } from "node:test";
import { fileURLToPath } from "node:url";
import { Client } from "colyseus.js";
import path from "node:path";

const serverRoot = fileURLToPath(new URL("..", import.meta.url));
let serverProcess;
let baseUrl;
let serverOutput = "";

async function getFreePort() {
  const listener = createServer();
  await new Promise((resolve, reject) => {
    listener.once("error", reject);
    listener.listen(0, "127.0.0.1", resolve);
  });
  const address = listener.address();
  await new Promise((resolve, reject) => listener.close((error) => error ? reject(error) : resolve()));
  return address.port;
}

const delay = (ms) => new Promise((resolve) => setTimeout(resolve, ms));

async function waitForHealth(timeoutMs = 15000) {
  const deadline = Date.now() + timeoutMs;
  let lastError;
  while (Date.now() < deadline) {
    try {
      const response = await fetch(`${baseUrl}/health`);
      if (response.ok && (await response.text()) === "ok") return;
      lastError = new Error(`health returned HTTP ${response.status}`);
    } catch (error) {
      lastError = error;
    }
    await delay(200);
  }
  throw new Error(`Server did not become healthy: ${lastError}\n${serverOutput}`);
}

async function waitForOnlineCount(expected, timeoutMs = 5000) {
  const deadline = Date.now() + timeoutMs;
  let lastCount = "unavailable";
  while (Date.now() < deadline) {
    const response = await fetch(`${baseUrl}/api/onlinecount`);
    lastCount = await response.text();
    if (response.ok && lastCount === String(expected)) return;
    await delay(100);
  }
  assert.equal(lastCount, String(expected), `online count did not reach ${expected}`);
}

function waitForMessage(room, messageType, timeoutMs = 8000) {
  return new Promise((resolve, reject) => {
    const timer = setTimeout(() => reject(new Error(`Timed out waiting for ${messageType}`)), timeoutMs);
    room.onMessage(messageType, (payload) => {
      clearTimeout(timer);
      resolve(payload);
    });
  });
}

before(async () => {
  const port = await getFreePort();
  baseUrl = `http://127.0.0.1:${port}`;
  serverProcess = spawn(process.execPath, [path.join(serverRoot, "dist", "index.js")], {
    cwd: serverRoot,
    env: { ...process.env, PORT: String(port) },
    stdio: ["ignore", "pipe", "pipe"],
  });
  serverProcess.stdout.on("data", (chunk) => { serverOutput += chunk.toString(); });
  serverProcess.stderr.on("data", (chunk) => { serverOutput += chunk.toString(); });
  await waitForHealth();
});

after(async () => {
  if (!serverProcess || serverProcess.exitCode !== null || serverProcess.signalCode !== null) return;
  const exited = once(serverProcess, "exit");
  serverProcess.kill();
  await Promise.race([exited, delay(3000)]);
});

test("health and online count endpoints respond", async () => {
  const health = await fetch(`${baseUrl}/health`);
  assert.equal(health.status, 200);
  assert.equal(await health.text(), "ok");

  const count = await fetch(`${baseUrl}/api/onlinecount`);
  assert.equal(count.status, 200);
  assert.equal(count.headers.get("cache-control"), "no-store");
  assert.equal(await count.text(), "0");
});

test("two clients can join a room and reach match start", { timeout: 20000 }, async () => {
  const hostClient = new Client(baseUrl);
  const guestClient = new Client(baseUrl);
  let host;
  let guest;

  try {
    host = await hostClient.create("further", { name: "SmokeHost", protocol: 1 });
    host.onMessage("*", () => {});
    guest = await guestClient.joinById(host.roomId, { name: "SmokeGuest", protocol: 1 });
    guest.onMessage("*", () => {});
    await waitForOnlineCount(2);

    const gameStarted = waitForMessage(host, "gameStarted");
    host.send("setSong", {
      song: "tutorial",
      folder: "",
      diff: 1,
      diffList: ["Normal"],
      chartHash: "smoke-test",
    });
    host.send("hasSong", true);
    guest.send("hasSong", true);
    host.send("toggleReady");
    guest.send("toggleReady");

    const payload = await gameStarted;
    assert.equal(payload.song, "tutorial");
    await waitForOnlineCount(2);
  } finally {
    if (guest) await guest.leave();
    if (host) await host.leave();
    await waitForOnlineCount(0);
  }
});

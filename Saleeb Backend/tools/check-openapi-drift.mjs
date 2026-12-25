#!/usr/bin/env node
// Fails when the OpenAPI document served by the Release API differs from docs/swagger.json.
// The API runs against a throwaway SQLite database; no repository files are written.
// Usage: node tools/check-openapi-drift.mjs
import { spawn } from 'node:child_process';
import { existsSync, mkdtempSync, readFileSync, rmSync } from 'node:fs';
import { createServer } from 'node:net';
import { tmpdir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const projectDir = resolve(root, 'src/Saleeb.Api');
const apiDll = resolve(projectDir, 'bin/Release/net10.0/Saleeb.Api.dll');
const committedPath = resolve(root, 'docs/swagger.json');

if (!existsSync(apiDll)) {
  console.error(`error: Release API binary not found: ${apiDll} (build Saleeb.sln in Release first)`);
  process.exit(1);
}
if (!existsSync(committedPath)) {
  console.error(`error: committed OpenAPI document not found: ${committedPath}`);
  process.exit(1);
}

function freePort() {
  return new Promise((resolvePort, reject) => {
    const server = createServer();
    server.once('error', reject);
    server.listen(0, '127.0.0.1', () => {
      const { port } = server.address();
      server.close(() => resolvePort(port));
    });
  });
}

const sleep = ms => new Promise(resolveSleep => setTimeout(resolveSleep, ms));

function canonical(value) {
  if (Array.isArray(value)) return value.map(canonical);
  if (value && typeof value === 'object') {
    return Object.fromEntries(Object.keys(value).sort().map(key => [key, canonical(value[key])]));
  }
  return value;
}

function firstDifferences(left, right, path = '$', found = [], limit = 20) {
  if (found.length >= limit) return found;
  if (left === right) return found;
  const leftType = Array.isArray(left) ? 'array' : left === null ? 'null' : typeof left;
  const rightType = Array.isArray(right) ? 'array' : right === null ? 'null' : typeof right;
  if (leftType !== rightType) {
    found.push(`${path}: expected ${rightType}, live has ${leftType}`);
    return found;
  }
  if (Array.isArray(left)) {
    if (left.length !== right.length) found.push(`${path}: expected length ${right.length}, live has ${left.length}`);
    for (let i = 0; i < Math.min(left.length, right.length) && found.length < limit; i++) {
      firstDifferences(left[i], right[i], `${path}[${i}]`, found, limit);
    }
    return found;
  }
  if (left && typeof left === 'object') {
    const keys = new Set([...Object.keys(right), ...Object.keys(left)]);
    for (const key of [...keys].sort()) {
      if (found.length >= limit) break;
      if (!(key in right)) found.push(`${path}.${key}: unexpected in live document`);
      else if (!(key in left)) found.push(`${path}.${key}: missing from live document`);
      else firstDifferences(left[key], right[key], `${path}.${key}`, found, limit);
    }
    return found;
  }
  found.push(`${path}: expected ${JSON.stringify(right)}, live has ${JSON.stringify(left)}`);
  return found;
}

const port = await freePort();
const tempDir = mkdtempSync(join(tmpdir(), 'saleeb-openapi-'));
const dbPath = join(tempDir, 'openapi.db');
const storagePath = join(tempDir, 'storage');
let child;
let logs = '';

function remember(chunk) {
  logs += chunk.toString();
  if (logs.length > 12000) logs = logs.slice(-12000);
}

async function stopApi() {
  if (!child || child.exitCode !== null) return;
  child.kill();
  const exited = await Promise.race([
    new Promise(resolveExit => child.once('exit', () => resolveExit(true))),
    sleep(5000).then(() => false),
  ]);
  if (!exited && child.exitCode === null) {
    try { child.kill('SIGKILL'); } catch { /* already gone */ }
  }
}

let exitCode = 0;
try {
  const env = {
    ...process.env,
    ASPNETCORE_ENVIRONMENT: 'Development',
    ASPNETCORE_URLS: `http://127.0.0.1:${port}`,
    Database__Provider: 'Sqlite',
    Database__ApplyMigrationsOnStartup: 'true',
    ConnectionStrings__Default: `Data Source=${dbPath}`,
    Storage__Path: storagePath,
    Seed__AdminPhone: '01000000000',
    Seed__AdminNationalId: '30000000000001',
    Seed__AdminPassword: 'ChangeMe123',
    Seed__DemoData: 'false',
    Swagger__Enabled: 'true',
    Serilog__MinimumLevel__Default: 'Warning',
    Jwt__SigningKey: 'openapi-drift-check-signing-key-0123456789abcdef0123456789abcdef',
  };
  child = spawn('dotnet', [apiDll], { cwd: projectDir, env, stdio: ['ignore', 'pipe', 'pipe'], windowsHide: true });
  child.stdout.on('data', remember);
  child.stderr.on('data', remember);

  let ready = false;
  const deadline = Date.now() + 120000;
  while (Date.now() < deadline) {
    if (child.exitCode !== null) break;
    try {
      const response = await fetch(`http://127.0.0.1:${port}/health/ready`, { signal: AbortSignal.timeout(1000) });
      if (response.ok) { ready = true; break; }
    } catch { /* starting */ }
    await sleep(300);
  }
  if (!ready) throw new Error(`API did not become ready (exit ${child.exitCode ?? 'running'}).\n${logs}`);

  const liveResponse = await fetch(`http://127.0.0.1:${port}/swagger/v1/swagger.json`, { signal: AbortSignal.timeout(30000) });
  if (!liveResponse.ok) throw new Error(`GET /swagger/v1/swagger.json returned ${liveResponse.status}.\n${logs}`);
  const live = JSON.parse(await liveResponse.text());
  const committed = JSON.parse(readFileSync(committedPath, 'utf8'));

  const liveCanonical = canonical(live);
  const committedCanonical = canonical(committed);
  if (JSON.stringify(liveCanonical) !== JSON.stringify(committedCanonical)) {
    const differences = firstDifferences(liveCanonical, committedCanonical);
    console.error('OpenAPI drift: the live API document differs from docs/swagger.json.');
    for (const line of differences) console.error(`  - ${line}`);
    console.error('Regenerate docs/swagger.json and docs/API_Documentation.md with the tools script, then commit both.');
    exitCode = 1;
  } else {
    const pathCount = Object.keys(live.paths ?? {}).length;
    console.log(`OpenAPI check passed: live document matches docs/swagger.json (${pathCount} paths).`);
  }
} catch (error) {
  console.error(`OpenAPI drift check failed: ${error.message ?? error}`);
  exitCode = 1;
} finally {
  await stopApi();
  rmSync(tempDir, { recursive: true, force: true });
}
process.exit(exitCode);

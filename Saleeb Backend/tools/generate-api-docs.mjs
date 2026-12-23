#!/usr/bin/env node
// Regenerates docs/API_Documentation.md from the live OpenAPI document (docs/swagger.json).
// Usage: node tools/generate-api-docs.mjs            (rewrite docs/API_Documentation.md)
//        node tools/generate-api-docs.mjs --check    (fail if the committed file is out of date; used by CI)
import { existsSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const swagger = JSON.parse(readFileSync(resolve(root, 'docs/swagger.json'), 'utf8'));
const schemas = swagger.components?.schemas ?? {};
const verbs = ['get', 'post', 'put', 'delete', 'patch'];

/** Turns a schema key such as "Saleeb.Application.Common.PagedResult`1[[Features.X.Y, Saleeb.Api, ...]]" into a short name. */
function shortName(key) {
  const generic = key.match(/^(.*?)`(\d+)\[(.*)\]$/);
  if (generic) {
    const base = generic[1].split('.').pop();
    const inner = generic[3].replace(/^\[+|\]+$/g, '');
    const args = inner.split(/,\s*(?=[A-Za-z.]+`\d+\[|Features\.|Saleeb\.)/);
    const first = args.map(a => a.replace(/^\[+|\]+$/g, '').split(',')[0].trim()).filter(Boolean);
    if (first.length === 1) return `${base}<${shortName(first[0])}>`;
    return `${base}<${first.map(shortName).join(', ')}>`;
  }
  return key.split('.').pop().replace(/`\d+.*/, '');
}

function refName(ref) {
  return ref.replace('#/components/schemas/', '');
}

function escapeCell(text) {
  return String(text ?? '').replace(/\|/g, '\\|').replace(/[\r\n]+/g, ' ');
}

function schemaType(schema, inline = 0) {
  if (!schema) return 'any';
  if (schema.$ref) return shortName(refName(schema.$ref));
  if (schema.enum) return schema.enum.map(v => JSON.stringify(v)).join(' \\| ');
  const base = (() => {
    if (schema.type === 'array') return `${schemaType(schema.items, inline)}[]`;
    if (schema.type === 'string') {
      if (schema.format === 'uuid') return 'guid';
      if (schema.format === 'date-time') return 'ISO-8601 UTC';
      if (schema.format === 'date') return 'date (YYYY-MM-DD)';
      if (schema.format === 'byte') return 'base64';
      if (schema.format === 'binary') return 'binary';
      return 'string';
    }
    if (schema.type === 'integer') return `integer${schema.format ? ` (${schema.format})` : ''}`;
    if (schema.type === 'number') return schema.format ? `number (${schema.format})` : 'number';
    if (schema.type === 'boolean') return 'boolean';
    if (schema.type === 'object' || schema.properties) return inline > 0 ? 'object' : 'object';
    return schema.type ?? 'any';
  })();
  return schema.nullable ? `${base} \\| null` : base;
}

/** Collects model names reachable from a schema. */
function collectModels(schema, ordered = [], seen = new Set(), depth = 0) {
  if (!schema || depth > 6) return ordered;
  if (schema.$ref) {
    const name = refName(schema.$ref);
    if (seen.has(name) || !schemas[name]) return ordered;
    seen.add(name);
    ordered.push(name);
    collectModels(schemas[name], ordered, seen, depth + 1);
    return ordered;
  }
  if (schema.type === 'array') collectModels(schema.items, ordered, seen, depth + 1);
  if (schema.properties) for (const p of Object.values(schema.properties)) collectModels(p, ordered, seen, depth + 1);
  for (const key of ['allOf', 'oneOf', 'anyOf']) if (schema[key]) for (const s of schema[key]) collectModels(s, ordered, seen, depth + 1);
  return ordered;
}

function modelTable(name) {
  const schema = schemas[name];
  if (!schema) return '';
  if (schema.type === 'array') return `**\`${shortName(name)}\`** — array of ${schemaType(schema.items)}\n`;
  const props = schema.properties ?? {};
  const required = new Set(schema.required ?? []);
  const rows = Object.entries(props).map(([field, def]) =>
    `| ${field} | ${escapeCell(schemaType(def))} | ${required.has(field) ? 'yes' : ''} | ${escapeCell(def.description ?? '')} |`);
  const head = `**\`${shortName(name)}\`**${schema.description ? ` — ${escapeCell(schema.description)}` : ''}\n\n`;
  if (rows.length === 0) return `${head}_Free-form object._\n`;
  return `${head}| Field | Type | Required | Notes |\n|---|---|---|---|\n${rows.join('\n')}\n`;
}

function renderModels(ordered) {
  const tables = ordered.map(modelTable).filter(Boolean);
  // Inline schemas that are not $ref (rare: anonymous request/response objects).
  return tables;
}

function paramLine(p) {
  const where = p.in ?? 'query';
  const req = p.required ? ', required' : '';
  const desc = p.description ? ` — ${p.description}` : '';
  return `\`${p.name}\` (${where}, ${schemaType(p.schema)}${req})${desc}`;
}

function requestBodyInfo(op) {
  const content = op.requestBody?.content;
  if (!content) return null;
  const mediaType = content['application/json'] ? 'application/json' : Object.keys(content)[0];
  if (!mediaType) return null;
  return { mediaType, schema: content[mediaType]?.schema ?? null };
}

function responseText(code, response) {
  const content = response.content;
  if (!content) return `\`${code}\``;
  const media = content['application/json'] ?? content[Object.keys(content)[0]];
  const schema = media?.schema;
  return schema ? `\`${code}\` → \`${schemaType(schema)}\`` : `\`${code}\``;
}

// ------------------------------------------------------------ collect operations
const tags = new Map();
for (const [path, ops] of Object.entries(swagger.paths ?? {})) {
  for (const [verb, op] of Object.entries(ops)) {
    if (!verbs.includes(verb)) continue;
    const tag = op.tags?.[0] ?? 'Other';
    if (!tags.has(tag)) tags.set(tag, []);
    tags.get(tag).push({ path, verb: verb.toUpperCase(), op });
  }
}

const total = [...tags.values()].reduce((sum, list) => sum + list.length, 0);
const tagNames = [...tags.keys()].sort((a, b) => a.localeCompare(b));

const lines = [];
lines.push(`# Osrety — API Reference`);
lines.push('');
lines.push(`> Generated from the live OpenAPI document (\`docs/swagger.json\`, ${total} operations) by \`tools/generate-api-docs.mjs\`. Live docs: \`/swagger\` (enabled in Development/Testing, disabled in Production by default; set \`Swagger__Enabled=true\` to expose it).`);
lines.push('');
lines.push(`## Conventions`);
lines.push('');
lines.push('- **Base URL:** `{host}/api/v1` — Testing `https://test-api.example.com/api/v1`, Production `https://api.example.com/api/v1` (replace with your real hosts).');
lines.push('- **Auth:** `Authorization: Bearer <accessToken>`. Access tokens live 15 minutes; renew with `POST /auth/refresh`. Refresh tokens rotate; re-using an old one revokes the whole session.');
lines.push('- **JSON:** camelCase names, camelCase string enums, dates as ISO-8601 UTC (`2026-12-14T09:30:00.000Z`), IDs as GUID strings, absent values are `null`.');
lines.push('- **Naming bridge with the Flutter app:** `gradeId` = Stage id, `classId` = Group id, `classIds` = all group ids of the user. (The merged Church Management module under `/church-management` has its own `grades` and `classes` resources; those are registry records ported from Backend 2 and are unrelated to the Flutter stage/group naming bridge.)');
lines.push('- **Pagination (server side, in the database):** list endpoints accept `page` (≥1, default 1), `pageSize` (1–100, default 20), `q` (search), `sort`, `dir` (`asc`|`desc`) and return');
lines.push('');
lines.push('```json');
lines.push('{ "items": [], "page": 1, "pageSize": 20, "totalCount": 0, "totalPages": 0, "hasNext": false, "hasPrevious": false }');
lines.push('```');
lines.push('');
lines.push('  Invalid paging values and unknown `sort` keys return `400`. A page past the end returns an empty `items`.');
lines.push('- **Errors (RFC 7807 plus `code`, `errors`, `traceId`):**');
lines.push('');
lines.push('```json');
lines.push('{ "type": "https://httpstatuses.io/400", "title": "Validation failed.", "status": 400, "code": "validation", "errors": { "field": ["message"] }, "traceId": "00-…" }');
lines.push('```');
lines.push('');
lines.push('  Every response (success or error) carries an `X-Correlation-Id` header whose value equals the error body `traceId`. A `429` response also carries `Retry-After` (seconds).');
lines.push('');
lines.push('| Status | Meaning |');
lines.push('|---|---|');
lines.push('| 400 | validation / malformed request (`code`: `validation` or `bad_request`; `errors` lists the fields) |');
lines.push('| 401 | missing/invalid/expired token or bad credentials (`code`: `unauthorized`, `invalid_token`, `token_expired`, `invalid_credentials`, `token_reused`) |');
lines.push('| 403 | authenticated, but the role/permission does not allow it (`code`: `forbidden` for JWT policy failures) |');
lines.push('| 404 | not found **or outside your family/group/student scope** (existence is never leaked) |');
lines.push('| 409 | business conflict (`insufficient_balance`, `out_of_stock`, `duplicate_submission`, `already_registered`, `event_full`, `idempotency_mismatch`, `grade_exists`, `assignment_overlap`, `*_in_use`, …) |');
lines.push('| 413 | upload too large |');
lines.push('| 423 | account temporarily locked (5 failed logins → 10 minutes) |');
lines.push('| 429 | rate limited (`code`: `rate_limited`, plus `Retry-After` seconds; auth and write endpoints) |');
lines.push('| 500 | unexpected error (`code`: `server_error`; details are in the server log, matched by `traceId` / `X-Correlation-Id`) |');
lines.push('');
lines.push('- **Roles:** `admin`, `secretary`, `assistant_secretary`, `servant`, `student`. Scope: admin = everything; secretary = own family; assistant/servant = assigned groups and their students; student = self. Each endpoint also checks a fine-grained permission key from `GET /permissions/catalog` (223 keys: the 220 Flutter keys + 3 merged `church_management.*` keys; role defaults + per-user delegation).');
lines.push('- **Idempotency:** `POST /families/{familyId}/shop/me/orders` requires an `Idempotency-Key` header (≤64 chars); repeating it returns the original receipt without charging twice.');
lines.push('');
lines.push('### Modules merged from Backend 2');
lines.push('');
lines.push('- **Scripture** — Bible catalog, reading progress/bookmarks, search, chapter import and the Agpeya hours under `/api/v1/bible` and `/api/v1/agpeya`. All endpoints require a signed-in account. No Bible or Agpeya text is bundled; configure editions/metadata and prayers as described in [`SCRIPTURE.md`](SCRIPTURE.md).');
lines.push('- **Church Management** — grades, classes, guardians, servants, student registry, parent links, sensitive private information and time-bounded assignments under `/api/v1/church-management`. Requires one of `church_management.view`, `church_management.manage` or `church_management.view_private` (all admin-only by default, delegatable). Semantics and rules are described in [`CHURCH_MANAGEMENT.md`](CHURCH_MANAGEMENT.md).');
lines.push('');
lines.push('');
lines.push('## Endpoint index');
lines.push('');
lines.push('| Area | Endpoints |');
lines.push('|---|---|');
for (const tag of tagNames) lines.push(`| ${tag} | ${tags.get(tag).length} |`);
lines.push(`| **Total** | **${total}** |`);
lines.push('');
lines.push('');
lines.push('---');
lines.push('');

for (const tag of tagNames) {
  lines.push(`## ${tag}`);
  lines.push('');
  for (const { path, verb, op } of tags.get(tag)) {
    lines.push(`### \`${verb} ${path}\``);
    lines.push('');
    if (op.summary) lines.push(String(op.summary).replace(/[\r\n]+/g, ' '));
    if (op.description && op.description !== op.summary) {
      if (op.summary) lines.push('');
      lines.push(String(op.description).replace(/[\r\n]+/g, ' '));
    }
    if (op.summary || op.description) lines.push('');

    const meta = [];
    meta.push(`- **Auth:** ${op.security?.length ? 'Bearer token' : 'Public'}`);
    if (op.parameters?.length) meta.push(`- **Parameters:** ${op.parameters.map(paramLine).join(', ')}`);

    const models = [];
    const seen = new Set();
    const body = requestBodyInfo(op);
    if (body) {
      meta.push(`- **Request body** (\`${body.mediaType}\`): \`${schemaType(body.schema)}\``);
      collectModels(body.schema, models, seen);
    }
    const responses = Object.entries(op.responses ?? {});
    if (responses.length) meta.push(`- **Responses:** ${responses.map(([code, r]) => responseText(code, r)).join(', ')}`);
    for (const [, response] of responses) {
      const content = response.content;
      if (!content) continue;
      const media = content['application/json'] ?? content[Object.keys(content)[0]];
      if (media?.schema) collectModels(media.schema, models, seen);
    }

    lines.push(...meta);
    lines.push('');

    if (models.length) {
      lines.push('<details><summary>Models</summary>');
      lines.push('');
      for (const model of models) {
        const table = modelTable(model);
        if (table) { lines.push(table.trimEnd()); lines.push(''); }
      }
      lines.push('</details>');
      lines.push('');
    }
  }
  lines.push('---');
  lines.push('');
}

const output = lines.join('\n');
const target = resolve(root, 'docs/API_Documentation.md');
const normalize = text => text.replace(/\r\n/g, '\n');

if (process.argv.includes('--check')) {
  const current = existsSync(target) ? normalize(readFileSync(target, 'utf8')) : '';
  if (current !== normalize(output)) {
    console.error('docs/API_Documentation.md is out of date. Run: node tools/generate-api-docs.mjs');
    process.exit(1);
  }
  console.log(`docs/API_Documentation.md is up to date (${total} operations across ${tagNames.length} areas).`);
} else {
  writeFileSync(target, output, 'utf8');
  console.log(`Wrote docs/API_Documentation.md: ${total} operations across ${tagNames.length} areas.`);
}

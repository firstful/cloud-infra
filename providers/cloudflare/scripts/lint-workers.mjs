// Lint Cloudflare Worker scripts referenced by tofu (files/**/*.js).
// Cloudflare Workers run as ES modules; a bare `node --check file.js`
// treats .js as CommonJS and false-positives on ESM `export` (the exact
// failure mode of apply-cloudflare job 7598: "Unexpected token 'export'").
// Copy to .mjs and parse as a module so syntax is validated the same way
// the Workers runtime parses it. No network, no deps.
import { cpSync, mkdtempSync, readdirSync, existsSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, relative } from 'node:path';
import { spawnSync } from 'node:child_process';

const root = process.argv[2] || 'providers/cloudflare/files';
const filesDir = join(process.cwd(), root);
if (!existsSync(filesDir)) { console.log(`lint-workers: no dir ${root}, skipping`); process.exit(0); }

const jsFiles = [];
(function walk(dir) {
  for (const e of readdirSync(dir, { withFileTypes: true })) {
    const p = join(dir, e.name);
    if (e.isDirectory()) walk(p);
    else if (e.name.endsWith('.js') || e.name.endsWith('.mjs')) jsFiles.push(p);
  }
})(filesDir);

if (!jsFiles.length) { console.log('lint-workers: no worker scripts found'); process.exit(0); }

const tmp = mkdtempSync(join(tmpdir(), 'lint-workers-'));
let failed = 0;
for (const f of jsFiles) {
  const rel = relative(process.cwd(), f);
  const dest = join(tmp, rel.replaceAll('/', '_').replace(/[^\w.-]/g, '_') + '.mjs');
  cpSync(f, dest);
  const r = spawnSync(process.execPath, ['--check', dest], { encoding: 'utf8' });
  if (r.status === 0) console.log(`lint-workers: OK    ${rel}`);
  else { failed++; console.log(`lint-workers: FAIL  ${rel}`); console.log((r.stderr || r.stdout || '').split('\n').slice(0, 6).join('\n')); }
}
console.log(`lint-workers: ${jsFiles.length} checked, ${failed} failed`);
process.exit(failed ? 1 : 0);

// SPDX-License-Identifier: MIT
// Serves the game list (docs/) with its vote service (worker/vote.js) on one
// local address, the service on an in-memory database, to try the page
// before anything is deployed. Nothing leaves this machine except the page's
// own reads of GitHub's issue list. curl can vote as someone else with an
// X-Test-Voter header.
//   node tests/compat_serve.mjs [port] [released versions, newest first, e.g. 0.6.2,0.6.1]
import { DatabaseSync } from 'node:sqlite';
import fs from 'node:fs';
import http from 'node:http';
import path from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url));
const pick = (...dirs) => dirs.map((p) => path.join(here, p)).find((p) => fs.existsSync(p));
const docs = pick('../docs/compat.js', '../release/docs/compat.js').replace(/compat\.js$/, '');
const workerDir = pick('../worker/vote.js', '../release/worker/vote.js').replace(/vote\.js$/, '');
const worker = (await import(pathToFileURL(path.join(workerDir, 'vote.js')))).default;
const port = Number(process.argv[2]) || 8732;
const versions = (process.argv[3] || '0.6.2,0.6.1').split(',');

const sqlite = new DatabaseSync(':memory:');
sqlite.exec(fs.readFileSync(path.join(workerDir, 'schema.sql'), 'utf8'));
const statement = (sql, args = []) => ({
  bind: (...values) => statement(sql, values),
  all: async () => ({ results: sqlite.prepare(sql).all(...args) }),
  first: async () => sqlite.prepare(sql).get(...args) ?? null,
  run: async () => sqlite.prepare(sql).run(...args),
});
const env = { DB: { prepare: (sql) => statement(sql) }, SALT: 'local' };
const feed = async () => new Response(versions.map((v) => `href="https://github.com/x/releases/tag/v${v}"`).join('\n'));
const types = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.json': 'application/json',
                '.tsv': 'text/tab-separated-values', '.woff2': 'font/woff2', '.txt': 'text/plain' };

http.createServer(async (req, res) => {
  const url = new URL(req.url, `http://localhost:${port}`);
  if (url.pathname.startsWith('/api/')) {
    const body = req.method === 'POST' ? await new Promise((ok) => { let b = ''; req.on('data', (c) => { b += c; }); req.on('end', () => ok(b)); }) : undefined;
    const request = new Request(`http://local${url.pathname.slice(4)}`, { method: req.method, body,
      headers: { 'CF-Connecting-IP': req.headers['x-test-voter'] || req.socket.remoteAddress || '', 'Content-Type': 'application/json' } });
    const response = await worker.fetch(request, env, { waitUntil() {} }, feed);
    res.writeHead(response.status, { 'Content-Type': 'application/json' });
    return res.end(await response.text());
  }
  const file = path.join(docs, path.normalize(url.pathname === '/' ? '/index.html' : url.pathname));
  if (!file.startsWith(docs) || !fs.existsSync(file) || fs.statSync(file).isDirectory()) { res.writeHead(404); return res.end(); }
  let data = fs.readFileSync(file);
  // The page talks to this server's /api instead of the deployed service.
  if (file.endsWith('compat.js')) data = String(data).replace(/const VOTES = '[^']*';/, `const VOTES = 'http://localhost:${port}/api';`);
  res.writeHead(200, { 'Content-Type': types[path.extname(file)] || 'application/octet-stream', 'Cache-Control': 'no-store' });
  res.end(data);
}).listen(port, '127.0.0.1', () => console.log(`game list on http://localhost:${port}/compatibility.html`));

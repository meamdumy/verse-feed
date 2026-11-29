// Local preview: node web/serve.mjs, then open http://localhost:8123 (Bible texts come from ../assets).
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url));
const types = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.svg': 'image/svg+xml', '.txt': 'text/plain', '.woff': 'font/woff' };
http.createServer((req, res) => {
  const name = decodeURIComponent(new URL(req.url, 'http://x').pathname).replace(/^\/+/, '') || 'index.html';
  const file = [path.join(here, name), path.join(here, '..', 'assets', name)]
    .find((f) => (f.startsWith(here) || f.startsWith(path.join(here, '..', 'assets'))) && fs.existsSync(f) && fs.statSync(f).isFile());
  if (!file) { res.writeHead(404); res.end(); return; }
  const t = types[path.extname(file)] || 'application/octet-stream';
  res.writeHead(200, { 'content-type': t.startsWith('text') ? t + '; charset=utf-8' : t, 'cache-control': 'no-store' });
  fs.createReadStream(file).pipe(res);
}).listen(8123, '127.0.0.1');

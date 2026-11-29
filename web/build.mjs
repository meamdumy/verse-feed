// Puts the whole site in one folder, ready for any static host: node web/build.mjs  ->  dist/web/
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url)), out = path.join(here, '..', 'dist', 'web');
fs.rmSync(out, { recursive: true, force: true });
fs.mkdirSync(path.join(out, 'fonts'), { recursive: true });
for (const f of ['index.html', 'style.css', 'app.js', 'icon.svg', 'fonts/NotoSerif-Regular.woff', 'fonts/README.txt']) {
  fs.copyFileSync(path.join(here, f), path.join(out, f));
}
for (const f of ['web.txt', 'bsb.txt', 'daily.txt']) fs.copyFileSync(path.join(here, '..', 'assets', f), path.join(out, f));
console.log('built', out);

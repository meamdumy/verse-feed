// node web/build.mjs
//   dist/web/         the site, ready for any static host
//   dist/index.html   the same thing in one file (texts and font built in), to download and open
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url)), out = path.join(here, '..', 'dist', 'web');
fs.rmSync(out, { recursive: true, force: true });
fs.mkdirSync(path.join(out, 'fonts'), { recursive: true });
for (const f of ['index.html', 'style.css', 'algorithm.js', 'app.js', 'icon.svg', 'fonts/NotoSerif-Regular.woff', 'fonts/README.txt']) {
  fs.copyFileSync(path.join(here, f), path.join(out, f));
}
const data = ['web.txt', 'bsb.txt', 'daily.txt', 'tags.txt', 'notes.txt'];
for (const f of data) fs.copyFileSync(path.join(here, '..', 'assets', f), path.join(out, f));

const read = (f) => fs.readFileSync(path.join(out, f), 'utf8');
const font = 'data:font/woff;base64,' + fs.readFileSync(path.join(out, 'fonts/NotoSerif-Regular.woff')).toString('base64');
const css = read('style.css').replace('fonts/NotoSerif-Regular.woff', () => font);
const icon = 'data:image/svg+xml;base64,' + Buffer.from(read('icon.svg')).toString('base64');
const texts = data.map((f) => {
  const t = read(f);
  if (/<\/script|<!--/i.test(t)) throw new Error(f + ' cannot be put inside a page');
  return `<script type="text/plain" id="file-${f}">${t}</script>`;
});
const single = read('index.html')
  .replace('href="icon.svg"', () => `href="${icon}"`)
  .replace('<link rel="stylesheet" href="style.css">', () => `<style>\n${css}</style>`)
  .replace('<script src="algorithm.js"></script>', () => texts.join('\n') + '\n<script>\n' + read('algorithm.js') + '</script>')
  .replace('<script src="app.js"></script>', () => '<script>\n' + read('app.js') + '</script>');
if (/href="style\.css"|src="(app|algorithm)\.js"/.test(single)) throw new Error('page not fully built in');
fs.writeFileSync(path.join(out, '..', 'index.html'), single);
console.log('built', out, 'and index.html', single.length);

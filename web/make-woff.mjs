// Packs a .ttf as WOFF 1.0 (per-table zlib). Usage: node make-woff.mjs in.ttf out.woff
import fs from 'node:fs';
import zlib from 'node:zlib';

const [src, dst] = process.argv.slice(2);
const ttf = fs.readFileSync(src);
const n = ttf.readUInt16BE(4);
const pad = (x) => (x + 3) & ~3;
const tables = [];
for (let i = 0; i < n; i++) {
  const o = 12 + i * 16;
  const off = ttf.readUInt32BE(o + 8), len = ttf.readUInt32BE(o + 12);
  const raw = ttf.subarray(off, off + len);
  const z = zlib.deflateSync(raw, { level: 9 });
  tables.push({ tag: ttf.subarray(o, o + 4), sum: ttf.readUInt32BE(o + 4), len, data: z.length < len ? z : raw });
}
const header = Buffer.alloc(44 + 20 * n);
let pos = header.length, sfnt = 12 + 16 * n;
tables.forEach((t, i) => {
  const o = 44 + 20 * i;
  t.tag.copy(header, o);
  header.writeUInt32BE(pos, o + 4);
  header.writeUInt32BE(t.data.length, o + 8);
  header.writeUInt32BE(t.len, o + 12);
  header.writeUInt32BE(t.sum, o + 16);
  pos += pad(t.data.length);
  sfnt += pad(t.len);
});
header.write('wOFF', 0, 'latin1');
ttf.copy(header, 4, 0, 4);
header.writeUInt32BE(pos, 8);
header.writeUInt16BE(n, 12);
header.writeUInt32BE(sfnt, 16);
header.writeUInt16BE(1, 20);
fs.writeFileSync(dst, Buffer.concat([header, ...tables.map((t) => Buffer.concat([t.data, Buffer.alloc(pad(t.data.length) - t.data.length)]))]));
console.log(dst, pos, 'bytes');

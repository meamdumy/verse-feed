// Writes the document (tags/verse-tags.csv) and the compact copy the apps read (assets/tags.txt).
const fs = require('fs'); const D = __dirname + '/'; const ROOT = __dirname + '/../../';
const { V, NAMES, NT } = require('./build.cjs');
const BOOKS = 'Genesis,Exodus,Leviticus,Numbers,Deuteronomy,Joshua,Judges,Ruth,1 Samuel,2 Samuel,1 Kings,2 Kings,1 Chronicles,2 Chronicles,Ezra,Nehemiah,Esther,Job,Psalm,Proverbs,Ecclesiastes,Song of Solomon,Isaiah,Jeremiah,Lamentations,Ezekiel,Daniel,Hosea,Joel,Amos,Obadiah,Jonah,Micah,Nahum,Habakkuk,Zephaniah,Haggai,Zechariah,Malachi,Matthew,Mark,Luke,John,Acts,Romans,1 Corinthians,2 Corinthians,Galatians,Ephesians,Philippians,Colossians,1 Thessalonians,2 Thessalonians,1 Timothy,2 Timothy,Titus,Philemon,Hebrews,James,1 Peter,2 Peter,1 John,2 John,3 John,Jude,Revelation'.split(',');
const codes = []; for (const v of V) if (codes[codes.length - 1] !== v.b) codes.push(v.b);
// verses only the World English Bible has
const X = `ACT 28:29|GOS CON|Narrator
JOH 5:4|MIR ANG|Narrator
LUK 23:17|CRO JUS|Narrator
MAR 7:16|WRD SIN|Jesus
MAR 9:44|JDG SIN|Jesus
MAR 9:46|JDG SIN|Jesus
MAR 11:26|FOR PRY|Jesus
MAR 15:28|CRO PRP|Narrator
MAT 17:21|PRY FAI|Jesus
MAT 18:11|SAL LOV|Jesus
MAT 23:14|JDG JUS|Jesus
ROM 14:24|PRS GOS|Paul
ROM 14:25|PRS GOS|Paul
ROM 14:26|PRS GOS|Paul
ROM 16:24|BLE|Paul`.split('\n').map(l => { const [r, m, s] = l.split('|'); const x = r.match(/(\S+) (\d+):(\d+)/); return { b: x[1], c: +x[2], v: +x[3], m: m.split(' '), s: [s], web: true }; });
const web = {}; for (const l of fs.readFileSync(ROOT + 'assets/web.txt', 'utf8').replace(/^﻿/, '').split(/\r?\n/)) { const m = l.match(/^(\S+) (\d+):(\d+)\s*(.*)$/); if (m && m[4].trim()) web[m[1] + ' ' + m[2] + ':' + m[3]] = m[4].trim(); }
const bsb = new Set(V.map(v => v.b + ' ' + v.c + ':' + v.v));
const missing = Object.keys(web).filter(k => !bsb.has(k)); const xs = new Set(X.map(v => v.b + ' ' + v.c + ':' + v.v));
console.log('WEB-only verses', missing.length, 'untagged:', missing.filter(k => !xs.has(k)).join(', ') || 'none', '| listed but not in WEB:', [...xs].filter(k => !web[k]).join(', ') || 'none');
for (const x of X) { x.t = web[x.b + ' ' + x.c + ':' + x.v] || ''; x.msg = x.m; x.sp = x.s; x.prior = V.find(v => v.b === x.b && v.c === x.c && v.v > x.v - 3 && v.prior)?.prior; }
const { M, stat } = require('./split.cjs')(V.concat(X.filter(x => x.t)), NAMES);
const all = V.map(v => ({ b: v.b, c: v.c, v: v.v, m: v.messages, s: v.speakersOut, t: v.t }));
for (const x of X) { x.m = x.messages; x.s = x.speakersOut; }
const rank = {}; codes.forEach((c, i) => rank[c] = i);
const rows = all.concat(X.filter(x => x.t)).sort((a, b) => rank[a.b] - rank[b.b] || a.c - b.c || a.v - b.v);
const q = s => /[",\n]/.test(s) ? '"' + s.replace(/"/g, '""') + '"' : s;
let csv = '﻿Reference,Messages,Speakers,Testament,Tags,Verse text (BSB)\r\n';
for (const r of rows) csv += [BOOKS[rank[r.b]] + ' ' + r.c + ':' + r.v, r.m.join(', '), r.s.join(', '), NT.has(r.b) ? 'New Testament' : 'Old Testament', r.m.length + r.s.length + 1, (r.web ? '[not in the BSB; World English Bible] ' : '') + r.t].map(x => q(String(x))).join(',') + '\r\n';
fs.mkdirSync(ROOT + 'tags', { recursive: true }); fs.writeFileSync(ROOT + 'tags/verse-tags.csv', csv);
// compact
const count = {}; for (const r of rows) for (const s of r.s) count[s] = (count[s] || 0) + 1;
const S = Object.keys(count).sort((a, b) => count[b] - count[a] || (a < b ? -1 : 1));
let out = '# Verse tags: the two lists of names, then one line per chapter with each verse as messages/speakers.\n# Made from tags/verse-tags.csv. Old/New Testament follows from the book.\n';
out += 'M ' + M.join('|') + '\nS ' + S.join('|') + '\n';
const si = {}; S.forEach((s, i) => si[s] = i); const mi = {}; M.forEach((s, i) => mi[s] = i);
let key = '', line = [], want = 1; const flush = () => { if (key) out += key + ' ' + line.join(' ') + '\n'; };
for (const r of rows) { const k = r.b + ' ' + r.c; if (k !== key) { flush(); key = k; line = []; want = 1; } while (want < r.v) { line.push('-'); want++; } line.push(r.m.map(m => mi[m]).join('.') + '/' + r.s.map(s => si[s]).join('.')); want = r.v + 1; }
flush(); fs.writeFileSync(ROOT + 'assets/tags.txt', out);
// checks
let bad = []; for (const r of rows) { const n = r.m.length + r.s.length + 1; if (n < 3 || n > 12 || new Set(r.m).size !== r.m.length || new Set(r.s).size !== r.s.length || r.m.some(m => !M.includes(m) || / and /.test(m)) || r.s.some(s => / and /.test(s)) || r.s.some(s => !s || /[?@~|]/.test(s))) bad.push(r); }
const h = {}; for (const r of rows) { const n = r.m.length + r.s.length + 1; h[n] = (h[n] || 0) + 1; }
console.log('halves', stat); console.log('rows', rows.length, 'bad', bad.length, bad.slice(0, 5).map(r => r.b + r.c + ':' + r.v + JSON.stringify(r.s)), 'tags per verse', h, 'speakers', S.length, 'messages', M.length, 'tags.txt', out.length, 'csv', csv.length);

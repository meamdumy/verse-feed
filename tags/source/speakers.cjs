// Final speaker tags for every verse.
const { V, Q } = require('./resolve.cjs');
const CANON = { 'The LORD': 'God', 'God the Father': 'God', 'Abram': 'Abraham', 'Sarai': 'Sarah', 'Gabriel': 'Angels', 'Michael': 'Angels', 'Judas': 'Judas Iscariot', 'Demons': 'Demons', '@queen': 'A Queen', 'Psalmist': '', 'Reuel': 'Jethro', 'Ornan': 'Araunah', 'A Voice from Heaven': 'A Voice from Heaven', 'Commander of the LORD’s Army': 'Angel of the LORD' };
const R = s => s.split(';').map(x => x.trim()).filter(Boolean).map(x => { const m = x.match(/^(\d+)(?::(\d+))?(?:-(\d+)(?::(\d+))?)? (.+)$/); const c1 = +m[1], v1 = m[2] ? +m[2] : 1; let c2, v2; if (m[3]) { if (m[4]) { c2 = +m[3]; v2 = +m[4]; } else if (m[2]) { c2 = c1; v2 = +m[3]; } else { c2 = +m[3]; v2 = 999; } } else { c2 = c1; v2 = m[2] ? v1 : 999; } return { a: c1 * 1000 + v1, b: c2 * 1000 + v2, s: m[5] }; });
const PROPHET = { ISA: 'Isaiah', JER: 'Jeremiah', LAM: 'Jeremiah', EZE: 'Ezekiel', HOS: 'Hosea', JOE: 'Joel', AMO: 'Amos', OBA: 'Obadiah', MIC: 'Micah', NAH: 'Nahum', HAB: 'Habakkuk', ZEP: 'Zephaniah', ZEC: 'Zechariah', MAL: 'Malachi' };
const EPIS = { ROM: 'Paul', '1CO': 'Paul', '2CO': 'Paul', GAL: 'Paul', EPH: 'Paul', PHI: 'Paul', COL: 'Paul', '1TH': 'Paul', '2TH': 'Paul', '1TI': 'Paul', '2TI': 'Paul', TIT: 'Paul', PHM: 'Paul', HEB: 'Writer of Hebrews', JAM: 'James', '1PE': 'Peter', '2PE': 'Peter', '1JO': 'John', '2JO': 'John', '3JO': 'John', JUD: 'Jude' };
const BASE = {
  DEU: R('1:6-4:40 Moses; 5:1-26:19 Moses; 27:9-28:68 Moses; 29:2-30:20 Moses; 32:1-43 Moses; 33:2-29 Moses'),
  EXO: R('15:1-18 Moses'),
  EZR: R('7:27-9:15 Ezra'),
  NEH: R('1:1-7:5 Nehemiah; 12:31-43 Nehemiah; 13:6-31 Nehemiah'),
  PRO: R('1:1-29:27 Solomon; 30 Agur; 31:1-31 King Lemuel'),
  ECC: R('1-12 Solomon'),
  SOL: R('1:1 Solomon; 1:2-7 The Bride; 1:8-11 The Groom; 1:12-14 The Bride; 1:15 The Groom; 1:16-2:1 The Bride; 2:2 The Groom; 2:3-13 The Bride; 2:14 The Groom; 2:15-4:15 The Groom; 2:15-3:11 The Bride; 4:1-15 The Groom; 4:16 The Bride; 5:1 The Groom; 5:2-8 The Bride; 5:9 The Daughters of Jerusalem; 5:10-16 The Bride; 6:1 The Daughters of Jerusalem; 6:2-3 The Bride; 6:4-12 The Groom; 6:13 The Daughters of Jerusalem; 7:1-9 The Groom; 7:10-8:4 The Bride; 8:5-7 The Bride; 8:8-9 The Brothers; 8:10-12 The Bride; 8:13 The Groom; 8:14 The Bride'),
  ISA: R('1-35 Isaiah; 36:1-39:8 Narrator; 40-60 Isaiah; 61:1-3 The Messiah; 50:4-9 The Messiah; 49:1-6 The Messiah; 61:4-66:24 Isaiah; 38:9-20 Hezekiah; 7:1-3 Narrator; 7:10-12 Narrator; 20:1-3 Narrator'),
  JER: R('1-52 Jeremiah; 1:1-3 Narrator; 7:1 Narrator; 11:1 Narrator; 18:1 Narrator; 19:14 Narrator; 20:1-3 Narrator; 21:1-3 Narrator; 25:1-2 Narrator; 26 Narrator; 27:1 Narrator; 28 Narrator; 29:1-3 Narrator; 32:1-5 Narrator; 33:1 Narrator; 34 Narrator; 35:1 Narrator; 36-45 Narrator; 51:59-64 Narrator; 52 Narrator'),
  EZE: R('1-48 Ezekiel; 1:3 Narrator'),
  DAN: R('4 Nebuchadnezzar; 4:28-33 Narrator; 7-12 Daniel; 7:1 Narrator; 10:1 Narrator'),
  HOS: R('1 Narrator; 2 God; 3 Hosea; 4-14 Hosea; 5:1-7 God; 6:4-7:16 God; 11 God; 13:4-14 God; 14:4-8 God'),
  JOE: R('1 Joel; 2 Joel; 3 God; 2:12 God; 2:19-20 God; 2:25-32 God; 3:11-16 Joel; 3:18 Joel'),
  AMO: R('1-9 Amos; 7:10-11 Narrator; 7:14 Narrator'),
  MIC: R('1-7 Micah; 1:6-7 God; 4:6-7 God; 4:13 God; 5:10-15 God; 6:3-5 God; 6:9-16 God'),
  NAH: R('1-3 Nahum; 1:12-14 God; 2:13 God; 3:5-6 God'),
  HAB: R('1-3 Habakkuk; 1:5-11 God; 2:2-20 God'),
  ZEP: R('1:1 Narrator; 1:2-6 God; 1:7 Zephaniah; 1:8-13 God; 1:14-16 Zephaniah; 1:17 God; 1:18-2:4 Zephaniah; 2:5-12 God; 2:13-3:5 Zephaniah; 3:6-13 God; 3:14-17 Zephaniah; 3:18-20 God'),
  OBA: R('1 Obadiah; 1:2-18 God'),
  ZEC: R('1-14 Zechariah; 1:1 Narrator; 7:1-3 Narrator; 9:6-8 God; 9:10-13 God; 10:3-12 God; 11:4-16 Zechariah; 12:2-13:9 God; 14 Zechariah'),
  MAL: R('1-4 God; 1:1 Narrator; 2:10-16 Malachi; 3:16 Malachi'),
  REV: R('1-22 John; 2-3 Jesus'),
  LUK: R('1:1-4 Luke'),
  ACT: R('1:1-2 Luke'),
  JOB: [], LAM: R('1-5 Jeremiah'),
};
function psalmBase(v) { return v._ps; }
let author = '';
for (const v of V) if (v.b === 'PSA') { if (v.v === 1) { const h = v.t.slice(0, 400); author = /(?:Psalms?|Miktam|Maskil|prayer|Shiggaion|For the choirmaster\.|^|song\.|song of ascents\.|Jeduthun\.|Destroy\.”|Lilies\.”|Sheminith\.|Distant Oaks\.”|Dawn\.”|Covenant\.”|instruments\.|remembrance\.|Mahalath\.|praise\.|Gittith\.) ?(?:A (?:Psalm|Miktam|Maskil|song)(?: of praise\.)? )?[Oo]f David\b/.test(h) ? 'David' : /of the sons of Korah|Of the sons of Korah/.test(h) ? 'Sons of Korah' : /of Asaph|Of Asaph/.test(h) ? 'Asaph' : /of Moses/.test(h) ? 'Moses' : /Of Solomon/.test(h) ? 'Solomon' : /of Ethan/.test(h) ? 'Ethan' : 'A Psalmist'; } v._ps = author; }
function base(v) {
  if (v.b === 'PSA') return v._ps;
  if (EPIS[v.b]) return EPIS[v.b];
  let s = null; const key = v.c * 1000 + v.v; for (const r of BASE[v.b] || []) if (key >= r.a && key <= r.b) s = r.s;
  return s || (PROPHET[v.b] && !BASE[v.b] ? PROPHET[v.b] : 'Narrator');
}
const GODPS = R('2:6 God; 46:10 God; 50:5-15 God; 50:16-23 God; 60:6-8 God; 68:22-23 God; 75:2-5 God; 75:10 God; 81:6-16 God; 82:2-7 God; 87:4-6 God; 89:3-4 God; 89:19-37 God; 90:3 God; 91:14-16 God; 95:8-11 God; 105:11 God; 105:15 God; 108:7-9 God; 110:1-4 God; 132:11-18 God; 2:7-9 The Messiah; 2:3 The People; 45:10 x');
const LAST = {};
function clean(name, v) {
  name = String(name).replace('~', '');
  if (name[0] === '?') { const w = name.slice(1); if (/priest/.test(w)) name = v.b < 'M' || true ? 'A Priest' : ''; else if (/elders|leaders/i.test(w)) name = 'Elders and Leaders'; else if (/captain|guard|commander|messenger/.test(w)) name = 'Servants and Officials'; else if (/soldier/.test(w)) name = 'The Soldiers'; else if (/centurion/.test(w)) name = 'A Centurion'; else if (/sailor/.test(w)) name = 'The Sailors'; else if (/ men|Philist|Gibeon|voices|shepherds/i.test(w)) name = 'The People'; else if (/man/.test(w)) name = 'A Man'; else if (/voice/.test(w)) name = 'A Voice from Heaven'; else name = ''; }
  if (name === 'John' && ((v.b === 'JOH' && v.c < 13) || (/MAT|MAR|LUK/.test(v.b) && !(v.b === 'MAR' && v.c > 8) && !(v.b === 'LUK' && v.c >= 9)))) name = 'John the Baptist';
  if (name in CANON) name = CANON[name];
  if (name[0] === '@') name = '';
  return name;
}
const PRO_W = R('1:22-33 Wisdom; 8:4-36 Wisdom; 9:4-12 Wisdom; 9:16-17 Folly; 7:14-20 Folly');
function speakers(v) {
  const b = base(v); const key = v.c * 1000 + v.v;
  if (EPIS[v.b]) return [b];
  if (v.b === 'PSA') { let g = null; for (const r of GODPS) if (key >= r.a && key <= r.b && r.s !== 'x') g = r.s; if (g) { if (/Psalm|song|choirmaster|said|spoken|swore|sworn|says|Selah “|declares/.test(v.t.split('“')[0]) && v.t.split('“')[0].length > 40) return [g, b]; return [g]; } return [b]; }
  if (v.b === 'PRO') { let g = null; for (const r of PRO_W) if (key >= r.a && key <= r.b) g = r.s; return g ? [g] : [b]; }
  if (v.b === 'ECC') return [b];
  const tot = {}; let quoted = 0;
  for (const s of v.segs) { let n = clean(s.q.sp, v); const len = s.e - s.s; if (!n || n === 'Narrator') n = b; if (v.b === 'DEU' && n !== 'God' && n !== 'The People' && n !== 'Moses') n = 'Moses'; quoted += len; for (const x0 of (n || '').split(',').filter(Boolean)) { const x = x0 in CANON ? CANON[x0] : x0; tot[x] = (tot[x] || 0) + len; } }
  const un = v.t.length - quoted;
  let list = Object.entries(tot).filter(x => x[0] !== 'Narrator').sort((x, y) => y[1] - x[1]);
  if (list.length && quoted < 22 && quoted / v.t.length < 0.15) list = [];
  let out = list.map(x => x[0]);
  if (!out.length) { if (quoted / v.t.length > 0.4) return null; return [b]; }
  if (b !== 'Narrator' && un > 45 && !out.includes(b) && out.length < 2) out.push(b);
  if (out.length === 1 && out[0] !== 'God' && /(This is what|this is what) (?:the LORD|the Lord GOD|God)[^.]{0,40} says|declares the (?:LORD|Lord GOD)/.test(v.t) /*WHATSAYS*/) out = ['God', out[0]];
  return out.slice(0, 2);
}
let miss = [];
for (let i = 0; i < V.length; i++) { const v = V[i]; let s = speakers(v); if (!s) { miss.push(v); s = ['The People']; } v.sp = s; }
module.exports = { V, miss };
if (require.main === module) {
  const c = {}; for (const v of V) for (const s of v.sp) c[s] = (c[s] || 0) + 1;
  console.log(Object.keys(c).length, Object.entries(c).sort((a, b) => b[1] - a[1]).slice(0, 70).map(x => x.join(':')).join('; '));
  console.log('unresolved', miss.length); console.log(miss.map(v => v.b + ' ' + v.c + ':' + v.v + ' ' + v.t.slice(0, 90)).join('\n'));
}

// node notes/make-notes.mjs <StudyNotes.xml> <WEB usfm folder> <BSB usfm folder>
//
// Builds assets/notes.txt, the notes behind each verse's info button:
//   - StudyNotes.xml from the Tyndale Open Study Notes (https://tyndaleopenresources.com, CC BY-SA 4.0)
//   - the footnotes in eBible.org's USFM files of the World English Bible (engwebp_usfm.zip) and the
//     Berean Standard Bible (engbsb_usfm.zip), both in the public domain
//
// One note per line:  source <tab> reference <tab> text
//   source     T (Tyndale), W (WEB footnote) or B (BSB footnote)
//   reference  "JHN 3:16", or a passage: "GEN 1:1-2:3", "JHN 11:1-57"
//   text       plain text with four tags: <p> starts a new paragraph, <b>..</b> bold (the words of the
//              verse a note is about), <i>..</i> italic, <a JHN 3:16>..</a> a link to a verse
// Lines starting with # are comments.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const [xmlPath, webDir, bsbDir] = process.argv.slice(2);
if (!bsbDir) throw new Error('usage: node notes/make-notes.mjs <StudyNotes.xml> <WEB usfm folder> <BSB usfm folder>');
const root = path.join(path.dirname(fileURLToPath(import.meta.url)), '..');

// The app's codes for the books (as in assets/web.txt), and the USFM ones the footnotes come with.
const CODES = ('GEN EXO LEV NUM DEU JOS JDG RUT 1SA 2SA 1KI 2KI 1CH 2CH EZR NEH EST JOB PSA PRO ECC SOL ISA JER LAM EZE DAN HOS JOE ' +
  'AMO OBA JON MIC NAH HAB ZEP HAG ZEC MAL MAT MAR LUK JOH ACT ROM 1CO 2CO GAL EPH PHI COL 1TH 2TH 1TI 2TI TIT PHM HEB JAM 1PE 2PE ' +
  '1JO 2JO 3JO JUD REV').split(' ');
const USFM = ('GEN EXO LEV NUM DEU JOS JDG RUT 1SA 2SA 1KI 2KI 1CH 2CH EZR NEH EST JOB PSA PRO ECC SNG ISA JER LAM EZK DAN HOS JOL ' +
  'AMO OBA JON MIC NAM HAB ZEP HAG ZEC MAL MAT MRK LUK JHN ACT ROM 1CO 2CO GAL EPH PHP COL 1TH 2TH 1TI 2TI TIT PHM HEB JAS 1PE 2PE ' +
  '1JN 2JN 3JN JUD REV').split(' ');
// Tyndale's names for the books: item names use Roman numerals (ISam), links use digits (1Sam).
const TYNDALE = ('Gen Exod Lev Num Deut Josh Judg Ruth 1Sam 2Sam 1Kgs 2Kgs 1Chr 2Chr Ezra Neh Esth Job Ps Pr Eccl Song Isa Jer Lam Ezek ' +
  'Dan Hos Joel Amos Obad Jon Mic Nah Hab Zeph Hagg Zech Mal Matt Mark Luke John Acts Rom 1Cor 2Cor Gal Eph Phil Col 1Thes 2Thes ' +
  '1Tim 2Tim Titus Phlm Heb Jas 1Pet 2Pet 1Jn 2Jn 3Jn Jude Rev').split(' ');
const tyndaleBook = {};
TYNDALE.forEach((n, i) => {
  tyndaleBook[n] = CODES[i];
  tyndaleBook[n.replace(/^3/, 'III').replace(/^2/, 'II').replace(/^1/, 'I')] = CODES[i];
});

// The verses of each translation, to check every reference against.
const verses = {}, lastVerse = {};
for (const f of ['web.txt', 'bsb.txt']) {
  for (const line of fs.readFileSync(path.join(root, 'assets', f), 'utf8').split('\n')) {
    const m = line.match(/^(\w{3}) (\d+):(\d+) /);
    if (!m) continue;
    verses[`${m[1]} ${m[2]}:${m[3]}`] = true;
    const k = `${m[1]} ${m[2]}`;
    lastVerse[k] = Math.max(lastVerse[k] || 0, +m[3]);
  }
}
const exists = (book, c, v) => !!verses[`${book} ${c}:${v}`];

/** "Gen.1.1", "Gen.1.1-2.3", "Ps.7.title", "Ps.142", "Ezek.30.20-26a" -> "GEN 1:1-2:3", or null. */
function tyndaleRef(s) {
  const m = s.match(/^(\w+?)\.(\d+)(?:\.(\d+|title)[a-z]?)?(?:-(\d+)(?:\.(\d+))?[a-z]?)?$/);
  if (!m || !tyndaleBook[m[1]]) return null;
  const book = tyndaleBook[m[1]], c = +m[2];
  let v = m[3] === undefined || m[3] === 'title' ? 1 : +m[3];
  let c2 = c, v2 = v;
  if (m[3] === undefined) v2 = lastVerse[`${book} ${c}`] || 1; // a whole chapter
  if (m[4] !== undefined) {
    if (m[5] !== undefined) { c2 = +m[4]; v2 = +m[5]; } else v2 = +m[4];
  }
  if (c2 === c && v2 < v) { // "Gen.1.3-2" stands for 1:3-2:3; it reads as "to the end of chapter 2"
    c2 = v2; v2 = lastVerse[`${book} ${c2}`] || 1;
  }
  if (!exists(book, c, v)) return null;
  if (c2 === c && v2 === v) return `${book} ${c}:${v}`;
  return `${book} ${c}:${v}-` + (c2 !== c ? `${c2}:` : '') + v2;
}

const decode = (s) => s.replace(/&lt;/g, '<').replace(/&gt;/g, '>').replace(/&quot;/g, '"').replace(/&#(\d+);/g, (_, n) => String.fromCodePoint(+n)).replace(/&amp;/g, '&');
const tidy = (s) => s.replace(/\s+/g, ' ').replace(/([“‘(]) /g, '$1').replace(/<b>\s*<\/b>|<i>\s*<\/i>/g, '').replace(/\s*<p>\s*/g, '<p>').trim();

// Tyndale's theme notes, profiles and book introductions aren't included, so pointers to them go:
// "(see “Blessing” Theme Note)", "See “Balaam” Profile.", "see Genesis Book Introduction, “Summary”".
const ARTICLE = '(?:the )?“[^”]{1,80}” (?:Theme Note|Profile)|“[^”]{1,60}” in the Book Introduction|(?:[1-3]\\s?)?[A-Z][A-Za-z ]{0,30} Book Introduction(?:, “[^”]{1,60}”)?';
const SEE = `(?:see|See)(?: also| further)? (?:${ARTICLE})(?:(?:;| and) (?:${ARTICLE}))*`;
const articleRules = [
  [new RegExp(`See (?:${ARTICLE});\\s*see also `, 'g'), 'See also '], // "See “X” Theme Note; see also 1 Cor 12"
  [new RegExp(`\\s*\\(${SEE}\\)`, 'g'), ''], // the whole parenthesis
  [new RegExp(`\\s*${SEE}\\.`, 'g'), ''], // a sentence of its own
  [new RegExp(`(?<=\\()${SEE}[;,]\\s*`, 'g'), ''], // first in a parenthesis
  [new RegExp(`[;,]\\s*(?:${SEE}|${ARTICLE})(?=\\))`, 'g'), ''], // last in one
  [new RegExp(`[;,]\\s*(?:${SEE}|${ARTICLE})(?=[;,])`, 'g'), ''], // in the middle of a list
];
let articles = 0;
function dropArticles(s) {
  for (const [re, to] of articleRules) s = s.replace(re, () => { articles++; return to; });
  return s.replace(/(<\/a>)?[;,]\s*\)/g, '$1)').replace(/\s*\(\s*\)/g, '');
}

// ---- Tyndale
const out = [];
let dropped = 0, links = 0, deadLinks = 0;
const xml = fs.readFileSync(xmlPath, 'utf8');
for (const [, name, body] of xml.matchAll(/<item name="([^"]+)"[^>]*>[\s\S]*?<body>([\s\S]*?)<\/body>/g)) {
  const ref = tyndaleRef(name);
  if (!ref) { dropped++; continue; }
  const paras = [];
  for (const [, p] of body.matchAll(/<p[^>]*>([\s\S]*?)<\/p>/g)) {
    let s = p
      // Small capitals first, as they sit inside other spans: the divine name as LORD, the rest as they are.
      .replace(/<span class="(sn-excerpt-divine-name|divine-name|divine-name-ital)">([^<]*)<\/span>/g, (_, k, t) => (k.endsWith('ital') ? '<i>' + t.toUpperCase() + '</i>' : t.toUpperCase()))
      .replace(/<span class="(sn-excerpt-sc|sn-excerpt-roman|sn-ref-sc|sn-sc|sc|era|sup|sub)">([^<]*)<\/span>/g, '$2')
      .replace(/<span class="sn-ref">[\s\S]*?<\/span>\s*/, '') // "1:1" at the start: the app shows the reference itself
      .replace(/<span class="sn-excerpt">([\s\S]*?)<\/span>/g, (_, t) => '<b>' + t.replace(/<\/?(span|b)[^>]*>/g, '') + '</b>')
      .replace(/<span class="(ital|ital-bold|hebrew|greek|aramaic|latin)">([\s\S]*?)<\/span>/g, '<i>$2</i>')
      .replace(/<a href="([^"]*)">([\s\S]*?)<\/a>/g, (_, href, t) => {
        // "?bref=John.3.16" is a verse, and so is "?item=Acts.10.2_StudyNote_Filament" (the note on it);
        // the rest are Tyndale's articles and profiles, which aren't included.
        const r = href.startsWith('?bref=') ? href.slice(6) : href.startsWith('?item=') ? (href.match(/^\?item=(.+)_StudyNote_/) || [])[1] : href;
        if (!r) return t;
        links++;
        const to = tyndaleRef(r);
        if (!to) { deadLinks++; return t; }
        return `<a ${to.replace(/-.*/, '')}>${t}</a>`;
      })
      .replace(/<(?!\/?(b|i)>|a [A-Z0-9]{3} |\/a>)[^>]+>/g, ''); // anything else: just the words
    s = dropArticles(decode(s));
    // Tyndale runs several short notes on one verse together with bullets; on a phone each gets its own paragraph.
    paras.push(...s.split(/\s+•\s+/));
  }
  const text = tidy(paras.join('<p>'));
  if (text) out.push(`T\t${ref}\t${text}`);
}
const tyndale = out.length;

// ---- WEB and BSB footnotes
const NAMES = ['Genesis', 'Exodus', 'Leviticus', 'Numbers', 'Deuteronomy', 'Joshua', 'Judges', 'Ruth', '1 Samuel', '2 Samuel', '1 Kings', '2 Kings',
  '1 Chronicles', '2 Chronicles', 'Ezra', 'Nehemiah', 'Esther', 'Job', 'Psalms?', 'Proverbs', 'Ecclesiastes', 'Song of (?:Songs|Solomon)', 'Isaiah', 'Jeremiah',
  'Lamentations', 'Ezekiel', 'Daniel', 'Hosea', 'Joel', 'Amos', 'Obadiah', 'Jonah', 'Micah', 'Nahum', 'Habakkuk', 'Zephaniah', 'Haggai', 'Zechariah', 'Malachi',
  'Matthew', 'Mark', 'Luke', 'John', 'Acts', 'Romans', '1 Corinthians', '2 Corinthians', 'Galatians', 'Ephesians', 'Philippians', 'Colossians',
  '1 Thessalonians', '2 Thessalonians', '1 Timothy', '2 Timothy', 'Titus', 'Philemon', 'Hebrews', 'James', '1 Peter', '2 Peter', '1 John', '2 John',
  '3 John', 'Jude', 'Revelation'];
const nameRe = new RegExp(`\\b(${NAMES.map((n) => `(${n})`).join('|')}) (\\d+):(\\d+)`, 'g');
/** Links "Isaiah 40:3" and the like. */
function linkNames(s) {
  return s.replace(nameRe, (all, ...g) => {
    const i = g.slice(1, 67).findIndex((x) => x !== undefined), c = g[67], v = g[68];
    if (i < 0 || !exists(CODES[i], c, v)) return all;
    links++;
    return `<a ${CODES[i]} ${c}:${v}>${all}</a>`;
  });
}

function footnotes(dir, tag) {
  let n = 0;
  for (const f of fs.readdirSync(dir).filter((f) => /\.usfm$/i.test(f)).sort()) {
    const src = fs.readFileSync(path.join(dir, f), 'utf8');
    const id = (src.match(/^\\id (\w{3})/m) || [])[1];
    if (!USFM.includes(id)) continue;
    const book = CODES[USFM.indexOf(id)];
    let c = 0, v = 0;
    const re = /\\c (\d+)|\\v (\d+)|\\f \S+ ([\s\S]*?)\\f\*/g;
    for (let m; (m = re.exec(src));) {
      if (m[1]) { c = +m[1]; v = 0; continue; }
      if (m[2]) { v = +m[2]; continue; }
      let body = m[3], at = [c, v];
      const fr = body.match(/\\fr\s+(\d+)[:.](\d+)/);
      if (fr) at = [+fr[1], +fr[2]];
      if (!at[1]) at[1] = 1; // a note on a heading: it goes with the first verse after it
      body = body
        .replace(/\\fr\s+[^\\]*/g, '')
        .replace(/\|[^\\]*?(?=\\\+?[a-z]+\*)/g, ''); // \w word|strong="..."\w*: the word alone
      // \fq and \fqa (quotes and other readings) are italic up to the next marker.
      let s = '', style = '';
      for (const part of body.split(/(\\\+?[a-z]+\d*\*?)/)) {
        const mk = part.match(/^\\\+?([a-z]+\d*)(\*?)$/);
        if (mk) { style = !mk[2] && /^(fq|fqa)$/.test(mk[1]) ? 'i' : ''; continue; }
        if (!part) continue;
        s += style ? `<i>${part}</i>` : part;
      }
      s = linkNames(tidy(s.replace(/<i>(\s*)/g, '$1<i>').replace(/(\s*)<\/i>/g, '</i>$1')));
      if (!s || !exists(book, at[0], at[1])) continue;
      out.push(`${tag}\t${book} ${at[0]}:${at[1]}\t${s}`);
      n++;
    }
  }
  return n;
}
const web = footnotes(webDir, 'W'), bsb = footnotes(bsbDir, 'B');

const head = [
  '# Notes for the info button. See notes/README.md for the sources, their licenses and how this file was made.',
  '# T: adapted from Tyndale Open Study Notes. The original work by Tyndale House Publishers is available for free at',
  '#    http://www.tyndaleopenresources.com. Copyright (C) 2022 by Tyndale House Publishers; licensed under the',
  '#    Creative Commons Attribution-ShareAlike 4.0 International License (http://creativecommons.org/licenses/by-sa/4.0/).',
  '#    Changes: reformatted (study-note markup turned into the tags below), the leading verse number dropped, bulleted',
  '#    notes split into paragraphs, and references to Psalm titles attached to verse 1.',
  '# W: footnotes of the World English Bible (eBible.org), public domain.',
  '# B: footnotes of the Berean Standard Bible (eBible.org), public domain.',
  '# Format: source <tab> reference <tab> text, with <p>, <b>..</b>, <i>..</i> and <a BOOK c:v>..</a>.',
];
const file = head.join('\n') + '\n' + out.join('\n') + '\n';
if (/<\/script|<!--/i.test(file)) throw new Error('notes cannot be put inside a page');
fs.writeFileSync(path.join(root, 'assets', 'notes.txt'), file);
console.log({ tyndale, dropped, web, bsb, links, deadLinks, articles, bytes: Buffer.byteLength(file) });

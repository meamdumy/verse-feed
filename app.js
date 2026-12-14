/* Verse Feed, web trial: a port of the Android app (src/com/versefeed). Names follow the Java. */
(function () {
'use strict';

// ---------------------------------------------------------------- constants

const HOME = 0, FEED = 1, BOOKS = 2, CHAPTERS = 3, VERSES = 4, SAVED = 5, STREAK = 6, STATS = 7, TESTAMENT = 8, NOTES = 9, TOPICS = 10, SETTINGS = 11, LOADING = -1;
const READ = 0, SHUFFLE = 1, DAILY = 2, MY_SAVED = 3, LINKED = 4, TOPIC = 5, NOTED = 6; // LINKED: a verse a note links to, in context (own place)
const LIST_FEEDS = [MY_SAVED, TOPIC, NOTED]; // feeds over a list of verses, each opened from a page off Home
const COLORFUL = 0, BLUR_LIGHT = 1, BLUR_DARK = 2, CUSTOM = 3;
const NAV_NONE = 2;
const NONE = -1;
const GRADIENTS = [
  ['1E1B4B', '4338CA'], ['0F172A', '0E7490'], ['052E16', '15803D'], ['3B0764', '9333EA'], ['431407', 'B8400B'],
  ['172554', '2563EB'], ['4C0519', 'BE123C'], ['1C1917', '57534E'], ['042F2E', '0F766E'], ['3A1D04', '95590A'],
].map((p) => p.map((h) => [0, 2, 4].map((i) => parseInt(h.slice(i, i + 2), 16))));
const IDS = ['web', 'bsb'], ABBR = ['WEB', 'BSB'], TITLES = ['World English Bible', 'Berean Standard Bible'];
const NAMES = ('Genesis,Exodus,Leviticus,Numbers,Deuteronomy,Joshua,Judges,Ruth,1 Samuel,2 Samuel,1 Kings,2 Kings,' +
  '1 Chronicles,2 Chronicles,Ezra,Nehemiah,Esther,Job,Psalms,Proverbs,Ecclesiastes,Song of Solomon,Isaiah,Jeremiah,' +
  'Lamentations,Ezekiel,Daniel,Hosea,Joel,Amos,Obadiah,Jonah,Micah,Nahum,Habakkuk,Zephaniah,Haggai,Zechariah,Malachi,' +
  'Matthew,Mark,Luke,John,Acts,Romans,1 Corinthians,2 Corinthians,Galatians,Ephesians,Philippians,Colossians,' +
  '1 Thessalonians,2 Thessalonians,1 Timothy,2 Timothy,Titus,Philemon,Hebrews,James,1 Peter,2 Peter,1 John,2 John,' +
  '3 John,Jude,Revelation').split(',');
const OT = 39, PSALMS = 18;
const ICONS = {
  heart: '<path d="M12,21.35l-1.45,-1.32C5.4,15.36 2,12.28 2,8.5 2,5.42 4.42,3 7.5,3c1.74,0 3.41,0.81 4.5,2.09C13.09,3.81 14.76,3 16.5,3 19.58,3 22,5.42 22,8.5c0,3.78 -3.4,6.86 -8.55,11.54L12,21.35z"/>',
  topics: '<path d="M21.41,11.58l-9,-9C12.05,2.22 11.55,2 11,2H4C2.9,2 2,2.9 2,4v7c0,0.55 0.22,1.05 0.59,1.42l9,9c0.36,0.36 0.86,0.58 1.41,0.58s1.05,-0.22 1.41,-0.59l7,-7c0.37,-0.36 0.59,-0.86 0.59,-1.41s-0.23,-1.06 -0.59,-1.42zM5.5,7C4.67,7 4,6.33 4,5.5S4.67,4 5.5,4 7,4.67 7,5.5 6.33,7 5.5,7z"/>',
  home: '<path d="M10,20v-6h4v6h5v-8h3L12,3 2,12h3v8z"/>',
  read: '<path d="M18,2H6c-1.1,0 -2,0.9 -2,2v16c0,1.1 0.9,2 2,2h12c1.1,0 2,-0.9 2,-2V4c0,-1.1 -0.9,-2 -2,-2zM6,4h5v8l-2.5,-1.5L6,12V4z"/>',
  shuffle: '<g fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M3,7h2.6c1.8,0 3.4,0.9 4.4,2.4l4,5.2c1,1.5 2.6,2.4 4.4,2.4H20"/><path d="M3,17h2.6c1.8,0 3.4,-0.9 4.4,-2.4l0.9,-1.17"/><path d="M13.1,10.57l0.9,-1.17c1,-1.5 2.6,-2.4 4.4,-2.4H20"/><path d="M17.3,4.3L20,7L17.3,9.7"/><path d="M17.3,14.3L20,17L17.3,19.7"/></g>',
  search: '<path d="M15.5,14h-0.79l-0.28,-0.27C15.41,12.59 16,11.11 16,9.5 16,5.91 13.09,3 9.5,3S3,5.91 3,9.5 5.91,16 9.5,16c1.61,0 3.09,-0.59 4.23,-1.57l0.27,0.28v0.79l5,4.99L20.49,19l-4.99,-5zM9.5,14C7.01,14 5,11.99 5,9.5S7.01,5 9.5,5 14,7.01 14,9.5 11.99,14 9.5,14z"/>',
  compare: '<g fill="none" stroke="currentColor" stroke-width="1.9" stroke-linejoin="round"><rect x="3.2" y="4.2" width="7.4" height="15.6" rx="2"/><rect x="13.4" y="4.2" width="7.4" height="15.6" rx="2"/></g><path d="M5.4,8.6h3M5.4,11.6h3M5.4,14.6h2M15.6,8.6h3M15.6,11.6h3M15.6,14.6h2" stroke="currentColor" stroke-width="1.5" stroke-linecap="round"/>',
  share: '<g fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><path d="M8.2,9.6H7a2,2 0,0 0,-2 2v7.4a2,2 0,0 0,2 2h10a2,2 0,0 0,2 -2v-7.4a2,2 0,0 0,-2 -2h-1.2"/><path d="M12,14.2V3.4M8.4,6.9L12,3.3l3.6,3.6"/></g>',
  info: '<g fill="none" stroke="currentColor" stroke-linecap="round"><circle cx="12" cy="12" r="9.1" stroke-width="1.9"/><path d="M12,11.2v5.6" stroke-width="2.3"/></g><circle cx="12" cy="7.75" r="1.45"/>',
  note: '<g fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><path d="M4.6,19.4l0.9,-4.1L15.4,5.4c0.8,-0.8 2,-0.8 2.8,0l0.4,0.4c0.8,0.8 0.8,2 0,2.8L8.7,18.5z"/><path d="M13.6,7.2l3.2,3.2"/></g>',
  flame: '<path d="M12,2.6c0.4,2.6 -0.6,4.3 -2.3,6C7.9,10.4 6.2,12.4 6.2,15.3 6.2,18.8 8.8,21.4 12,21.4s5.8,-2.6 5.8,-6.1c0,-2.4 -1.1,-4.2 -2.4,-5.6 -0.1,1.4 -0.7,2.5 -1.7,3.1 0.4,-3.9 -0.9,-7.1 -1.7,-8.6zM12,19.6c-1.6,0 -2.8,-1.2 -2.8,-2.8 0,-1.5 0.9,-2.5 1.9,-3.4 0.1,0.9 0.6,1.6 1.3,1.9 0.2,-0.9 0.2,-1.8 0,-2.7 1.4,0.9 2.4,2.4 2.4,4.2 0,1.6 -1.2,2.8 -2.8,2.8z"/>',
  settings: '<path d="M19.14,12.94c0.04,-0.3 0.06,-0.61 0.06,-0.94c0,-0.32 -0.02,-0.64 -0.07,-0.94l2.03,-1.58c0.18,-0.14 0.23,-0.41 0.12,-0.61l-1.92,-3.32c-0.12,-0.22 -0.37,-0.29 -0.59,-0.22l-2.39,0.96c-0.5,-0.38 -1.03,-0.7 -1.62,-0.94L14.4,2.81c-0.04,-0.24 -0.24,-0.41 -0.48,-0.41h-3.84c-0.24,0 -0.43,0.17 -0.47,0.41L9.25,5.35C8.66,5.59 8.12,5.92 7.63,6.29L5.24,5.33c-0.22,-0.08 -0.47,0 -0.59,0.22L2.74,8.87C2.62,9.08 2.66,9.34 2.86,9.48l2.03,1.58C4.84,11.36 4.8,11.69 4.8,12s0.02,0.64 0.07,0.94l-2.03,1.58c-0.18,0.14 -0.23,0.41 -0.12,0.61l1.92,3.32c0.12,0.22 0.37,0.29 0.59,0.22l2.39,-0.96c0.5,0.38 1.03,0.7 1.62,0.94l0.36,2.54c0.05,0.24 0.24,0.41 0.48,0.41h3.84c0.24,0 0.44,-0.17 0.47,-0.41l0.36,-2.54c0.59,-0.24 1.13,-0.56 1.62,-0.94l2.39,0.96c0.22,0.08 0.47,0 0.59,-0.22l1.92,-3.32c0.12,-0.22 0.07,-0.47 -0.12,-0.61L19.14,12.94zM12,15.6c-1.98,0 -3.6,-1.62 -3.6,-3.6s1.62,-3.6 3.6,-3.6s3.6,1.62 3.6,3.6S13.98,15.6 12,15.6z"/>',
};
const svg = (name) => '<svg viewBox="0 0 24 24" aria-hidden="true">' + ICONS[name] + '</svg>';

// ---------------------------------------------------------------- small helpers

const $ = (id) => document.getElementById(id);
const clamp01 = (v) => Math.max(0, Math.min(1, v));
const easeOut = (t) => 1 - Math.pow(1 - t, 3);
const decel = (f) => (t) => 1 - Math.pow(1 - t, 2 * f);
const accel = (f) => (t) => Math.pow(t, 2 * f);
const overshoot = (k) => (t) => { t -= 1; return t * t * ((k + 1) * t + k) + 1; };
const PUSH = 'cubic-bezier(.2,0,0,1)', GLIDE = 'cubic-bezier(.3,0,.1,1)';
/** Android's PathInterpolator(.3,0,.1,1) for animations driven frame by frame. */
const glideEase = (() => {
  const b = (a, c, u) => 3 * a * u * (1 - u) * (1 - u) + 3 * c * u * u * (1 - u) + u * u * u;
  return (t) => {
    let lo = 0, hi = 1;
    for (let i = 0; i < 24; i++) { const m = (lo + hi) / 2; if (b(.3, .1, m) < t) lo = m; else hi = m; }
    return b(0, 1, (lo + hi) / 2);
  };
})();
const reduced = matchMedia('(prefers-reduced-motion: reduce)');
const transitionsOn = () => !reduced.matches;

/** Runs fn(0..1) every frame for ms; returns {cancel, end, running}. */
function tween(ms, ease, fn, done) {
  let id = 0, t0 = 0; // like Android, time runs from the first drawn frame
  const a = {
    running: true,
    cancel() { if (a.running) { a.running = false; cancelAnimationFrame(id); } },
    end() { if (!a.running) return; a.cancel(); fn(1); if (done) done(); },
  };
  const step = (now) => {
    if (!a.running) return;
    if (!t0) t0 = now;
    const t = clamp01((now - t0) / ms);
    if (t >= 1) { a.end(); return; }
    fn(ease(t));
    id = requestAnimationFrame(step);
  };
  id = requestAnimationFrame(step);
  return a;
}

/** Yields to the screen between slices of long work (Android does this work on another thread). */
function slicer(ms) {
  let t0 = performance.now();
  return async () => {
    if (performance.now() - t0 < ms) return;
    await new Promise((r) => { const c = new MessageChannel(); c.port1.onmessage = r; c.port2.postMessage(0); });
    t0 = performance.now();
  };
}

/** A compositor animation following any easing curve, sampled into keyframes. */
function animate(el, frame, ms, ease, delay) {
  const k = [];
  for (let i = 0; i <= 14; i++) k.push(frame(ease(i / 14)));
  return el.animate(k, { duration: ms, delay: delay || 0, fill: 'backwards' });
}

function el(cls, kids, css) {
  const e = document.createElement('div');
  if (cls) e.className = cls;
  if (css) Object.assign(e.style, css);
  for (const k of kids || []) if (k) e.appendChild(k);
  return e;
}

// Font metrics of Android's Roboto and Noto Serif (share of the text size).
const ROBOTO = { top: 1.0562, asc: .9277, desc: .2441, bottom: .271 };
const SERIF = { top: 1.0479, asc: .9277, desc: .2441, bottom: .25 };
const D = 2.625; // Android rounds font metrics to whole pixels at this density
const NUDGE = { 13: .2, 14: .6, 15: .5, 17: .5, 21: .35 }; // dp, where the two text engines round a baseline differently

/**
 * One Android TextView. Reproduces its height exactly: font padding above the first line and below
 * the last, whole-pixel metrics, and line spacing that isn't added after the last line.
 */
function text(s, sp0, o) {
  o = o || {};
  const plain = textScale === 1, sp = sp0 * textScale; // Settings' text size scales every word
  const m = o.serif ? SERIF : ROBOTO, px = sp * D;
  const asc = Math.round(m.asc * px), desc = Math.round(m.desc * px);
  const top = Math.ceil(m.top * px), one = top + Math.ceil(m.bottom * px);
  const line = o.line ? Math.round(o.line * textScale) : Math.round((asc + desc) * (o.spacing || 1));
  const shift = top / D - (line / D / 2 + (m.asc - m.desc) * sp / 2) + (plain ? NUDGE[sp0] || 0 : 0); // first baseline
  const inner = el('ti', null, {
    fontSize: (plain && sp0 === 13 ? 33.6 : Math.floor(px)) / D + 'px', /* Android sets text at whole-pixel sizes */ lineHeight: line / D + 'px', marginTop: shift + 'px',
    marginBottom: one / D - line / D - shift + 'px',
  });
  if (o.serif) inner.style.fontFamily = 'var(--serif)';
  if (o.bold) inner.style.fontWeight = '700';
  if (o.ls) inner.style.letterSpacing = o.ls + 'em';
  if (o.lines) Object.assign(inner.style, { display: '-webkit-box', webkitBoxOrient: 'vertical', webkitLineClamp: o.lines, overflow: 'hidden' });
  inner.textContent = s;
  const t = el('t ' + (o.cls || ''), [inner]);
  if (o.color) t.style.color = o.color;
  if (o.center) t.style.textAlign = 'center';
  if (o.mt) t.style.marginTop = o.mt + 'px';
  if (o.mb) t.style.marginBottom = o.mb + 'px';
  if (o.pad) t.style.padding = o.pad;
  t.set = (v) => { if (inner.textContent !== v) inner.textContent = v; };
  t.inner = inner;
  return t;
}

/** GradientDrawable TL_BR: the gradient line runs exactly corner to corner. */
function diagonal(e) {
  const set = () => {
    if (!e.offsetWidth) return;
    const deg = 90 + Math.atan2(e.offsetHeight, e.offsetWidth) * 180 / Math.PI;
    e.style.backgroundImage = `linear-gradient(${deg}deg, var(--accent-a), var(--accent-b))`;
  };
  new ResizeObserver(set).observe(e);
  return e;
}

/** True just after a drag, whose finger-up isn't a tap. */
let busyUntil = 0;
const busy = () => performance.now() < busyUntil;

/** Makes e a button: click, keyboard, and Android's ripple. */
function tap(e, label, fn) {
  e.classList.add('tap');
  e.setAttribute('role', 'button');
  e.tabIndex = 0;
  if (label) e.setAttribute('aria-label', label);
  // Browsers drop the click that follows a few fast swipes, so outside scrolling lists (where a tap may
  // only be stopping the scroll) act when the finger lifts.
  let down = null, done = 0;
  e.addEventListener('pointerdown', (ev) => {
    down = ev.pointerType === 'touch' && !e.closest('.scroll') ? { id: ev.pointerId, x: ev.clientX, y: ev.clientY } : null;
  });
  e.addEventListener('pointercancel', () => { down = null; });
  e.addEventListener('pointerup', (ev) => {
    const d = down;
    down = null;
    if (!d || d.id !== ev.pointerId || Math.hypot(ev.clientX - d.x, ev.clientY - d.y) > 12 || busy()) return;
    const r = e.getBoundingClientRect();
    if (ev.clientX < r.left || ev.clientX > r.right || ev.clientY < r.top || ev.clientY > r.bottom) return;
    done = ev.timeStamp;
    fn(ev);
  });
  e.addEventListener('touchend', (ev) => { if (done && ev.timeStamp - done < 50 && ev.cancelable) ev.preventDefault(); }, { passive: false });
  e.addEventListener('click', (ev) => {
    if (done && ev.timeStamp - done < 700) { done = 0; return; }
    if (!ev.defaultPrevented) fn(ev);
  });
  e.addEventListener('keydown', (ev) => {
    if (ev.key === 'Enter' || ev.key === ' ') { ev.preventDefault(); fn(ev); }
  });
  e.addEventListener('pointerdown', (ev) => ripple(e, ev));
  return e;
}

function ripple(e, ev) {
  const r = e.getBoundingClientRect();
  if (!r.width) return;
  const x0 = ev.clientX, y0 = ev.clientY, x = x0 - r.left, y = y0 - r.top;
  let box = null, dot = null, over = false;
  const show = () => {
    const rad = Math.hypot(r.width, r.height) / 2;
    box = el('rp');
    dot = document.createElement('i');
    Object.assign(dot.style, { width: 2 * rad + 'px', height: 2 * rad + 'px', left: r.width / 2 - rad + 'px', top: r.height / 2 - rad + 'px' });
    box.appendChild(dot);
    e.appendChild(box);
    dot.animate([{ opacity: 0 }, { opacity: 1 }], { duration: 75 });
    dot.animate([{ transform: `translate(${x - r.width / 2}px,${y - r.height / 2}px) scale(.3)` }, { transform: 'none' }],
      { duration: 225, easing: 'cubic-bezier(.4,0,.2,1)' });
  };
  // Inside something that scrolls, Android waits to see whether this is a tap.
  const wait = e.closest('.scroll') ? setTimeout(show, 100) : (show(), 0);
  const stop = (tapped) => {
    if (over) return;
    over = true;
    clearTimeout(wait);
    removeEventListener('pointerup', up);
    removeEventListener('pointercancel', cancel);
    removeEventListener('pointermove', move);
    if (!box && tapped) show();
    if (!box) return;
    const b = box;
    dot.animate([{ opacity: 1 }, { opacity: 0 }], { duration: 375, delay: tapped ? 150 : 0, fill: 'both' }).onfinish = () => b.remove();
  };
  const up = () => stop(true), cancel = () => stop(false);
  const move = (m) => { if (Math.hypot(m.clientX - x0, m.clientY - y0) > 8) stop(false); };
  addEventListener('pointerup', up);
  addEventListener('pointercancel', cancel);
  addEventListener('pointermove', move);
}

/** Quick press-down-and-spring-back on a tapped control. */
function bump(e) {
  if (!transitionsOn()) return;
  if (e.bump) e.bump.cancel();
  const k = [], n = 290, down = decel(1), back = overshoot(3);
  for (let i = 0; i <= 29; i++) {
    const ms = i * 10;
    k.push({ transform: `scale(${ms <= 70 ? 1 - .08 * down(ms / 70) : .92 + .08 * back((ms - 70) / 220)})` });
  }
  e.bump = e.animate(k, { duration: n });
}

/** Fades, lifts and pops a view in after delay ms (used for tiles and results). */
function popIn(e, delay) {
  if (!transitionsOn()) return;
  animate(e, (t) => ({ opacity: t, transform: `translateY(${12 * (1 - t)}px) scale(${.94 + .06 * t})` }), 200, decel(1.6), delay);
}

// ---------------------------------------------------------------- saved state

const prefs = (() => {
  let data = {};
  try { data = JSON.parse(localStorage.getItem('versefeed') || '{}') || {}; } catch (e) { /* private window */ }
  // Only the keys that changed are written, onto what's stored now: another tab (or this page's
  // last save as it closes) never puts back older values of the rest.
  const save = (o) => {
    try {
      let stored = {};
      try { stored = JSON.parse(localStorage.getItem('versefeed') || '{}') || {}; } catch (e) { /* damaged: start over */ }
      localStorage.setItem('versefeed', JSON.stringify(Object.assign(stored, o)));
    } catch (e) { /* keep in memory */ }
  };
  return {
    get: (k, def) => (Number.isFinite(data[k]) ? data[k] : def),
    getStr: (k) => (typeof data[k] === 'string' ? data[k] : ''),
    put: (o) => { Object.assign(data, o); save(o); },
  };
})();

// ---------------------------------------------------------------- text size and fonts

let textScale = prefs.get('text_scale', 100) / 100;
let userFonts = []; // fonts you imported: { id, name, data }

/** Imported fonts, kept in the browser (IndexedDB) so they're there next time. */
const fontStore = (() => {
  let dbp = null;
  const db = () => dbp || (dbp = new Promise((res, rej) => {
    const r = indexedDB.open('versefeed-fonts', 1);
    r.onupgradeneeded = () => r.result.createObjectStore('fonts', { keyPath: 'id' });
    r.onsuccess = () => res(r.result);
    r.onerror = () => rej(r.error);
  }));
  const run = async (mode, fn) => {
    const d = await db();
    return new Promise((res, rej) => {
      const t = d.transaction('fonts', mode), r = fn(t.objectStore('fonts'));
      t.oncomplete = () => res(r && r.result);
      t.onerror = () => rej(t.error);
    });
  };
  return {
    all: () => run('readonly', (st) => st.getAll()),
    put: (f) => run('readwrite', (st) => st.put(f)),
    remove: (id) => run('readwrite', (st) => st.delete(id)),
  };
})();

const familyOf = (f) => 'VFUser' + f.id;
const chosenFont = () => userFonts.find((f) => f.id === prefs.getStr('font')) || null;

async function registerFont(f) {
  const face = new FontFace(familyOf(f), f.data);
  await face.load();
  document.fonts.add(face);
}

/** Loads the fonts you imported (before the first screen, so nothing jumps). */
async function loadUserFonts() {
  try {
    userFonts = (await fontStore.all()) || [];
    userFonts.sort((a, b) => a.at - b.at);
    await Promise.all(userFonts.map((f) => registerFont(f).catch(() => {})));
  } catch (e) { userFonts = []; }
}

/** Puts the chosen font and size on every word of the app. */
function applyText() {
  textScale = prefs.get('text_scale', 100) / 100;
  NOTE_LINE = Math.round(21 * textScale);
  const f = chosenFont(), root = document.documentElement.style;
  root.setProperty('--ts', textScale);
  if (f) {
    const fam = `"${familyOf(f)}"`;
    root.setProperty('--sans', fam + ', Roboto, "Helvetica Neue", Arial, sans-serif');
    root.setProperty('--serif', fam + ', "VF Serif", Georgia, serif');
    SERIF_FONT = '400 $ ' + fam + ', "VF Serif", Georgia, serif';
    SANS_FONT = ' $ ' + fam + ', Roboto, Arial, sans-serif';
  } else {
    root.removeProperty('--sans');
    root.removeProperty('--serif');
    SERIF_FONT = '400 $ "VF Serif", "Noto Serif", Georgia, serif';
    SANS_FONT = ' $ Roboto, Arial, sans-serif';
  }
  for (const k in glyphCache) delete glyphCache[k];
}

/** java.util.Random, so bubbles land where they do on Android and Shuffle uses the same shuffle. */
function JavaRandom(seed) {
  const M = 0x5DEECE66Dn, MASK = (1n << 48n) - 1n;
  let s = (BigInt(seed) ^ M) & MASK;
  const next = (bits) => {
    s = (s * M + 0xBn) & MASK;
    return Number(BigInt.asIntN(32, s >> BigInt(48 - bits)));
  };
  return {
    nextFloat: () => next(24) / (1 << 24),
    nextInt: (n) => {
      if ((n & -n) === n) return Number((BigInt(n) * BigInt(next(31))) >> 31n);
      let b, v;
      do { b = next(31); v = b % n; } while (b - v + (n - 1) > 0x7fffffff);
      return v;
    },
  };
}

// ---------------------------------------------------------------- Bible

const files = {};
/** A text file: built into the page (the single-file index.html) or fetched from beside it. */
const getText = (name) => files[name] || (files[name] = document.getElementById('file-' + name)
  ? Promise.resolve(document.getElementById('file-' + name).textContent)
  : fetch(name).then((r) => {
  if (!r.ok) throw new Error(name + ' ' + r.status);
  return r.text();
}).catch((e) => { delete files[name]; throw e; }));

async function loadBible(translation) {
  const [body, dailyText, tagText] = await Promise.all([IDS[translation] + '.txt', 'daily.txt', 'tags.txt'].map(getText));
  delete files[IDS[translation] + '.txt']; // the parsed copy is enough (the browser caches the file)
  const book = [], chapter = [], verse = [], txt = [], codes = {}, chapterStart = NAMES.map(() => []);
  let b = -1, prev = null;
  const re = /^﻿?(\S+) (\d{1,3}):(\d{1,3})(.*)$/;
  const breathe = slicer(5);
  let seen = 0;
  for (const line of body.split('\n')) {
    if (!(++seen & 127)) await breathe();
    const m = re.exec(line.replace(/\r$/, ''));
    if (!m) continue;
    if (m[1] !== prev) { prev = m[1]; codes[prev] = ++b; }
    const t = m[4].trim();
    if (!t) continue; // verses the WEB leaves blank (e.g. Luke 17:36)
    const c = +m[2], cs = chapterStart[b];
    if (cs[c - 1] === undefined) cs[c - 1] = txt.length;
    book.push(b); chapter.push(c); verse.push(+m[3]); txt.push(t);
  }
  if (b + 1 !== NAMES.length) throw new Error('Expected 66 books, found ' + (b + 1));
  const B = { translation, abbr: ABBR[translation], title: TITLES[translation], count: txt.length, book, chapter, verse, text: txt, chapterStart, codes };
  B.chapterCount = (k) => chapterStart[k].length;
  B.chapterEnd = (k, ch) => (ch < chapterStart[k].length ? chapterStart[k][ch] : k + 1 < NAMES.length ? chapterStart[k + 1][0] : B.count);
  B.lastVerseNumber = (k, ch) => verse[B.chapterEnd(k, ch) - 1];
  B.indexOf = (k, ch, v) => {
    if (k < 0 || k >= NAMES.length || ch < 1 || ch > chapterStart[k].length) return -1;
    for (let i = chapterStart[k][ch - 1], e = B.chapterEnd(k, ch); i < e; i++) if (verse[i] === v) return i;
    return -1;
  };
  B.indexAtOrAfter = (k, ch, v) => {
    ch = Math.max(1, Math.min(ch, chapterStart[k].length));
    const e = B.chapterEnd(k, ch);
    for (let i = chapterStart[k][ch - 1]; i < e; i++) if (verse[i] >= v) return i;
    return Math.min(e, B.count - 1);
  };
  B.ref = (i) => (book[i] === PSALMS ? 'Psalm' : NAMES[book[i]]) + ' ' + chapter[i] + ':' + verse[i];
  let norm = null;
  B.search = async (needle, max, mask) => {
    if (!norm) {
      const breathe = slicer(6), a = [];
      for (let i = 0; i < txt.length; i++) {
        a.push(normalizeText(txt[i]));
        if (!(i & 255)) await breathe();
      }
      norm = a;
    }
    const found = [];
    let total = 0;
    for (let i = 0; i < B.count; i++) if ((!mask || mask[i]) && norm[i].includes(needle) && total++ < max) found.push(i);
    return { found, total };
  };
  B.daily = [];
  for (let line of dailyText.split('\n')) {
    line = line.trim();
    const m = /^(\S+) (\d+):(\d+)$/.exec(line);
    if (!m || line[0] === '#' || codes[m[1]] === undefined) continue;
    const i = B.indexOf(codes[m[1]], +m[2], +m[3]);
    if (i >= 0) B.daily.push(i);
  }
  if (!B.daily.length) B.daily.push(0);
  B.tags = await Tags(tagText, B, OT, breathe);
  return B;
}

// ---------------------------------------------------------------- reference search

const ALIAS = {};
('gn genesis,lv leviticus,nm numbers,dt deuteronomy,jdg judges,jgs judges,rth ruth,sm samuel,sa samuel,kgs kings,ki kings,' +
  'chr chronicles,ch chronicles,jb job,ps psalms,psa psalms,pss psalms,psm psalms,pr proverbs,prv proverbs,qoh ecclesiastes,' +
  'sos songofsolomon,sng songofsolomon,canticles songofsolomon,songofsongs songofsolomon,dn daniel,jl joel,ob obadiah,' +
  'zp zephaniah,zc zechariah,mt matthew,mtt matthew,mk mark,mrk mark,lk luke,jn john,jhn john,rm romans,co corinthians,' +
  'th thessalonians,ti timothy,tm timothy,php philippians,phm philemon,hb hebrews,jas james,jm james,pe peter,pt peter,' +
  'jd jude,rv revelation').split(',').forEach((p) => { const [a, n] = p.split(' '); ALIAS[a] = n; });
const squash = (s) => s.toLowerCase().replace(/[ .]/g, '');
const KEYS = NAMES.map(squash);
const REF = /^([1-3])?\s*([a-z][a-z .]*?)\.?\s*(?:(\d{1,3})(?:\s*[:.,\s]\s*(\d{1,3}))?)?$/;
function normalizeText(s) { return s.toLowerCase().replace(/[‘’]/g, "'").replace(/[“”]/g, '"'); }
const letterCount = (s) => (s.match(/\p{L}/gu) || []).length;

function matchBooks(num, name) {
  const rest = squash(name), exact = [], prefix = [];
  if (!rest) return exact;
  const alias = ALIAS[rest];
  KEYS.forEach((key, b) => {
    const numbered = key[0] >= '0' && key[0] <= '9', bare = numbered ? key.slice(1) : key;
    if (num && (!numbered || key[0] !== num)) return;
    if (bare === rest || (alias && bare === alias)) exact.push(b);
    else if (bare.startsWith(rest)) prefix.push(b);
  });
  return exact.concat(prefix);
}

function references(B, query) {
  const hits = [], m = REF.exec(query.toLowerCase().trim());
  if (!m) return hits;
  const ch = m[3] ? +m[3] : null, v = m[4] ? +m[4] : null, limit = ch === null ? 8 : 5;
  for (const b of matchBooks(m[1], m[2])) {
    if (hits.length >= limit) break;
    const name = b === PSALMS ? 'Psalm' : NAMES[b], chapters = B.chapterCount(b);
    if (ch === null) {
      hits.push({ book: b, index: -1, title: NAMES[b], subtitle: chapters === 1 ? '1 chapter' : chapters + ' chapters' });
      continue;
    }
    let c = ch, vs = v === null ? -1 : v;
    if (chapters === 1 && v === null) { vs = c; c = 1; } // "jude 5" means verse 5
    if (c < 1 || c > chapters) continue;
    if (vs < 0) {
      const first = B.chapterStart[b][c - 1];
      hits.push({ book: b, index: first, title: name + ' ' + c, subtitle: B.text[first] });
    } else {
      const i = B.indexOf(b, c, vs);
      if (i < 0) continue;
      hits.push({ book: b, index: i, title: chapters === 1 ? NAMES[b] + ' ' + vs : name + ' ' + c + ':' + vs, subtitle: B.text[i] });
    }
  }
  return hits;
}

// ---------------------------------------------------------------- background

/** The shared backdrop: a blending or plain gradient under rising blurred bubbles. */
const background = (() => {
  const cv = $('bg'), ctx = cv.getContext('2d', { alpha: false });
  const PACE = 1.6; // how fast the bubbles rise and sway
  const SCALE = .5; // everything here is soft, so half resolution looks the same and saves battery
  let style = COLORFUL, w = 0, h = 0, a = GRADIENTS[0][0], b = GRADIENTS[0][1], travel = 0, base = 0, last = 0;
  let blend = null, blendTo = GRADIENTS[0], held = null, bubbles = null, t0 = performance.now(), loop = 0, timeShift = 0, pace = 1;
  const mix = (p, q, t) => p.map((v, i) => Math.round(v + (q[i] - v) * t));
  const rgb = (c) => `rgb(${c[0]},${c[1]},${c[2]})`;
  const white = (v) => `rgba(255,255,255,${Math.round(clamp01(v) * 255) / 255})`;
  const same = (p, q) => p[0] === q[0] && p[1] === q[1] && p[2] === q[2];

  function size() {
    w = $('app').clientWidth; h = $('app').clientHeight;
    if (!w || !h) return;
    cv.width = Math.ceil(w * SCALE); cv.height = Math.ceil(h * SCALE);
    bubbles = makeBubbles();
    draw();
  }

  function sprite(r, stops, tint) {
    const c = document.createElement('canvas'), n = Math.max(2, Math.ceil(2 * r * SCALE));
    c.width = c.height = n;
    const g = c.getContext('2d'), grad = g.createRadialGradient(n / 2, n / 2, 0, n / 2, n / 2, n / 2);
    const fill = tint ? (v) => `rgba(${tint.join(',')},${Math.round(clamp01(v) * 255) / 255})` : white;
    for (const [at, al] of stops) grad.addColorStop(at, fill(al));
    g.fillStyle = grad;
    g.fillRect(0, 0, n, n);
    return { c, r };
  }

  function makeBubbles() {
    // Each theme's bubbles are white unless you pick a colour; a colour of your own shows a little stronger.
    const custom = style === CUSTOM, color = bubbleColor(style), own = custom || color !== DEF_BUBBLE;
    const tint = own ? rgbOf(color) : null, count = bubbleCount(style);
    const peak = own ? .3 : style === BLUR_LIGHT ? .9775 : .115;
    const rnd = JavaRandom(7), unit = Math.min(w, h), out = [];
    for (let i = 0; i < count; i++) {
      const o = {};
      o.depth = .25 + rnd.nextFloat() * .75;
      o.r = unit * (.04 + .16 * o.depth * rnd.nextFloat() + .03 * o.depth) * 2.4;
      o.x = rnd.nextFloat(); o.y = rnd.nextFloat();
      o.speed = 5 + 14 * o.depth;
      o.phase = rnd.nextFloat() * 6.283;
      o.sway = 6 + 10 * rnd.nextFloat();
      const al = peak * (.6 + .4 * rnd.nextFloat());
      o.sp = sprite(o.r, [[0, al], [.2, al * .88], [.4, al * .61], [.6, al * .32], [.8, al * .12], [1, 0]], tint);
      out.push(o);
    }
    return out;
  }

  function draw() {
    if (!w || !h) return;
    ctx.setTransform(SCALE, 0, 0, SCALE, 0, 0);
    const color = style === COLORFUL || style === CUSTOM;
    const g = color ? ctx.createLinearGradient(0, 0, w, h) : ctx.createLinearGradient(0, 0, w * .35, h);
    if (style === CUSTOM) { const [p, q] = customEnds(customBg()); g.addColorStop(0, rgb(p)); g.addColorStop(1, rgb(q)); }
    else if (color) { g.addColorStop(0, rgb(a)); g.addColorStop(1, rgb(b)); }
    else (style === BLUR_DARK ? ['#2A2C31', '#17181B', '#0A0A0C'] : ['#FCFCFD', '#EFF1F4', '#E0E3E8'])
      .forEach((c, i) => g.addColorStop(i / 2, c));
    ctx.fillStyle = g;
    ctx.fillRect(0, 0, w, h);
    const time = (performance.now() - t0) / 1000 * PACE * pace + timeShift;
    const put = (s, x, y) => ctx.drawImage(s.c, x - s.r, y - s.r, 2 * s.r, 2 * s.r);
    for (const o of bubbles || []) {
      const span = h + 2 * o.r;
      let y = (o.y * span - time * o.speed - travel * o.depth * h * .35) % span;
      if (y < 0) y += span;
      put(o.sp, o.x * w + Math.sin(time * .35 + o.phase) * o.sway, y - o.r);
    }
  }

  function frame() {
    loop = requestAnimationFrame(frame);
    draw();
  }

  let themeTimer = 0;
  function browserColor() { // the phone browser's own bar picks up the top of the backdrop
    clearTimeout(themeTimer);
    themeTimer = setTimeout(() => {
      const m = document.querySelector('meta[name=theme-color]');
      if (m) m.content = style === COLORFUL ? rgb(a) : style === CUSTOM ? rgb(customEnds(customBg())[0]) : style === BLUR_DARK ? '#2A2C31' : '#FCFCFD';
    }, 120);
  }

  return {
    setStyle(s) {
      if (blend) blend.cancel();
      blend = held = null;
      style = s; travel = base = last = 0; a = GRADIENTS[0][0]; b = GRADIENTS[0][1]; t0 = performance.now(); timeShift = 0; pace = bubbleSpeed(s);
      size();
      browserColor();
      cancelAnimationFrame(loop);
      if (transitionsOn()) frame();
    },
    resize: size,
    /** The custom colours or bubbles changed: draw them now, keeping the bubbles where they are. */
    restyle() {
      const p = bubbleSpeed(style);
      if (p !== pace) { timeShift += (performance.now() - t0) / 1000 * PACE * pace; t0 = performance.now(); pace = p; }
      bubbles = makeBubbles();
      browserColor();
      draw();
    },
    startSegment() { base += last; last = 0; },
    // A sideways swipe between screens: the colours follow the finger to the next screen's palette.
    hold() {
      const blending = blend && blend.running;
      if (blending) blend.cancel();
      held = { a, b, base, last, back: blending ? blendTo : [a, b], to: null };
    },
    drag(t) {
      if (!held || !held.to || style !== COLORFUL) return;
      a = mix(held.a, held.to[0], t);
      b = mix(held.b, held.to[1], t);
      if (!transitionsOn()) draw();
    },
    /** The swipe is over: on to the new screen's colours, or back to what there was. */
    release(there) {
      const g = held;
      held = null;
      if (!g) return;
      if (!there) { base = g.base; last = g.last; travel = base + last; }
      const to = there ? g.to : g.back;
      if (to) this.animateTo(to);
    },
    update(from, to, t, tr) {
      if (held) return; // a sideways swipe has the colours
      last = tr;
      travel = base + tr;
      const blending = blend && blend.running;
      if (style === COLORFUL && !(blending && t === 0)) {
        if (blending) blend.cancel();
        a = mix(from[0], to[0], t);
        b = mix(from[1], to[1], t);
        browserColor();
      }
      if (!transitionsOn()) draw();
    },
    animateTo(p) {
      if (held) { held.to = p; return; }
      blendTo = p;
      if (style !== COLORFUL || (same(a, p[0]) && same(b, p[1]))) return;
      if (blend) blend.cancel();
      if (!transitionsOn()) { a = p[0]; b = p[1]; browserColor(); draw(); return; }
      const a0 = a, b0 = b;
      // ValueAnimator's default interpolator is accelerate-decelerate.
      blend = tween(450, (t) => Math.cos((t + 1) * Math.PI) / 2 + .5, (t) => {
        a = mix(a0, p[0], t); b = mix(b0, p[1], t);
        browserColor();
      });
    },
  };
})();

// ---------------------------------------------------------------- your notes

/** What you've written about verses, by the same ids as likes (so they follow you between translations). */
const myNotes = (() => {
  let m = {};
  try { m = JSON.parse(prefs.getStr('my_notes') || '{}') || {}; } catch (e) { /* damaged: start over */ }
  return {
    get: (k) => (m[k] && typeof m[k].t === 'string' ? m[k].t : ''),
    has: (k) => !!(m[k] && m[k].t),
    /** Saves a note (an empty one removes it). Whether anything changed. */
    set(k, t) {
      t = t.replace(/\s+$/, '').replace(/^\s*\n/, '');
      if (t === ((m[k] && m[k].t) || '')) return false;
      if (t.trim()) m[k] = { t, at: Date.now() }; else delete m[k];
      prefs.put({ my_notes: JSON.stringify(m) });
      return true;
    },
    count: () => Object.keys(m).filter((k) => m[k] && m[k].t).length,
    /** [id, written (ms), text] for every note, the newest first. */
    all: () => Object.keys(m).filter((k) => m[k] && m[k].t).map((k) => [+k, +m[k].at || 0, m[k].t])
      .sort((a, b) => b[1] - a[1] || a[0] - b[0]),
    export() {
      return JSON.stringify({
        app: 'Verse Feed', type: 'notes', version: 1,
        notes: this.all().map(([k, at, t]) => ({ ref: likes.ref(k), book: (k >> 16) + 1, chapter: k >> 8 & 255, verse: k & 255, text: t, written: at })),
      }, null, 2);
    },
    /** Adds a file's notes; a note you already have on a verse is kept as it is. [added, kept], or null if it isn't one. */
    import(json, B, now) {
      let o;
      try { o = JSON.parse(json); } catch (e) { return null; }
      if (!o || o.type !== 'notes' || !Array.isArray(o.notes)) return null;
      let added = 0, kept = 0;
      const int = (v) => (Number.isInteger(v) ? v : 0);
      for (const v of o.notes) {
        if (!v || typeof v !== 'object' || typeof v.text !== 'string' || !v.text.trim()) continue;
        const b = int(v.book) - 1, c = int(v.chapter), n = int(v.verse);
        if (b < 0 || b >= NAMES.length || c < 1 || c > B.chapterCount(b) || n < 1) continue;
        let last = B.lastVerseNumber(b, c); // the translations differ only in Romans 14 and 16
        if (b === 44) last = Math.max(last, c === 14 ? 26 : c === 16 ? 27 : 0);
        if (n > last) continue;
        const k = b << 16 | c << 8 | n;
        if (m[k] && m[k].t) { kept++; continue; }
        m[k] = { t: v.text.slice(0, 20000).replace(/\s+$/, ''), at: v.written > 0 && v.written <= now ? Math.floor(v.written) : now };
        added++;
      }
      if (added) prefs.put({ my_notes: JSON.stringify(m) });
      return [added, kept];
    },
  };
})();

// ---------------------------------------------------------------- likes

/** The verses you've liked, by book, chapter and verse, with when each was saved (as on Android). */
const likes = (() => {
  const saved = new Map();
  for (const part of prefs.getStr('likes').split(';')) {
    const m = /^(\d+)=(\d+)$/.exec(part);
    if (m) saved.set(+m[1], +m[2]);
  }
  const store = () => prefs.put({ likes: [...saved].map(([k, t]) => k + '=' + t).join(';') });
  const id = (b, c, v) => b << 16 | c << 8 | v;
  const ref = (k) => (k >> 16 === PSALMS ? 'Psalm' : NAMES[k >> 16]) + ' ' + (k >> 8 & 255) + ':' + (k & 255);
  const newestFirst = () => [...saved.keys()].sort((x, y) => saved.get(y) - saved.get(x) || x - y);
  return {
    ref, newestFirst,
    idOf: (B, i) => id(B.book[i], B.chapter[i], B.verse[i]),
    indexIn: (B, k) => B.indexOf(k >> 16, k >> 8 & 255, k & 255),
    count: () => saved.size,
    time: (k) => saved.get(k) || 0,
    add(k, t) { if (!saved.has(k)) { saved.set(k, t); store(); } },
    remove(k) { if (saved.delete(k)) store(); },
    export: () => JSON.stringify({
      app: 'Verse Feed', type: 'saved-verses', version: 1,
      verses: newestFirst().map((k) => ({ ref: ref(k), book: (k >> 16) + 1, chapter: k >> 8 & 255, verse: k & 255, saved: saved.get(k) })),
    }, null, 2),
    /** Adds a file's verses; nothing already saved changes. [added, already saved], or null if it isn't one. */
    import(json, B, now) {
      let o;
      try { o = JSON.parse(json); } catch (e) { return null; }
      if (!o || o.type !== 'saved-verses' || !Array.isArray(o.verses)) return null;
      let added = 0, had = 0;
      const int = (v) => (Number.isInteger(v) ? v : 0);
      for (const v of o.verses) {
        if (!v || typeof v !== 'object' || saved.size >= 31200) continue;
        const b = int(v.book) - 1, c = int(v.chapter), n = int(v.verse);
        if (b < 0 || b >= NAMES.length || c < 1 || c > B.chapterCount(b) || n < 1) continue;
        let last = B.lastVerseNumber(b, c); // the translations differ only in Romans 14 and 16
        if (b === 44) last = Math.max(last, c === 14 ? 26 : c === 16 ? 27 : 0);
        if (n > last) continue;
        const k = id(b, c, n);
        if (saved.has(k)) { had++; continue; }
        saved.set(k, v.saved > 0 && v.saved <= now ? Math.floor(v.saved) : now);
        added++;
      }
      if (added) store();
      return [added, had];
    },
  };
})();

/** A day of the phone's own calendar, as a whole number (days since 1 January 1970). */
const dayNumber = (d) => Math.round(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()) / 864e5);

/** The days the app was opened, for the streak. */
const streak = (() => {
  const days = new Set();
  for (const p of prefs.getStr('days_opened').split(',')) if (/^\d+$/.test(p)) days.add(+p);
  const store = () => prefs.put({ days_opened: [...days].sort((a, b) => a - b).join(',') });
  return {
    /** Counts today. True if it wasn't yet. */
    mark() {
      const t = dayNumber(new Date());
      if (days.has(t)) return false;
      days.add(t);
      store();
      return true;
    },
    has: (d) => days.has(d),
    count: () => days.size,
    first: () => (days.size ? Math.min(...days) : dayNumber(new Date())),
    /** Days in a row up to today (or up to yesterday, until today is counted). */
    current() {
      let d = dayNumber(new Date()), n = 0;
      if (!days.has(d)) d--;
      while (days.has(d - n)) n++;
      return n;
    },
    longest() {
      let best = 0;
      for (const d of days) {
        if (days.has(d - 1)) continue;
        let n = 1;
        while (days.has(d + n)) n++;
        best = Math.max(best, n);
      }
      return best;
    },
  };
})();

/**
 * What you did each day, for the streak calendar: verses read for the first time, seconds in the
 * app, and how many verses you'd read in all by the end of the day (-1: none read that day).
 * Time comes from when the app came on screen and when it left: the difference is added to the
 * day's total (split at midnight) and the time it came on screen is then forgotten, so only the
 * totals are ever kept.
 */
const dayLog = (() => {
  const m = new Map(); // day -> [verses, seconds, read in all]
  for (const p of prefs.getStr('day_stats').split(';')) {
    const x = /^(\d+):(\d+):(\d+)(?::(-?\d+))?$/.exec(p);
    if (x) m.set(+x[1], [+x[2], +x[3], x[4] === undefined ? -1 : +x[4]]);
  }
  const store = () => prefs.put({ day_stats: [...m].sort((a, b) => a[0] - b[0]).map(([d, o]) => d + ':' + o.join(':')).join(';') });
  const at = (d) => { let o = m.get(d); if (!o) m.set(d, o = [0, 0, -1]); return o; };
  let since = 0; // when the app came on screen (ms), until it's added to the totals
  const exit = () => {
    if (!since) return;
    let a = since;
    const end = Date.now();
    since = 0;
    while (a < end) {
      const d = new Date(a), b = Math.min(end, new Date(d.getFullYear(), d.getMonth(), d.getDate() + 1).getTime());
      at(dayNumber(d))[1] += Math.round((b - a) / 1000);
      a = b;
    }
    store();
  };
  return {
    /** [verses read that day, seconds in the app, verses read in all by the end of it]. */
    get(d) {
      const o = m.get(d) || [0, 0, -1];
      let all = o[2];
      if (all < 0) { // nothing read that day: as it was after the last day something was
        let best = -1;
        all = 0;
        for (const [k, x] of m) if (k < d && x[2] >= 0 && k > best) { best = k; all = x[2]; }
      }
      return [o[0], o[1], all];
    },
    /** A verse read for the first time; `all`: verses read in all now. */
    verse(all) { const o = at(dayNumber(new Date())); o[0]++; o[2] = all; store(); },
    /** Reading progress was cleared: from today it counts from nothing. */
    cleared() { at(dayNumber(new Date()))[2] = 0; store(); },
    /** The first day anything was counted (today if nothing was yet). */
    first: () => (m.size ? Math.min(...m.keys()) : dayNumber(new Date())),
    enter() { if (!since) since = Date.now(); },
    exit,
    /** Counts the time so far (to show it) and carries on. */
    flush() { if (since) { exit(); since = Date.now(); } },
  };
})();

/**
 * How often you've seen each topic, day by day, for the recap's most viewed topics: a verse on screen
 * counts once for each of its topics. Stored as "day:tag.count,tag.count;…" (topics are the same in
 * both translations).
 */
const topicViews = (() => {
  const m = new Map(); // day -> Map(tag -> count)
  for (const p of prefs.getStr('topic_views').split(';')) {
    const x = /^(\d+):(.+)$/.exec(p);
    if (!x) continue;
    const d = new Map();
    for (const q of x[2].split(',')) { const y = /^(\d+)\.(\d+)$/.exec(q); if (y) d.set(+y[1], +y[2]); }
    m.set(+x[1], d);
  }
  let timer = 0;
  const store = () => {
    clearTimeout(timer);
    timer = 0;
    prefs.put({ topic_views: [...m].sort((a, b) => a[0] - b[0]).map(([d, t]) => d + ':' + [...t].map(([k, c]) => k + '.' + c).join(',')).join(';') });
  };
  return {
    /** Verse i came on screen. */
    saw(B, i) {
      const T = B.tags, day = dayNumber(new Date());
      let d = m.get(day);
      if (!d) m.set(day, d = new Map());
      for (let j = 0; j < PER_VERSE; j++) {
        const t = T.get(i, j);
        if (t < 0) break;
        if (t < T.messages) d.set(t, (d.get(t) || 0) + 1);
      }
      if (!timer) timer = setTimeout(store, 3000);
    },
    flush() { if (timer) store(); },
    /** [[tag, views]] from that day on, the most first. */
    since(from) {
      const c = new Map();
      for (const [day, d] of m) if (day >= from) for (const [t, n] of d) c.set(t, (c.get(t) || 0) + n);
      return [...c].sort((a, b) => b[1] - a[1] || a[0] - b[0]);
    },
  };
})();

/**
 * The verses you've read, by book, chapter and verse number, so both translations share them. Each
 * chapter is a row of hex digits: digit k holds verses 4k+1 to 4k+4, the lowest bit first.
 */
const reading = (() => {
  const chapters = new Map(); // book * 256 + chapter -> digits
  for (const part of prefs.getStr('read_verses').split(';')) {
    const m = /^(\d+)\.(\d+)=([0-9a-f]+)$/.exec(part);
    if (m) chapters.set(+m[1] * 256 + +m[2], [...m[3]].map((c) => parseInt(c, 16)));
  }
  let total = -1, totalOf = null;
  const store = () => prefs.put({ read_verses: [...chapters].map(([k, d]) => (k >> 8) + '.' + (k & 255) + '=' +
    d.map((x) => x.toString(16)).join('').replace(/0+$/, '')).filter((s) => !s.endsWith('=')).join(';') });
  const has = (b, c, v) => { const d = chapters.get(b * 256 + c); return !!d && ((d[(v - 1) >> 2] || 0) >> ((v - 1) & 3) & 1) === 1; };
  const R = {
    has: (B, i) => has(B.book[i], B.chapter[i], B.verse[i]),
    /** Counts verse i as read. */
    mark(B, i) {
      const b = B.book[i], c = B.chapter[i], v = B.verse[i];
      if (has(b, c, v)) return;
      let d = chapters.get(b * 256 + c);
      if (!d) chapters.set(b * 256 + c, d = []);
      while (d.length <= (v - 1) >> 2) d.push(0);
      d[(v - 1) >> 2] |= 1 << ((v - 1) & 3);
      if (totalOf === B) total++;
      store();
      dayLog.verse(R.total(B));
    },
    /** How many verses of this translation you've read. */
    total(B) {
      if (totalOf !== B) {
        totalOf = B;
        total = 0;
        for (let i = 0; i < B.count; i++) if (R.has(B, i)) total++;
      }
      return total;
    },
    /** [read, verses] for each book. */
    books(B) {
      const out = NAMES.map(() => [0, 0]);
      for (let i = 0; i < B.count; i++) { const o = out[B.book[i]]; o[1]++; if (R.has(B, i)) o[0]++; }
      return out;
    },
    clear() { chapters.clear(); total = 0; store(); dayLog.cleared(); },
  };
  return R;
})();

/** A bar's share, with a sliver showing once there is anything at all. */
const shown = (share) => (share > 0 ? Math.max(share, .015) : 0);

/** A share as a percentage: tenths below 10%, and never rounded up to 100. */
function percent(part, whole) {
  if (!part || !whole) return '0%';
  const p = 100 * part / whole;
  if (part === whole) return '100%';
  return (p < 10 ? Math.max(.1, Math.floor(p * 10) / 10) : Math.min(99, Math.floor(p))) + '%';
}

// ---------------------------------------------------------------- notes

/**
 * The notes behind each verse's info button (notes.txt, made by notes/make-notes.mjs): the Tyndale Open
 * Study Notes, and each translation's own footnotes. Loaded the first time a verse's notes are opened.
 */
const notes = (() => {
  let data = null, loading = null;
  const at = (c, v) => c * 1000 + v;
  async function load(codes) {
    const body = await getText('notes.txt');
    delete files['notes.txt'];
    const d = { study: NAMES.map(() => new Map()), passages: NAMES.map(() => []), foot: [NAMES.map(() => new Map()), NAMES.map(() => new Map())] };
    const breathe = slicer(5), re = /^(\S+) (\d+):(\d+)(?:-(?:(\d+):)?(\d+))?$/;
    let n = 0;
    for (const line of body.split('\n')) {
      if (!(++n & 511)) await breathe();
      if (!line || line[0] === '#') continue;
      const [src, ref, s] = line.replace(/\r$/, '').split('\t'), m = re.exec(ref || ''), b = m && codes[m[1]];
      if (b === undefined || b === null || !s) continue;
      const c = +m[2], v = +m[3], add = (map) => { const a = map.get(at(c, v)); if (a) a.push(s); else map.set(at(c, v), [s]); };
      if (src === 'W' || src === 'B') add(d.foot[src === 'W' ? 0 : 1][b]);
      else if (src === 'T' && m[5] === undefined) add(d.study[b]);
      else if (src === 'T') d.passages[b].push({ from: at(c, v), to: at(m[4] ? +m[4] : c, +m[5]), s, label: c + ':' + v + '–' + (m[4] ? m[4] + ':' : '') + m[5] });
    }
    return d;
  }
  return {
    /** { foot, study }: the translation's footnotes on verse i, and Tyndale's notes on it. A verse without a
     *  note of its own gets the note on the shortest passage it's in, headed by that passage. */
    async of(B, i) {
      if (!data) data = await (loading || (loading = load(B.codes).catch((e) => { loading = null; throw e; })));
      const b = B.book[i], k = at(B.chapter[i], B.verse[i]);
      let study = data.study[b].get(k);
      if (!study) {
        let best = null;
        for (const p of data.passages[b]) if (p.from <= k && k <= p.to && (!best || p.to - p.from < best.to - best.from)) best = p;
        study = best ? ['<b>' + best.label + '</b> ' + best.s] : [];
      }
      return { foot: data.foot[B.translation][b].get(k) || [], study };
    },
  };
})();

const HEART = 'M12,21.35l-1.45,-1.32C5.4,15.36 2,12.28 2,8.5 2,5.42 4.42,3 7.5,3c1.74,0 3.41,0.81 4.5,2.09C13.09,3.81 14.76,3 16.5,3 19.58,3 22,5.42 22,8.5c0,3.78 -3.4,6.86 -8.55,11.54z';

/** The heart icon: an outline that fills in solid. on: 0..1, may overshoot. */
function heartIcon(size) {
  const e = el('hicon', null, { width: size + 'px', height: size + 'px' });
  e.innerHTML = '<svg viewBox="0 0 24 24" aria-hidden="true"><path class="ho" d="' + HEART + '" transform="translate(12 12.2) scale(.91) translate(-12 -12.2)"/><path class="hf" d="' + HEART + '"/></svg>';
  const [line, solid] = e.querySelectorAll('path');
  let on = 0, anim = null;
  const show = (v) => {
    on = v;
    line.style.display = v < 1 ? '' : 'none';
    solid.style.display = v > .01 ? '' : 'none';
    solid.setAttribute('transform', 'translate(12 12.5) scale(' + v + ') translate(-12 -12.5)');
  };
  show(0);
  return {
    el: e,
    set(v) { if (anim) anim.cancel(); show(v ? 1 : 0); },
    animate(v) {
      if (anim) anim.cancel();
      if (!transitionsOn()) { show(v ? 1 : 0); return; }
      const from = on, to = v ? 1 : 0;
      anim = tween(v ? 380 : 200, v ? overshoot(3) : decel(1.6), (t) => show(from + (to - from) * t));
    },
  };
}

// ---------------------------------------------------------------- app state

const app = $('app'), root = $('root'), navEl = $('nav'), panels = $('panels'), covers = $('covers');
let linkedFrom = READ; // the feed a note's link was followed from: Back returns to it
let bible = null, screen = LOADING, shownScreen = LOADING, feedMode = READ, browseBook = -1, browseReturn = HOME;
let savedQuery = '';
let savedOrder = null, savedTop = -1, savedScroll = null, heartTilt = 0;
let shuffle = null, homeShuffle = null, algorithmStatus = null, navDir = 1, navKeepBar = false, navVertical = false, navActive = -1;
let outgoing = null, current = null, cascadeIndex = 0, homeScroll = null, pendingHomeScroll = 0, gear = null;
let homeStats = null, progressStatus = null;
let settings = null, translationStatus = null, translationGen = 0, searchGen = 0, cover = null;
let feedWidth = 0, feed = null;
/**
 * A sideways swipe under way. The next screen is built when it starts, beside the one on screen, and
 * both follow the finger like pages on a strip; letting go early puts everything back.
 */
let swipe = null;

const bgStyle = () => prefs.get('bg_style', COLORFUL);
// Custom: one colour of your own for the background. Every theme has bubbles of your own colour, speed
// and number, each theme its own (Custom's keys have no suffix; they were there first).
const DEF_BG = 0x312E81, DEF_BUBBLE = 0xFFFFFF;
const customBg = () => prefs.get('custom_bg', DEF_BG);
const bubbleKey = (k, s) => (s === CUSTOM ? k : k + '_' + s);
const bubbleColor = (s) => prefs.get(bubbleKey('bubble_color', s), DEF_BUBBLE);
const bubbleSpeed = (s) => prefs.get(bubbleKey('bubble_speed', s), 100) / 100;
const bubbleCount = (s) => prefs.get(bubbleKey('bubble_amount', s), 14);
const rgbOf = (n) => [(n >> 16) & 255, (n >> 8) & 255, n & 255];
const hexOf = (n) => '#' + (n & 0xFFFFFF).toString(16).padStart(6, '0');
/** WCAG relative luminance, 0 (black) to 1 (white). */
function luminance(n) {
  const [r, g, b] = rgbOf(n).map((v) => { v /= 255; return v <= .03928 ? v / 12.92 : ((v + .055) / 1.055) ** 2.4; });
  return .2126 * r + .7152 * g + .0722 * b;
}
/** Dark words read better than white ones on this colour. */
const lightColor = (n) => luminance(n) > .36;
const isNight = () => { const s = bgStyle(); return s === CUSTOM ? !lightColor(customBg()) : s !== BLUR_LIGHT; };
/** The custom background's two ends: a little lighter at the top left, a little darker at the bottom right. */
function customEnds(n) {
  const c = rgbOf(n), up = c.map((v) => Math.round(v + (255 - v) * .1)), down = c.map((v) => Math.round(v * .72));
  return [up, down];
}
const gradient = (v) => GRADIENTS[v % GRADIENTS.length];
const C = { text: 'var(--text)', sub: 'var(--sub)' };

function dailyIndex() {
  const d = new Date();
  const day = Math.round(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()) / 864e5), n = bible.daily.length;
  return bible.daily[((day % n) + n) % n];
}

/** Shuffle as it was left, with the verses ahead chosen from the likes there are now. */
function ensureShuffle() {
  if (!shuffle) shuffle = loadShuffle();
  shuffle.setLikes(learnedFrom());
}

function loadShuffle() {
  let seed = prefs.getStr('shuffle_seed');
  if (!/^-?\d+$/.test(seed)) {
    const r = crypto.getRandomValues(new Uint32Array(2));
    seed = String(BigInt.asIntN(64, ((BigInt(r[0]) << 32n) | BigInt(r[1])) | 1n));
    prefs.put({ shuffle_seed: seed });
  }
  const n = bible.count, o = Array.from({ length: n }, (_, i) => i), r = JavaRandom(seed);
  for (let i = n - 1; i > 0; i--) {
    const j = r.nextInt(i + 1), t = o[i];
    o[i] = o[j]; o[j] = t;
  }
  const algorithm = Algorithm(bible.tags, Math.random), list = prefs.getStr('shuffle_feed');
  if (!list) { // from before there was an algorithm: Shuffle was this order, up to shuffle_pos
    const pos = Math.max(0, Math.min(n - 1, prefs.get('shuffle_pos', 0))), first = Math.max(0, pos + 1 - REMEMBER);
    return ShuffleFeed(algorithm, o, first, o.slice(first, pos + 1), pos + 1);
  }
  const kept = list.split(',').map((k) => bible.indexAtOrAfter(k >> 16, k >> 8 & 255, k & 255));
  return ShuffleFeed(algorithm, o, prefs.get('shuffle_first', 0), kept, prefs.get('shuffle_next', 0));
}

/** Remembers the verses seen in Shuffle (by book, chapter and verse, like the likes). */
function saveShuffle(place) {
  const to = shuffle.seen(), from = Math.max(shuffle.first, Math.min(place, to + 1 - REMEMBER)), ids = [];
  for (let k = from; k <= to; k++) ids.push(likes.idOf(bible, shuffle.at(k)));
  prefs.put({ shuffle_feed: ids.join(','), shuffle_first: from, shuffle_next: shuffle.next() });
}

async function share(i) {
  const body = '“' + bible.text[i] + '”\n— ' + bible.ref(i) + ' (' + bible.abbr + ')';
  if (navigator.share) {
    try { await navigator.share({ text: body }); return; } catch (e) { if (e && e.name === 'AbortError') return; }
  }
  try { await navigator.clipboard.writeText(body); toast('Verse copied'); } catch (e) { toast('Sharing isn’t available here'); }
}

function toast(s) {
  const t = el('toast');
  t.setAttribute('role', 'status');
  t.textContent = s;
  covers.appendChild(t);
  t.animate([{ opacity: 0 }, { opacity: 1 }], { duration: 150 });
  setTimeout(() => { t.animate([{ opacity: 1 }, { opacity: 0 }], { duration: 200, fill: 'forwards' }).onfinish = () => t.remove(); }, 1800);
}

// ---------------------------------------------------------------- screen changes

/** Starts a new screen. The old one is kept in its layer for runTransition to slide away. */
function clearScreen() {
  if (swipe) { // the old screen stays where it is and slides with the finger
    shownScreen = screen;
    feed = null;
    current = { view: el('layer'), bar: null };
    root.appendChild(current.view);
    return;
  }
  if (document.activeElement && document.activeElement !== document.body) document.activeElement.blur();
  const anim = transitionsOn() && navDir !== NAV_NONE && shownScreen !== LOADING && screen !== LOADING && current;
  shownScreen = screen;
  if (outgoing) { outgoing.remove(); outgoing = null; }
  if (feed) { feed.destroy(); feed = null; }
  const old = current;
  if (old) {
    if (old.bar) {
      if (anim && !navKeepBar) { stay(old.bar); old.view.appendChild(old.bar); } else old.bar.remove();
    }
    if (anim) { stay(old.view); outgoing = old.view; outgoing.inert = true; } else old.view.remove();
  }
  if (!anim) { navDir = 1; navKeepBar = false; navVertical = false; }
  current = { view: el('layer'), bar: null };
  root.appendChild(current.view);
  saveScreen();
}

/** Freezes a view where a running animation has got to. */
function stay(v) {
  for (const a of v.getAnimations()) {
    try { a.commitStyles(); } catch (e) { /* not rendered */ }
    a.cancel();
  }
}

/** Call once a screen's views are in place: slides the new screen in as the old one slides out. */
function runTransition() {
  if (swipe) { placeSwipe(); return; }
  updateNavBar();
  const old = outgoing, dir = navDir, keepBar = navKeepBar, vertical = navVertical;
  navDir = 1; navKeepBar = false; navVertical = false;
  if (!old) return;
  const span = vertical ? root.clientHeight : root.clientWidth, fade = dir === 0, ms = fade ? 200 : 300;
  const at = (d) => (vertical ? `translateY(${d}px)` : `translateX(${d}px)`);
  for (const v of [current.view, keepBar ? null : current.bar]) {
    if (!v) continue;
    if (fade) v.animate([{ opacity: 0 }, { opacity: 1 }], { duration: ms, delay: 120, easing: PUSH, fill: 'backwards' });
    else v.animate([{ transform: at(dir * span) }, { transform: at(0) }], { duration: ms, easing: PUSH });
  }
  const from = getComputedStyle(old).transform;
  const a = fade ? old.animate([{ opacity: 1 }, { opacity: 0 }], { duration: 120, easing: PUSH, fill: 'forwards' })
    : old.animate([{ transform: from === 'none' ? at(0) : from }, { transform: at(-dir * span) }], { duration: ms, easing: PUSH, fill: 'forwards' });
  a.onfinish = () => { old.remove(); if (outgoing === old) outgoing = null; };
}

function showLoading() {
  screen = LOADING;
  clearScreen();
  const s = el('spin');
  s.innerHTML = '<svg viewBox="0 0 48 48"><circle cx="24" cy="24" r="18"/></svg>';
  s.setAttribute('role', 'progressbar');
  current.view.appendChild(s);
}

function addStatusScrim() { current.view.appendChild(el('scrim')); }

function showHome() {
  finishSwipe();
  screen = HOME;
  clearScreen();
  const scroll = el('scroll'), col = el('col home');
  scroll.appendChild(col);

  const now = new Date(), fmt = (o) => now.toLocaleDateString(undefined, o);
  const today = fmt({ weekday: 'long' }) + ', ' + fmt({ month: 'long' }) + ' ' + now.getDate();
  col.appendChild(text(today.toLocaleUpperCase(), 12, { color: C.sub, bold: true, ls: .08, mb: 8 }));

  const title = text('Verse Feed', 32, { color: C.text, bold: true, cls: 'grow' });
  gear = el('gear frost');
  const spin = el('');
  spin.style.height = '100%';
  spin.innerHTML = svg('settings');
  gear.appendChild(spin);
  gear.spin = spin;
  spin.style.transform = settings ? 'rotate(90deg)' : '';
  tap(gear, 'Settings', () => { bump(gear); turnGear(true, true); openSettings(); });
  const row = el('row', [title, streakPill(), el('', null, { width: '10px', flex: 'none' }), gear], { margin: '2px 0 18px', minHeight: '44.19px', flex: 'none' });
  col.appendChild(row);

  const daily = dailyIndex(), words = bible.text[daily];
  const votd = text(joinLines(words, breakLines(words, 21, root.getBoundingClientRect().width - 2 * 20.19 - 2 * 22.1, { best: true })), 21, { serif: true, line: 81, mb: 12 });
  votd.inner.style.whiteSpace = 'pre';
  // Today's verse can be liked here too: with its heart, or a double tap anywhere on the card.
  const dailyId = likes.idOf(bible, daily), heart = heartIcon(21);
  const likeDaily = (on) => {
    if (on === !!likes.time(dailyId)) return;
    if (on) likes.add(dailyId, Date.now()); else likes.remove(dailyId);
    heart.animate(on);
    likeBtn.setAttribute('aria-pressed', on);
    likeBtn.setAttribute('aria-label', on ? 'Unlike' : 'Like');
    if (savedRow) savedRow.lastChild.set(likes.count() ? countOf(likes.count()) : 'Double-tap a verse');
  };
  const likeBtn = tap(el('like', [heart.el], { background: 'rgba(255,255,255,.2)', color: '#fff' }), 'Like', () => {
    bump(likeBtn);
    likeDaily(!likes.time(dailyId));
  });
  heart.set(!!likes.time(dailyId));
  likeBtn.setAttribute('aria-pressed', !!likes.time(dailyId));
  if (likes.time(dailyId)) likeBtn.setAttribute('aria-label', 'Unlike');
  const gap8 = () => el('', null, { width: '8px' });
  const card = diagonal(el('card', [
    text('VERSE OF THE DAY', 12, { color: 'rgba(255,255,255,.8)', bold: true, ls: .12, mb: 12 }),
    votd,
    text(bible.ref(daily), 15, { bold: true, mb: 16 }),
    el('pills', [pill('Read in context', 'rgba(255,255,255,.2)', '#fff', openDaily), gap8(), likeBtn, gap8(),
      pill('Share', 'rgba(255,255,255,.2)', '#fff', () => share(daily))]),
  ], { marginBottom: '20px', flex: 'none', position: 'relative' }));
  onDoubleTap(card, () => {
    if (navigator.vibrate) { try { navigator.vibrate(15); } catch (e) { /* not allowed here */ } }
    popHeartIn(card, card.offsetWidth - 22 - 38, 6 - 38, false);
    likeDaily(true); // like the feed: a double tap only ever likes
  });
  col.appendChild(card);

  const pos = prefs.get('read_pos', -1), started = pos >= 0 && pos < bible.count;
  col.appendChild(action(started ? 'Continue reading' : 'Start reading',
    started ? bible.ref(pos) : 'Genesis 1:1, one verse at a time', () => showFeed(READ, started ? pos : 0)));
  col.appendChild(progressTile());
  homeShuffle = null;
  const topicsRow = action('Topics', topicsSubtitle(), () => showTopics());
  col.appendChild(topicsRow);
  // Saved verses and your notes, side by side.
  const n = likes.count();
  const savedRow = action('Saved verses', n ? countOf(n) : 'Double-tap a verse', () => { savedTop = -1; savedQuery = ''; showSaved(); });
  const notes = myNotes.count();
  const notesRow = action('Your notes', notes ? noteCount(notes) : 'Tap the pencil', () => { notesTop = -1; notesQuery = ''; showNotes(); });
  for (const r of [savedRow, notesRow]) Object.assign(r.style, { flex: '1 1 0', minWidth: '0', marginBottom: '0' });
  const pair = el('row', [savedRow, notesRow], { gap: '10px', alignItems: 'stretch', marginBottom: '10px', flex: 'none' });
  col.appendChild(pair);
  homeTour = { topics: topicsRow, pair };
  col.appendChild(el('grow'));

  const IDLE = 'Swipe up to read today’s verse in context';
  const arrow = el('arrow');
  arrow.innerHTML = '<svg viewBox="0 0 10 9"><path d="M1 8.2L5 .9 9 8.2"/></svg>';
  if (transitionsOn()) arrow.classList.add('bob');
  const hintText = text(IDLE, 13, { color: C.sub, bold: true });
  const hint = el('hint', [arrow, hintText], { marginTop: '28px', flex: 'none' });
  col.appendChild(hint);
  pullPastBottom(scroll, col, (p) => {
    hint.style.transform = `scale(${1 + .08 * Math.min(1, p)})`;
    hintText.set(p >= 1 ? 'Release to open today’s verse' : IDLE);
    hintText.style.color = p >= 1 ? C.text : C.sub;
  }, openDaily);
  col.appendChild(text(bible.title + ' (' + bible.abbr + ') · Public domain · eBible.org', 12, { color: C.sub, center: true, mt: 14 }));

  pullPastTop(scroll); // and down from the top: search
  current.view.appendChild(scroll);
  addStatusScrim();
  background.animateTo(gradient(daily)); // Colorful: Home wears today's verse's colours
  homeScroll = scroll;
  if (pendingHomeScroll > 0) scroll.scrollTop = pendingHomeScroll;
  pendingHomeScroll = 0;
  runTransition();
}

/** PullScroll: drag up past the bottom to lift the page; let go far enough to open. */
function pullPastBottom(scroll, child, onProgress, onPull) {
  let id = null, downY = 0, lastY = 0, startY = 0, lift = 0, pulling = false, spring = null;
  const bottom = () => scroll.scrollTop + scroll.clientHeight >= scroll.scrollHeight - 1;
  const down = (y) => { if (spring) spring.cancel(); downY = lastY = y; pulling = false; lift = 0; };
  const move = (y) => {
    if (swipe) return false;
    if (!pulling && y < lastY && downY - y > 8 && bottom()) { pulling = true; startY = y; }
    lastY = y;
    if (!pulling) return false;
    lift = Math.max(0, startY - y) * .45;
    child.style.transform = `translateY(${-lift}px)`;
    onProgress(lift / 80);
    return true;
  };
  const up = (ok) => {
    if (!pulling) return;
    pulling = false;
    suppressClick();
    if (ok && lift >= 80) { onPull(); return; }
    const from = lift;
    spring = tween(220, decel(1.6), (t) => { child.style.transform = `translateY(${-from * (1 - t)}px)`; });
    onProgress(0);
  };
  scroll.addEventListener('touchstart', (e) => { if (e.touches.length === 1) { id = e.touches[0].identifier; down(e.touches[0].clientY); } }, { passive: true });
  scroll.addEventListener('touchmove', (e) => {
    const t = [...e.changedTouches].find((x) => x.identifier === id);
    if (!t) return;
    // At the bottom, claim upward drags before the browser decides there's nothing to scroll.
    const claim = pulling || (bottom() && t.clientY < downY);
    if (claim && e.cancelable) e.preventDefault();
    move(t.clientY);
  }, { passive: false });
  const end = (ok) => (e) => { if ([...e.changedTouches].some((x) => x.identifier === id)) { id = null; up(ok); } };
  scroll.addEventListener('touchend', end(true));
  scroll.addEventListener('touchcancel', end(false));
  // Mouse (the computer preview).
  scroll.addEventListener('pointerdown', (e) => {
    if (e.pointerType !== 'mouse' || e.button) return;
    down(e.clientY);
    const mv = (m) => move(m.clientY), fin = () => { removeEventListener('pointermove', mv); removeEventListener('pointerup', fin); up(true); };
    addEventListener('pointermove', mv);
    addEventListener('pointerup', fin);
  });
}

/** Swallows the click that follows a drag. */
function suppressClick() {
  busyUntil = performance.now() + 40;
  const stop = (e) => { e.stopPropagation(); e.preventDefault(); };
  app.addEventListener('click', stop, { capture: true, once: true });
  setTimeout(() => app.removeEventListener('click', stop, { capture: true }), 60);
}

// ---------------------------------------------------------------- feed

function feedColors() {
  const s = bgStyle();
  if (s === BLUR_LIGHT || (s === CUSTOM && lightColor(customBg()))) return { text: '#1d2025', sub: 'rgba(29,32,37,.6)', fill: 'rgba(255,255,255,.651)', stroke: 'rgba(0,0,0,.1216)', pill: 'rgba(0,0,0,.0706)', glass: 'rgba(0,0,0,.0784)' };
  if (s === BLUR_DARK) return { text: '#fff', sub: 'rgba(255,255,255,.6)', fill: 'rgba(255,255,255,.0784)', stroke: 'rgba(255,255,255,.149)', pill: 'rgba(255,255,255,.1216)', glass: 'rgba(255,255,255,.1216)' };
  return { text: '#fff', sub: 'rgba(255,255,255,.702)', fill: 'rgba(255,255,255,.1216)', stroke: 'rgba(255,255,255,.251)', pill: 'rgba(255,255,255,.149)', glass: 'rgba(255,255,255,.1216)' };
}

const verseLines = () => Math.max(3, Math.min(12, prefs.get('verse_lines', 6))); // a verse page's most lines

const glyphCtx = document.createElement('canvas').getContext('2d'), glyphCache = {};
/** Width of w in whole pixels, as Android measures it: every letter's width is rounded. */
function androidWidth(w, size, font) {
  let n = 0;
  for (const g of w.match(/ffi|ffl|fi|fl|ff|[^]/gu) || []) {
    const k = font + size + g;
    if (glyphCache[k] === undefined) {
      glyphCtx.font = font.replace('$', size + 'px');
      glyphCache[k] = Math.round(glyphCtx.measureText(g).width);
    }
    n += glyphCache[k];
  }
  return n;
}
let SERIF_FONT = '400 $ "VF Serif", "Noto Serif", Georgia, serif', SANS_FONT = ' $ Roboto, Arial, sans-serif';

/**
 * Android's line breaking; returns where each line starts. The feed's verses use the simple strategy
 * (fill each line); every other text uses the high-quality one (o.best), which picks the breaks that
 * leave the least uneven lines, the last line not counting. o.marks: [from, to] pairs set in bold.
 */
function breakLines(s, sp, width, o) {
  o = o || {};
  sp *= textScale;
  const size = Math.floor(sp * D), max = Math.round(width * D) + (o.sans ? 1 : 0), marks = o.marks || [];
  const measure = (from, to) => {
    if (!o.sans) return androidWidth(s.slice(from, to), size, SERIF_FONT);
    let n = 0, at = from;
    for (const [a, b] of marks) {
      const x = Math.max(a, from), y = Math.min(b, to);
      if (x >= y) continue;
      n += androidWidth(s.slice(at, x), size, '400' + SANS_FONT) + androidWidth(s.slice(x, y), size, '700' + SANS_FONT);
      at = y;
    }
    return n + androidWidth(s.slice(at, to), size, '400' + SANS_FONT);
  };
  // Pieces that can't be split, each with the space before it.
  const pieces = [], re = /(\s*)([^\s\-\u2013\u2014]*[\-\u2013\u2014]+|[^\s\-\u2013\u2014]+)/g;
  for (let m; (m = re.exec(s));) {
    const at = m.index + m[1].length;
    pieces.push({ at, gap: m[1] ? measure(m.index, at) : 0, w: measure(at, at + m[2].length) });
  }
  const starts = [0], n = pieces.length;
  if (!o.best) {
    let x = 0;
    for (const p of pieces) {
      if (x && x + p.gap + p.w > max) { starts.push(p.at); x = p.w; } else x += (x ? p.gap : 0) + p.w;
    }
    return starts;
  }
  const linePenalty = sp * D * max, score = [0], prev = [0];
  for (let e = 1; e <= n; e++) { // best way to end a line after piece e
    let best = Infinity, from = e - 1, x = 0;
    for (let b = e - 1; b >= 0; b--) {
      x += pieces[b].w + (b < e - 1 ? pieces[b + 1].gap : 0);
      const slack = max - x;
      if (slack < 0 && b < e - 1) break;
      const v = score[b] + (slack < 0 ? 1e12 : e === n ? 0 : slack * slack);
      if (v < best) { best = v; from = b; }
    }
    score[e] = best + linePenalty;
    prev[e] = from;
  }
  const back = [];
  for (let e = n; e > 0; e = prev[e]) if (prev[e] > 0) back.push(pieces[prev[e]].at);
  return starts.concat(back.reverse());
}
const joinLines = (s, starts) => starts.map((a, i) => s.slice(a, starts[i + 1]).trim()).join('\n');

/** Splits verses into pages of at most six lines. */
function Paginator(texts, width) {
  const cache = new Map(), MAX = verseLines();
  const lines = (v) => {
    let r = cache.get(v);
    if (!r) cache.set(v, r = breakLines(texts[v], 24, width));
    return r;
  };
  return {
    parts: (v) => Math.max(1, Math.ceil(lines(v).length / MAX)),
    chunk: (v, p) => joinLines(texts[v].slice(0, lines(v)[(p + 1) * MAX]), lines(v).slice(p * MAX, (p + 1) * MAX)),
  };
}

const key = (seq, part) => seq * 256 + part, seqOf = (k) => Math.floor(k / 256), partOf = (k) => k % 256;

function showFeed(mode, start) {
  finishSwipe();
  if (LIST_FEEDS.includes(mode) && !listOf(mode).length) { showListPage(mode); return; }
  screen = FEED;
  feedMode = mode;
  clearScreen();
  const list = LIST_FEEDS.includes(mode) ? listOf(mode) : null, n = list ? list.length : bible.count;
  const posKey = ['read_pos', 'shuffle_pos', 'daily_pos', 'saved_pos', 'linked_pos', 'topic_pos', 'noted_pos'][mode];
  const partKey = ['read_part', 'shuffle_part', 'daily_part', 'saved_part', 'linked_part', 'topic_part', 'noted_part'][mode];
  if (mode === SHUFFLE) ensureShuffle();
  // The verse at each place of this feed, and the places it runs between (Shuffle never ends).
  const sh = shuffle, verseAt = mode === SHUFFLE ? sh.at : list ? (s) => list[s] : (s) => s;
  const firstPlace = mode === SHUFFLE ? sh.first : 0, lastPlace = mode === SHUFFLE ? Infinity : n - 1;
  const col = feedColors();
  feedWidth = root.getBoundingClientRect().width;
  const pag = Paginator(bible.text, feedWidth - 2 * 18 - 2 * 22);
  let seq = start >= 0 ? start : prefs.get(posKey, 0);
  seq = Math.max(firstPlace, Math.min(mode === SHUFFLE ? sh.seen() : lastPlace, seq));
  let part = start >= 0 ? 0 : prefs.get(partKey, 0);
  part = Math.max(0, Math.min(pag.parts(verseAt(seq)) - 1, part));
  prefs.put({ [posKey]: seq, [partKey]: part });
  if (mode === SHUFFLE) saveShuffle(seq);

  background.startSegment();
  background.animateTo(gradient(verseAt(seq)));

  // The fixed "verse x/N" pill.
  const bar = el('bar'), pillEl = el('counter', null, { background: col.pill, boxShadow: `inset 0 0 0 .76px ${col.glass}`, color: col.text });
  const label = text('', 14, { bold: true, ls: .04, center: true });
  pillEl.appendChild(label);
  bar.appendChild(pillEl);
  let widthFor = '';
  const setCounter = (i) => {
    const last = bible.lastVerseNumber(bible.book[i], bible.chapter[i]), s = 'verse ' + bible.verse[i] + '/' + last;
    const widest = 'verse ' + String(last).replace(/\d/g, '8') + '/' + last;
    if (widest !== widthFor) {
      widthFor = widest;
      const m = text(widest, 14, { bold: true, ls: .04 });
      Object.assign(m.style, { position: 'absolute', visibility: 'hidden', whiteSpace: 'nowrap', fontFeatureSettings: '"tnum"' });
      app.appendChild(m);
      pillEl.style.minWidth = Math.ceil(m.getBoundingClientRect().width * D) / D + 32 + 'px';
      m.remove();
    }
    label.set(s);
  };

  const pager = VersePager({
    create: () => createPage(col),
    bind: (pg, k) => bindPage(pg, pag, verseAt(seqOf(k)), partOf(k), mode),
    next: (k) => {
      const s = seqOf(k);
      if (partOf(k) + 1 < pag.parts(verseAt(s))) return k + 1;
      return s < lastPlace ? key(s + 1, 0) : NONE;
    },
    prev: (k) => {
      const s = seqOf(k);
      if (partOf(k) > 0) return k - 1;
      return s > firstPlace ? key(s - 1, pag.parts(verseAt(s - 1)) - 1) : NONE;
    },
    onOffset: (pg, off) => {
      if (swipe && swipe.arriving === pg) return; // it appears as it's swiped in
      if (pg.intro) {
        if (Math.abs(off) < .001) return; // let the opening animation run unless you start swiping
        pg.intro.cancel();
        pg.intro = null;
      }
      applyReveal(pg, 1 - Math.min(1, Math.abs(off)));
    },
    onPageChanged: (k) => {
      prefs.put({ [posKey]: seqOf(k), [partKey]: partOf(k) });
      if (mode === SHUFFLE) { sh.reached(seqOf(k)); saveShuffle(seqOf(k)); }
      setCounter(verseAt(seqOf(k)));
      if (!swipe) {
        reading.mark(bible, verseAt(seqOf(k)));
        if (!partOf(k)) topicViews.saw(bible, verseAt(seqOf(k)));
      }
    },
    onHold: (pg) => { if (!pg.notesWait) toggleNotes(pg); }, // opens the notes, or closes them if they're open
    onDoubleTap: (pg) => {
      if (navigator.vibrate) { try { navigator.vibrate(15); } catch (e) { /* not allowed here */ } }
      popHeart(pg);
      setLiked(pg, true); // like TikTok: a double tap only ever likes
    },
    onScroll: (from, to, t, travel) => {
      const a = gradient(verseAt(seqOf(from)));
      background.update(a, to === NONE ? a : gradient(verseAt(seqOf(to))), t, travel);
    },
  });
  current.view.appendChild(pager.el);
  current.bar = bar;
  root.appendChild(bar);
  // A verse counts as read once it's on screen; not while the screen is only peeked at in a swipe.
  const seen = () => {
    const k = pager.currentKey();
    reading.mark(bible, verseAt(seqOf(k)));
    topicViews.saw(bible, verseAt(seqOf(k)));
  };
  feed = { destroy: () => pager.destroy(), drop: () => pager.drop(), pages: () => pager.pages(), current: () => pager.currentPage(), refreshNext: () => pager.refreshNext(), seen };
  pager.start(key(seq, part));
  if (!swipe) seen();
  if (!swipe) playIntro(pager.currentPage());
  else if (transitionsOn()) { swipe.arriving = pager.currentPage(); applyReveal(swipe.arriving, 0); }
  setCounter(verseAt(seq));
  runTransition();
}

function createPage(col) {
  const ref = text('', 12, { color: col.sub, bold: true, ls: .12, mb: 12 });
  const verse = text('', 24, { serif: true, spacing: 1.28, color: col.text });
  verse.inner.style.whiteSpace = 'pre';
  const dots = text('', 11, { color: col.sub, ls: .25, mt: 14 });
  const box = el('vbox', [ref, verse, dots], { background: col.fill, boxShadow: `inset 0 0 0 1.14px ${col.stroke}` });
  // Share, then both translations of this verse on a card, at the far right of the buttons.
  const cmp = el('vinfo', null, { background: col.pill, color: col.text });
  cmp.innerHTML = svg('compare');
  const page = { el: null, box, ref, verse, dots, cmp, shown: -1, words: [], intro: null, idx: 0, id: 0, liked: false };
  tap(cmp, 'Compare translations', () => { bump(cmp); openCompare(page); });
  page.context = pill('Read in context', col.pill, col.text, () => { navDir = LIST_FEEDS.includes(feedMode) ? 1 : -1; navKeepBar = true; showFeed(READ, page.idx); });
  page.share = el('vinfo', null, { background: col.pill, color: col.text });
  page.share.innerHTML = svg('share');
  tap(page.share, 'Share', () => { bump(page.share); share(page.idx); });
  page.heart = heartIcon(21);
  page.like = tap(el('like', [page.heart.el], { background: col.pill, color: col.text }), 'Like', () => {
    bump(page.like);
    setLiked(page, !likes.time(page.id));
  });
  // Notes on this verse: they open inside the box, below the verse.
  page.col = col;
  page.notes = null;
  page.binds = 0;
  page.info = el('vinfo', null, { background: col.pill, color: col.text });
  page.info.innerHTML = svg('info');
  page.info.setAttribute('aria-expanded', 'false');
  tap(page.info, 'Notes', () => { bump(page.info); toggleNotes(page); });
  // Your own note on this verse (Read, today's verse and linked verses): a dot shows there is one.
  page.write = el('vinfo vnote', null, { background: col.pill, color: col.text });
  page.write.innerHTML = svg('note') + '<i class="ndot"></i>';
  tap(page.write, 'Your note', () => { bump(page.write); openNoteEditor(page); });
  // The round buttons stay together: when the row is too narrow, "Read in context" takes a line of its own.
  page.acts = el('acts', [page.context, el('icons', [page.like, page.write, page.info, page.share, cmp])]);
  page.el = el('page', [el('pcol', [box, page.acts])]);
  return page;
}

function bindPage(pg, pag, idx, part, mode) {
  const parts = pag.parts(idx);
  pg.binds++;
  if (pg.notes) closeNotes(pg, false);
  if (pg.notesWait) { pg.notesWait = false; setInfoOn(pg, false); }
  pg.idx = idx;
  pg.ref.set(bible.ref(idx).toUpperCase());
  if (pg.intro) { pg.intro.cancel(); pg.intro = null; }
  const s = pag.chunk(idx, part), frag = document.createDocumentFragment();
  pg.words = [];
  for (const piece of s.split(/(\s+)/)) {
    if (!piece) continue;
    if (/^\s/.test(piece)) { frag.appendChild(document.createTextNode(piece)); continue; }
    const w = document.createElement('span');
    w.textContent = piece;
    frag.appendChild(w);
    pg.words.push(w);
  }
  pg.verse.inner.replaceChildren(frag);
  pg.shown = -1;
  pg.last = -1;
  pg.dots.hidden = parts <= 1;
  if (parts > 1) pg.dots.set(Array.from({ length: parts }, (_, i) => (i === part ? '●' : '○')).join(''));
  pg.context.hidden = mode !== SHUFFLE && mode !== MY_SAVED && mode !== TOPIC;
  pg.id = likes.idOf(bible, idx);
  pg.write.hidden = mode === SHUFFLE || mode === MY_SAVED || mode === TOPIC;
  showHasNote(pg);
  for (const h of pg.el.querySelectorAll('.pop')) h.remove(); // from the last verse shown here
  showLiked(pg, !!likes.time(pg.id), false);
}

/** Likes or un-likes a page's verse; every page showing that verse follows. */
function setLiked(pg, on) {
  if (on) likes.add(pg.id, Date.now()); else likes.remove(pg.id);
  if (feed && feedMode === SHUFFLE && shuffle) {
    shuffle.setLikes(learnedFrom()); // what comes next may be different now
    feed.refreshNext();
  }
  for (const p of feed ? feed.pages() : []) if (p.id === pg.id) showLiked(p, on, true);
}

function showLiked(pg, on, anim) {
  const was = pg.liked;
  pg.liked = on;
  pg.like.setAttribute('aria-pressed', on);
  pg.like.setAttribute('aria-label', on ? 'Unlike' : 'Like');
  if (anim && was !== on) pg.heart.animate(on);
  else if (!anim) pg.heart.set(on);
}

function showHasNote(pg) {
  const on = myNotes.has(pg.id);
  pg.write.classList.toggle('has', on);
  pg.write.setAttribute('aria-label', on ? 'Your note (written)' : 'Write a note');
}

// ---------------------------------------------------------------- writing a note

let noteEditor = null;

/** A card for your note on a page's verse, grown from its pencil button like Settings grows from the gear. */
function openNoteEditor(pg) {
  if (noteEditor || settings || !bible || busy()) return;
  if (pg.notes) closeNotes(pg, true);
  const anim = transitionsOn(), id = pg.id, ref = bible.ref(pg.idx), had = myNotes.get(id);
  const panel = el('fill'), dim = el('fill dim'), card = el('sheet notecard');
  card.setAttribute('role', 'dialog');
  card.setAttribute('aria-label', 'Your note on ' + ref);
  const label = text('YOUR NOTE · ' + ref.toUpperCase(), 12, { color: C.sub, bold: true, ls: .1, pad: '0 2px', mb: 10 });
  const area = document.createElement('textarea');
  area.className = 'ninput';
  area.value = had;
  area.placeholder = 'Write what this verse says to you…';
  area.setAttribute('aria-label', 'Your note on ' + ref);
  area.spellcheck = true;
  const grow = () => { area.style.height = 'auto'; area.style.height = Math.max(area.scrollHeight, 96) + 2 + 'px'; };
  area.addEventListener('input', grow);
  area.addEventListener('keydown', (e) => {
    e.stopPropagation(); // typing never turns the page
    if (e.key === 'Escape') { e.preventDefault(); closeNoteEditor(false); }
    else if (e.key === 'Enter' && (e.ctrlKey || e.metaKey)) { e.preventDefault(); closeNoteEditor(false); }
  });
  const del = pill('Delete', 'var(--track)', C.text, () => closeNoteEditor(true));
  del.hidden = !had;
  const done = pill('Done', 'var(--text)', 'var(--bg)', () => closeNoteEditor(false));
  const row = el('nrow', [del, el('grow'), done]);
  card.append(label, area, row);
  dim.addEventListener('click', () => closeNoteEditor(false));

  // Under the verse counter, clear of where the keyboard comes up; it grows out of the pencil.
  const sw = root.clientWidth, w = Math.min(420, sw - 24), o = app.getBoundingClientRect(), b = pg.write.getBoundingClientRect();
  const counter = current.bar && current.bar.firstChild ? current.bar.firstChild.getBoundingClientRect() : null;
  const top = counter && counter.height ? counter.bottom - o.top + 14 : 64;
  Object.assign(card.style, { width: w + 'px', left: (sw - w) / 2 + 'px', right: 'auto', top: top + 'px' });
  card.style.maxHeight = `calc(100% - ${top + 12}px)`;
  card.style.transformOrigin = `${b.left - o.left + b.width / 2 - (sw - w) / 2}px ${b.top - o.top + b.height / 2 - top}px`;
  panel.append(dim, card);
  panels.appendChild(panel);
  noteEditor = { panel, dim, card, area, del, pg, id };
  grow();
  setWriteOn(pg, true);
  area.focus({ preventScroll: true });
  area.setSelectionRange(area.value.length, area.value.length);
  syncHistory();
  if (!anim) return;
  animate(dim, (t) => ({ opacity: t }), 220, (t) => Math.cos((t + 1) * Math.PI) / 2 + .5);
  animate(card, (t) => ({ opacity: clamp01(t * 1.6), transform: `scale(${.4 + .6 * t})` }), 340, overshoot(.9));
  popIn(label, 70);
  popIn(area, 110);
  popIn(row, 150);
}

// ---------------------------------------------------------------- comparing translations

const otherTexts = {};
/** A translation's verses by reference ("JHN 3:16"), read only for comparing. */
function textsOf(t) {
  if (!otherTexts[t]) {
    otherTexts[t] = getText(IDS[t] + '.txt').then((body) => {
      const m = new Map(), re = /^\uFEFF?(\S+ \d{1,3}:\d{1,3}) (.*)$/;
      for (const line of body.split('\n')) { const r = re.exec(line.replace(/\r$/, '')); if (r && r[2].trim()) m.set(r[1], r[2].trim()); }
      delete files[IDS[t] + '.txt'];
      return m;
    }).catch((e) => { delete otherTexts[t]; throw e; });
  }
  return otherTexts[t];
}
let codeOf = null;

/** A verse in both translations, one above the other, on a card that grows out of the compare button. */
async function openCompare(pg) {
  if (noteEditor || compare || !bible || busy()) return;
  const i = pg.idx, B = bible;
  if (!codeOf) { codeOf = []; for (const [c, b] of Object.entries(B.codes)) codeOf[b] = c; }
  const key = codeOf[B.book[i]] + ' ' + B.chapter[i] + ':' + B.verse[i];
  const anim = transitionsOn(), ref = B.ref(i);
  const panel = el('fill'), dim = el('fill dim'), card = el('sheet notecard compare');
  card.setAttribute('role', 'dialog');
  card.setAttribute('aria-label', 'Compare translations of ' + ref);
  const label = text('COMPARE · ' + ref.toUpperCase(), 12, { color: C.sub, bold: true, ls: .1, pad: '0 2px', mb: 4 });
  const blocks = [0, 1].map((t) => {
    const name = text(ABBR[t] + ' · ' + TITLES[t] + (t === B.translation ? ' · reading' : ''), 12, { color: C.sub, bold: true, ls: .04, mb: 6 });
    const words = text(t === B.translation ? B.text[i] : '…', 18, { serif: true, spacing: 1.2, color: C.text });
    const blk = el('cmpblock', [name, words]);
    blk.words = words;
    return blk;
  });
  const done = pill('Done', 'var(--text)', 'var(--bg)', () => closeCompare());
  card.append(label, ...blocks, el('nrow', [el('grow'), done]));
  dim.addEventListener('click', () => closeCompare());
  const sw = root.clientWidth, w = Math.min(420, sw - 24), o = app.getBoundingClientRect(), b = pg.cmp.getBoundingClientRect();
  const counter = current.bar && current.bar.firstChild ? current.bar.firstChild.getBoundingClientRect() : null;
  const top = counter && counter.height ? counter.bottom - o.top + 14 : 64;
  Object.assign(card.style, { width: w + 'px', left: (sw - w) / 2 + 'px', right: 'auto', top: top + 'px', maxHeight: `calc(100% - ${top + 12}px - var(--insb))` });
  card.style.transformOrigin = `${b.left - o.left + b.width / 2 - (sw - w) / 2}px ${b.top - o.top + b.height / 2 - top}px`;
  panel.append(dim, card);
  panels.appendChild(panel);
  compare = { panel, dim, card };
  syncHistory();
  if (anim) {
    animate(dim, (t) => ({ opacity: t }), 220, (t) => Math.cos((t + 1) * Math.PI) / 2 + .5);
    animate(card, (t) => ({ opacity: clamp01(t * 1.6), transform: `scale(${.4 + .6 * t})` }), 340, overshoot(.9));
    popIn(label, 70);
    blocks.forEach((x, k) => popIn(x, 110 + 40 * k));
  }
  const other = 1 - B.translation;
  try {
    const m = await textsOf(other), s = m.get(key);
    blocks[other].words.set(s || 'Not in the ' + TITLES[other]);
  } catch (e) { blocks[other].words.set('Couldn’t load the ' + TITLES[other]); }
}
let compare = null;

function closeCompare() {
  const s = compare;
  if (!s) return;
  compare = null;
  syncHistory();
  if (!transitionsOn()) { s.panel.remove(); return; }
  s.panel.style.pointerEvents = 'none';
  for (const c of s.panel.children) c.style.pointerEvents = 'none';
  s.dim.animate([{ opacity: 1 }, { opacity: 0 }], { duration: 200, easing: 'cubic-bezier(.3642,0,.6358,1)', fill: 'forwards' });
  const a = animate(s.card, (t) => ({ opacity: 1 - t, transform: `scale(${1 - .6 * t})` }), 200, accel(1.4));
  a.effect.updateTiming({ fill: 'both' });
  a.onfinish = () => s.panel.remove();
}

function setWriteOn(pg, on) {
  const light = !isNight();
  pg.write.style.background = on ? pg.col.text : pg.col.pill;
  pg.write.style.color = on ? (light ? '#fff' : '#1d2025') : pg.col.text;
}

/** Saves what's written (or deletes it) and shrinks the card back into its pencil. */
function closeNoteEditor(remove) {
  const s = noteEditor;
  if (!s) return;
  noteEditor = null;
  const changed = myNotes.set(s.id, remove ? '' : s.area.value), has = myNotes.has(s.id);
  s.area.blur();
  for (const p of feed ? feed.pages() : []) if (p.id === s.id) showHasNote(p);
  setWriteOn(s.pg, false);
  if (changed) toast(has ? 'Note saved' : 'Note deleted');
  syncHistory();
  if (!transitionsOn()) { s.panel.remove(); return; }
  s.panel.style.pointerEvents = 'none';
  s.panel.inert = true;
  for (const c of s.panel.children) c.style.pointerEvents = 'none';
  s.dim.animate([{ opacity: 1 }, { opacity: 0 }], { duration: 200, easing: 'cubic-bezier(.3642,0,.6358,1)', fill: 'forwards' });
  const a = animate(s.card, (t) => ({ opacity: 1 - t, transform: `scale(${1 - .6 * t})` }), 200, accel(1.4));
  a.effect.updateTiming({ fill: 'both' });
  a.onfinish = () => s.panel.remove();
  if (has && changed) bump(s.pg.write);
}

/** Two quick taps on e (not on its buttons, and without moving): fn. */
function onDoubleTap(e, fn) {
  let last = null, down = null;
  e.addEventListener('pointerdown', (ev) => { down = ev.isPrimary ? { x: ev.clientX, y: ev.clientY, t: ev.timeStamp } : null; });
  e.addEventListener('pointercancel', () => { down = null; last = null; });
  e.addEventListener('pointerup', (ev) => {
    const d = down;
    down = null;
    if (!d || ev.target.closest('.tap') || busy() || Math.hypot(ev.clientX - d.x, ev.clientY - d.y) > 12 || ev.timeStamp - d.t > 400) { last = null; return; }
    if (last && ev.timeStamp - last.t < 320 && Math.hypot(ev.clientX - last.x, ev.clientY - last.y) < 40) {
      last = null;
      fn();
    } else last = { x: ev.clientX, y: ev.clientY, t: ev.timeStamp };
  });
  e.addEventListener('dblclick', (ev) => ev.preventDefault()); // no zoom or text selection
}

/** The double-tap heart: a pane of glass that springs up at the box's upper right corner and floats off. */
function popHeart(pg) {
  popHeartIn(pg.el, pg.box.offsetLeft + pg.box.offsetWidth - 22 - 38, pg.box.offsetTop + 6 - 38, !isNight());
}

function popHeartIn(host, left, top, light) {
  if (!transitionsOn()) return; // the pill still shows the like
  const gid = 'hg' + heartTilt;
  const stop = (o, c, a) => '<stop offset="' + o + '" stop-color="' + c + '" stop-opacity="' + a + '"/>';
  const grad = (k, c, a, b) => '<linearGradient id="' + gid + k + '" gradientUnits="userSpaceOnUse" x1="0" y1="3" x2="0" y2="21.4">' + stop(0, c, a) + stop(1, c, b) + '</linearGradient>';
  const h = el('pop');
  h.innerHTML = '<svg viewBox="0 0 24 24" aria-hidden="true"><defs>' + (light ? grad('f', '#fff', .949, .8) + grad('e', '#000', .2, .149) : grad('f', '#fff', .451, .251) + grad('e', '#fff', .8, .4)) +
    '</defs><path d="' + HEART + '" fill="url(#' + gid + 'f)" stroke="url(#' + gid + 'e)" stroke-width=".5" stroke-linejoin="round"/></svg>';
  h.style.left = left + 'px';
  h.style.top = top + 'px';
  host.appendChild(h);
  const lean = 7 + (heartTilt++ * 5) % 9, spring = overshoot(2.6), MS = 900, HOLD = 500, k = [];
  for (let i = 0; i <= 45; i++) {
    const ms = i / 45 * MS, out = clamp01((ms - HOLD) / (MS - HOLD)), away = out * out;
    const scale = (.35 + .65 * spring(clamp01(ms / 300))) * (1 + .3 * away);
    k.push({ opacity: Math.min(clamp01(ms / 60), 1 - out), transform: 'translateY(' + -64 * away + 'px) rotate(' + lean * (1 - .4 * away) + 'deg) scale(' + scale + ')' });
  }
  h.animate(k, { duration: MS, fill: 'both' }).onfinish = () => h.remove();
}

/** Content at arrival progress r (0 hidden, 1 settled): box first, then words, then buttons. */
function applyReveal(pg, r) {
  r = clamp01(r);
  if (r === pg.shown) return;
  pg.shown = r;
  const box = easeOut(clamp01(r / .30));
  pg.box.style.opacity = box;
  pg.box.style.transform = `translateY(${(1 - box) * 24}px) scale(${.92 + .08 * box})`;
  const w = clamp01((r - .30) / (.85 - .30));
  if (Math.abs(w - pg.last) >= .002) {
    pg.last = w;
    const n = pg.words.length;
    for (let i = 0; i < n; i++) pg.words[i].style.opacity = clamp01((w - (n > 1 ? .45 * i / (n - 1) : 0)) / .55);
  }
  const btn = easeOut(clamp01((r - .55) / (.90 - .55)));
  pg.acts.style.opacity = btn;
  pg.acts.style.transform = `translateY(${(1 - btn) * 10}px)`;
}

function playIntro(pg) {
  if (!transitionsOn()) return;
  applyReveal(pg, 0);
  const a = tween(550, (t) => t, (t) => { if (pg.intro === a) applyReveal(pg, t); }, () => { if (pg.intro === a) pg.intro = null; });
  pg.intro = a;
}

// The notes on a verse open inside its box: the box grows, a line is drawn across it, and the notes
// come up below. Past six lines they scroll, fading out at the bottom while there is more.
const NOTE_LINES = 6;
let NOTE_LINE = 21;
// The Tyndale notes' license asks for credit; it closes their part (the source is named above them).
const NOTES_CREDIT = 'Adapted from Tyndale Open Study Notes, © 2022 Tyndale House Publishers, CC BY-SA 4.0.';
let openNotes = null; // the page whose notes are open

/** A note's text: paragraphs (<p>), <b>, <i>, and <a BOOK c:v> links to verses. */
function noteText(s, linkColor) {
  const box = el('ntext');
  for (const para of s.split('<p>')) {
    const p = el('np'), stack = [];
    let node = p;
    for (const tok of para.split(/(<\/?[bi]>|<a [^>]+>|<\/a>)/)) {
      if (!tok) continue;
      if (tok === '<b>' || tok === '<i>') { const e = document.createElement(tok[1]); node.appendChild(e); stack.push(node); node = e; }
      else if (tok[0] === '<' && tok[1] === '/') node = stack.pop() || p;
      else if (tok.startsWith('<a ')) {
        const e = document.createElement('span');
        e.className = 'nlink';
        e.style.textDecorationColor = linkColor;
        e.dataset.ref = tok.slice(3, -1);
        e.setAttribute('role', 'link');
        e.tabIndex = 0;
        node.appendChild(e); stack.push(node); node = e;
      } else node.appendChild(document.createTextNode(tok));
    }
    box.appendChild(p);
  }
  return box;
}

/** Opens a verse a note links to ("JOH 3:16") in context. Like today's verse, it keeps its own place:
 * your place in Read stays where it was, and Back returns to the feed the link was in. */
function openRef(ref) {
  const m = /^(\S+) (\d+):(\d+)$/.exec(ref), b = m ? bible.codes[m[1]] : undefined;
  if (b === undefined) return;
  let i = bible.indexOf(b, +m[2], +m[3]);
  if (i < 0) i = bible.indexAtOrAfter(b, +m[2], +m[3]);
  if (!(screen === FEED && feedMode === LINKED)) linkedFrom = screen === FEED ? feedMode : READ;
  navDir = 1;
  navKeepBar = true;
  showFeed(LINKED, i);
}

/** Back from a linked verse to the feed its note was in, at the verse it was on. */
function leaveLinked() {
  navDir = -1;
  navKeepBar = !LIST_FEEDS.includes(linkedFrom) || listOf(linkedFrom).length > 0;
  showFeed(linkedFrom, -1);
}

function setInfoOn(pg, on) {
  const light = !isNight();
  pg.info.style.background = on ? pg.col.text : pg.col.pill;
  pg.info.style.color = on ? (light ? '#fff' : '#1d2025') : pg.col.text;
  pg.info.setAttribute('aria-expanded', String(on));
}

async function toggleNotes(pg) {
  if (pg.notes) { closeNotes(pg, true); return; }
  if (pg.notesWait) { pg.notesWait = false; setInfoOn(pg, false); return; } // tapped again before they came
  // The button fills in at once; the notes follow as soon as they're read.
  const binds = pg.binds;
  pg.notesWait = true;
  setInfoOn(pg, true);
  let n;
  try { n = await notes.of(bible, pg.idx); } catch (e) {
    if (pg.notesWait && pg.binds === binds) { pg.notesWait = false; setInfoOn(pg, false); }
    toast('Couldn’t load the notes');
    return;
  }
  if (!pg.notesWait || pg.binds !== binds) return; // cancelled, or the page shows another verse now
  pg.notesWait = false;
  if (pg.notes || !feed || !feed.pages().includes(pg)) { setInfoOn(pg, false); return; } // moved on meanwhile
  if (openNotes && openNotes !== pg) closeNotes(openNotes, false);
  const col = pg.col, label = (s) => text(s.toUpperCase(), 12, { color: col.sub, bold: true, ls: .12, mb: 8, cls: 'nlabel' });
  const scroll = el('nscroll', null, { color: col.text });
  if (n.foot.length) { scroll.appendChild(label(bible.abbr + ' footnotes')); for (const s of n.foot) scroll.appendChild(noteText(s, col.sub)); }
  if (n.study.length) {
    scroll.appendChild(label('Tyndale Open Study Notes'));
    for (const s of n.study) scroll.appendChild(noteText(s, col.sub));
    scroll.appendChild(text(NOTES_CREDIT, 12, { color: col.sub, mt: 12, cls: 'ncredit' }));
  }
  if (!n.foot.length && !n.study.length) scroll.appendChild(text('No notes on this verse', 15, { color: col.sub }));
  scroll.setAttribute('aria-label', 'Notes on ' + bible.ref(pg.idx));
  const sep = el('nsep', null, { background: col.stroke }), wrap = el('notes', [sep, scroll]);
  wrap.style.height = '0px';
  pg.box.appendChild(wrap);

  // Six lines (and the heading above them), or what's left of the screen if that's less.
  const pcol = pg.el.firstChild, cs = getComputedStyle(pcol);
  const room = pcol.clientHeight - parseFloat(cs.paddingTop) - parseFloat(cs.paddingBottom) - pg.box.offsetHeight - 18 - pg.acts.offsetHeight;
  const chrome = 31; // the line and the space around it
  const most = Math.max(3 * NOTE_LINE, Math.min(NOTE_LINES * NOTE_LINE + 22, room - chrome));
  scroll.style.maxHeight = most + 'px';
  const full = chrome + Math.min(most, scroll.scrollHeight);
  const fade = () => {
    const more = scroll.scrollTop + scroll.clientHeight < scroll.scrollHeight - 1;
    scroll.classList.toggle('more', more);
    scroll.classList.toggle('can', scroll.scrollHeight > scroll.clientHeight + 1);
  };
  scroll.addEventListener('scroll', fade, { passive: true });
  scroll.addEventListener('click', (e) => {
    const a = e.target.closest('.nlink');
    if (a && !busy()) openRef(a.dataset.ref);
  });
  scroll.addEventListener('keydown', (e) => {
    const a = e.target.closest && e.target.closest('.nlink');
    if (a && (e.key === 'Enter' || e.key === ' ')) { e.preventDefault(); openRef(a.dataset.ref); }
  });
  pg.notes = { wrap, sep, scroll, full, anim: null };
  openNotes = pg;
  setInfoOn(pg, true);
  fade();
  if (!transitionsOn()) { wrap.style.height = ''; return; }
  const ease = glideEase;
  pg.notes.anim = tween(420, (t) => t, (t) => {
    wrap.style.height = full * ease(t) + 'px';
    const line = easeOut(clamp01((t - .08) / .5));
    sep.style.transform = `scaleX(${line})`;
    sep.style.opacity = line;
    const words = easeOut(clamp01((t - .25) / .75));
    scroll.style.opacity = words;
    scroll.style.transform = `translateY(${(1 - words) * 10}px)`;
  }, () => { wrap.style.height = ''; if (pg.notes) pg.notes.anim = null; });
}

function closeNotes(pg, anim) {
  const n = pg.notes;
  if (!n) return;
  pg.notes = null;
  if (openNotes === pg) openNotes = null;
  setInfoOn(pg, false);
  if (n.anim) n.anim.cancel();
  if (!anim || !transitionsOn()) { n.wrap.remove(); return; }
  const from = n.wrap.offsetHeight, s0 = parseFloat(n.scroll.style.opacity || 1);
  n.wrap.style.pointerEvents = 'none';
  tween(260, accel(1.2), (t) => {
    n.wrap.style.height = from * (1 - t) + 'px';
    n.scroll.style.opacity = s0 * (1 - clamp01(t / .6));
    n.sep.style.opacity = 1 - clamp01(t / .8);
  }, () => n.wrap.remove());
}

/** Full-screen vertical pager: three pages that rotate as you swipe. */
function VersePager(ad) {
  const view = el('pager');
  let pages = [], keys = [NONE, NONE, NONE], drag = 0, travel = 0, anim = null, h = 0;
  let pid = null, downX = 0, downY = 0, lastY = 0, dragging = false, samples = [], dead = false;

  const bindSlot = (k) => {
    const ok = keys[k] !== NONE;
    pages[k].el.style.visibility = ok ? '' : 'hidden';
    if (ok) ad.bind(pages[k], keys[k]);
  };
  function layout() {
    h = view.clientHeight;
    for (let k = 0; k < 3; k++) {
      const y = (k - 1) * h + drag, off = h > 0 ? y / h : k - 1, a = Math.min(1, Math.abs(off));
      pages[k].el.style.transform = `translateY(${y}px) scale(${1 - .08 * a})`;
      pages[k].el.style.opacity = 1 - .5 * a;
      if (keys[k] !== NONE) ad.onOffset(pages[k], off);
    }
    if (keys[1] !== NONE) {
      const off = h > 0 ? -drag / h : 0, to = off > 0 ? keys[2] : off < 0 ? keys[0] : NONE;
      ad.onScroll(keys[1], to, Math.min(1, Math.abs(off)), travel + off);
    }
  }
  const finishSettle = () => { if (anim && anim.running) { anim.end(); return true; } return false; };
  function applyDrag(dy) {
    if (h <= 0) return;
    let next = drag + dy;
    if ((next > 0 && keys[0] === NONE) || (next < 0 && keys[2] === NONE)) {
      next = Math.max(-h * .2, Math.min(h * .2, drag + dy * .35)); // rubber band at the ends
    }
    drag = Math.max(-h, Math.min(h, next));
    layout();
  }
  /** Android's VelocityTracker: a quadratic fit over the last 100 ms, read at the newest point. */
  function velocity(now) {
    const last = samples[samples.length - 1];
    if (!last || now - last.t > 40) return 0;
    const s = samples.filter((p) => last.t - p.t <= 100).slice(-20);
    if (s.length < 2) return 0;
    if (s.length < 3) return (s[1].y - s[0].y) / Math.max(1, s[1].t - s[0].t) * 1000;
    let n = s.length, sx = 0, sx2 = 0, sx3 = 0, sx4 = 0, sy = 0, sxy = 0, sx2y = 0;
    for (const p of s) {
      const x = p.t - last.t, y = p.y, x2 = x * x;
      sx += x; sx2 += x2; sx3 += x2 * x; sx4 += x2 * x2; sy += y; sxy += x * y; sx2y += x2 * y;
    }
    const a = sx2 - sx * sx / n, b = sxy - sx * sy / n, c = sx3 - sx * sx2 / n, d = sx2y - sx2 * sy / n, e = sx4 - sx2 * sx2 / n;
    const den = a * e - c * c;
    return Math.abs(den) < 1e-6 ? 0 : (b * e - d * c) / den * 1000;
  }
  function release(vy) {
    let dir = 0;
    if (Math.abs(vy) > 180) dir = vy < 0 ? 1 : -1;
    else if (drag < -h * .12) dir = 1;
    else if (drag > h * .12) dir = -1;
    if ((dir === 1 && drag > 0) || (dir === -1 && drag < 0)) dir = 0;
    if ((dir === 1 && keys[2] === NONE) || (dir === -1 && keys[0] === NONE)) dir = 0;
    settle(dir, dir === 0 ? 0 : Math.abs(vy));
  }
  function settle(dir, speed) {
    if (anim) anim.cancel();
    const to = -dir * h, from = drag, dist = Math.abs(to - from);
    if (h <= 0 || dist < .4) {
      drag = to;
      if (dir) commit(dir); else layout();
      return;
    }
    let ms = speed > 0 ? 2 * 1.5 * dist / speed * 1000 : 110 + 90 * (dist / h);
    ms = Math.max(90, Math.min(200, ms));
    const a = tween(ms, decel(1.5), (t) => { drag = from + (to - from) * t; layout(); }, () => { if (dir && anim === a) commit(dir); });
    anim = a;
  }
  function commit(dir) {
    if (dir > 0) {
      pages = [pages[1], pages[2], pages[0]];
      keys = [keys[1], keys[2], ad.next(keys[2])];
      travel++;
      drag = 0;
      bindSlot(2);
    } else {
      pages = [pages[2], pages[0], pages[1]];
      keys = [ad.prev(keys[0]), keys[0], keys[1]];
      travel--;
      drag = 0;
      bindSlot(0);
    }
    layout();
    if (navigator.vibrate) { try { navigator.vibrate(8); } catch (e) { /* not allowed here */ } }
    ad.onPageChanged(keys[1]);
  }

  // Notes that scroll take the touches that start on them.
  const onNotes = (e) => e.target.closest && e.target.closest('.nscroll.can');
  // Holding a verse still opens its notes, as the info button does.
  let holdTimer = 0, held = false;
  const stopHold = () => { clearTimeout(holdTimer); holdTimer = 0; };
  view.addEventListener('pointerdown', (e) => {
    if (pid !== null || e.button || onNotes(e)) return;
    held = false;
    stopHold();
    if (!e.target.closest('.tap') && ad.onHold) {
      holdTimer = setTimeout(() => {
        holdTimer = 0;
        if (dragging || pid === null) return;
        held = true;
        if (navigator.vibrate) { try { navigator.vibrate(12); } catch (x) { /* not allowed here */ } }
        ad.onHold(pages[1]);
      }, 450);
    }
    pid = e.pointerId;
    downX = e.clientX; downY = lastY = e.clientY;
    samples = [{ t: e.timeStamp, y: e.clientY }];
    downAt = e.timeStamp;
    dragging = finishSettle(); // swiping again mid-animation chains straight on
    if (dragging) busyUntil = Infinity; // this touch is the pager's, not a button's
  });
  const sample = (e) => {
    const list = e.getCoalescedEvents ? e.getCoalescedEvents() : [];
    for (const c of list.length ? list : [e]) samples.push({ t: c.timeStamp, y: c.clientY });
    if (samples.length > 60) samples.splice(0, samples.length - 40);
  };
  view.addEventListener('pointermove', (e) => {
    if (e.pointerId !== pid) return;
    sample(e);
    const y = e.clientY, dy = y - downY;
    if (holdTimer && Math.hypot(e.clientX - downX, dy) > 8) stopHold();
    if (!dragging && Math.abs(dy) > 8 && Math.abs(dy) > Math.abs(e.clientX - downX)) {
      dragging = true;
      lastY = y;
      try { view.setPointerCapture(pid); } catch (x) { /* pointer already gone */ }
    }
    if (dragging) { applyDrag(y - lastY); lastY = y; }
  });
  let tapAt = 0, tapX = 0, tapY = 0, downAt = 0;
  const finish = (e) => {
    if (e.pointerId !== pid) return;
    pid = null;
    stopHold();
    if (busyUntil === Infinity) busyUntil = performance.now() + 40;
    if (held) { held = false; tapAt = 0; suppressClick(); return; }
    if (!dragging && e.type === 'pointerup' && !e.target.closest('.tap')) { // Android's double tap: 300 ms, 100 dp
      const quick = e.timeStamp - downAt < 400;
      const second = quick && tapAt && downAt - tapAt <= 300 && Math.hypot(e.clientX - tapX, e.clientY - tapY) <= 100;
      tapAt = quick ? e.timeStamp : 0;
      tapX = e.clientX; tapY = e.clientY;
      if (second) ad.onDoubleTap(pages[1]);
    } else tapAt = 0;
    if (dragging) {
      dragging = false;
      suppressClick();
      release(velocity(e.timeStamp));
    }
  };
  view.addEventListener('pointerup', finish);
  view.addEventListener('pointercancel', finish);
  let wheelAt = 0;
  view.addEventListener('wheel', (e) => { // mouse wheel and trackpads
    if (onNotes(e)) return;
    e.preventDefault();
    if (Math.abs(e.deltaY) < 4 || e.timeStamp - wheelAt < 260) return;
    wheelAt = e.timeStamp;
    step(e.deltaY > 0 ? 1 : -1);
  }, { passive: false });
  function step(dir) {
    finishSettle();
    if ((dir === 1 && keys[2] === NONE) || (dir === -1 && keys[0] === NONE)) return;
    settle(dir, 0);
  }
  const onKey = (e) => {
    if (dead || settings || noteEditor || e.target.tagName === 'INPUT' || e.target.tagName === 'TEXTAREA') return;
    if (e.key === 'ArrowDown' || e.key === 'PageDown') step(1);
    else if (e.key === 'ArrowUp' || e.key === 'PageUp') step(-1);
  };
  addEventListener('keydown', onKey);
  const ro = new ResizeObserver(() => {
    if (dead || !pages.length || view.clientHeight === h) return;
    if (anim) anim.cancel();
    drag = 0;
    layout();
  });
  ro.observe(view);

  return {
    el: view,
    currentKey: () => keys[1],
    start(k) {
      for (let i = 0; i < 3; i++) { pages[i] = ad.create(); view.appendChild(pages[i].el); }
      keys = [ad.prev(k), k, ad.next(k)];
      for (let i = 0; i < 3; i++) bindSlot(i);
      layout();
    },
    /** The page after this one may be another by now. Does nothing while it's partly on screen. */
    refreshNext() {
      if (drag || (anim && anim.running)) return;
      keys[2] = ad.next(keys[1]);
      bindSlot(2);
      layout();
    },
    /** Lets go of a touch that turned out to be a sideways swipe. */
    drop() {
      pid = null;
      stopHold();
      tapAt = 0;
      if (!dragging) return;
      dragging = false;
      release(0);
    },
    currentPage: () => pages[1],
    pages: () => pages,
    destroy() { dead = true; if (anim) anim.cancel(); ro.disconnect(); removeEventListener('keydown', onKey); },
  };
}

// ---------------------------------------------------------------- bottom bar

const TABS = [['home', 'Home'], ['read', 'Read'], ['shuffle', 'Shuffle'], ['search', 'Search']];
const nav = { cells: [], icons: [], ind: null };

function buildNavBar() {
  const row = el('nav-row');
  TABS.forEach(([icon, label], i) => {
    const ic = el('ic');
    ic.innerHTML = svg(icon);
    const cell = el('nav-cell', [ic]);
    tap(cell, label, () => { bump(ic); onTab(i); });
    row.appendChild(cell);
    nav.cells.push(cell);
    nav.icons.push(ic);
  });
  nav.ind = el('nav-ind');
  navEl.append(row, el('nav-line'), nav.ind);
  new ResizeObserver(() => placeIndicator(false)).observe(navEl);
}

function currentTab() {
  if (screen === FEED) { const m = feedMode === LINKED ? linkedFrom : feedMode; return m === SHUFFLE ? 2 : m === READ ? 1 : 0; }
  return screen === BOOKS || screen === CHAPTERS || screen === VERSES ? 3 : 0;
}

function onTab(tab) {
  finishSwipe();
  if (!bible) return;
  if (spot) closeSpot(false);
  const cur = currentTab();
  if (tab === cur) {
    if (screen === FEED && feedMode === LINKED) leaveLinked(); // back to the feed its note was in
    else if (tab === 0) {
      if (screen === FEED && feedMode === DAILY) leaveDaily(false);
      else if (screen !== HOME) { navDir = -1; showHome(); }
      else if (homeScroll) homeScroll.scrollTo({ top: 0, behavior: transitionsOn() ? 'smooth' : 'auto' });
    }
    return;
  }
  openTab(tab, tab > cur ? 1 : -1);
}

function openTab(tab, dir) {
  navDir = dir;
  navKeepBar = screen === FEED && (tab === 1 || tab === 2);
  if (tab === 0) showHome();
  else if (tab === 1) showFeed(READ, -1);
  else if (tab === 2) showFeed(SHUFFLE, -1);
  else { browseReturn = screen === FEED ? FEED : HOME; showBooks(); }
}

// ---------------------------------------------------------------- swiping between tabs

const SWIPE_DISTANCE = .3; // of the width, when let go without a flick
const SWIPE_FLING = 250; // dp per second

function startSwipe(dir) {
  finishSwipe();
  if (outgoing) { outgoing.remove(); outgoing = null; } // a screen was still sliding: straight to where it was going
  for (const v of [current.view, current.bar]) if (v) for (const a of v.getAnimations()) a.cancel();
  const from = currentTab(), back = dir < 0 && (homePage() || (screen === FEED && (LIST_FEEDS.includes(feedMode) || feedMode === LINKED)));
  const s = {
    dir, from, back, // from Saved verses and its feed there's no tab to the left: a step back
    real: back || (from + dir >= 0 && from + dir < 4), // false at the ends, where there is nothing to swipe to
    old: current, oldFeed: feed, fresh: null, keepBar: false, arriving: null, committed: false, x: 0, settle: null,
    // How everything was, for putting it back
    vars: [screen, shownScreen, feedMode, browseBook, browseReturn, savedOrder, savedTop, savedScroll, homeScroll, homeShuffle, gear, feedWidth, homeStats],
    started: prefs.get('read_pos', -1) >= 0,
  };
  if (s.oldFeed) s.oldFeed.drop();
  swipe = s;
  if (!s.real) return;
  background.hold();
  if (!back) openTab(from + dir, dir);
  else {
    navDir = dir;
    if (screen === FEED && feedMode === LINKED) { navKeepBar = true; showFeed(linkedFrom, -1); }
    else stepBack();
  }
}

/** The next screen's views are in place (called by runTransition while swiping). */
function placeSwipe() {
  swipe.keepBar = navKeepBar;
  navDir = 1; navKeepBar = false; navVertical = false;
  swipe.fresh = current;
  layoutSwipe();
}

function moveSwipe(dx) {
  const s = swipe, w = root.clientWidth;
  if (!s || s.settle) return;
  if (s.real) s.x = s.dir > 0 ? Math.max(-w, Math.min(0, dx)) : Math.max(0, Math.min(w, dx));
  else { // rubber band: pulls less and less
    const d = s.dir > 0 ? Math.min(0, dx) : Math.max(0, dx);
    s.x = Math.sign(d) * w * .22 * (1 - 1 / (1 + Math.abs(d) / w * 1.6));
  }
  layoutSwipe();
}

const scrimOf = (c) => c && c.view.querySelector(':scope > .scrim');

function layoutSwipe() {
  const s = swipe, w = root.clientWidth, p = w > 0 ? Math.min(1, Math.abs(s.x) / w) : 0;
  const stays = s.keepBar && s.old.bar && s.fresh.bar; // between two feeds the counter stays put and changes halfway
  const shift = (v, x) => { v.style.transform = x ? 'translateX(' + x + 'px)' : ''; };
  const put = (c, x, shown, alpha) => {
    if (!c) return;
    shift(c.view, x);
    const fade = scrimOf(c); // the status bar's fade doesn't slide: its edge would show
    if (fade) { shift(fade, -x); fade.style.opacity = alpha; }
    if (!c.bar) return;
    shift(c.bar, stays ? 0 : x);
    c.bar.style.visibility = !stays || shown ? '' : 'hidden';
  };
  const both = scrimOf(s.old) && scrimOf(s.fresh);
  put(s.old, s.x, p <= .5, both || !s.real ? 1 : 1 - p);
  put(s.fresh, s.x + s.dir * w, p > .5, both ? 0 : p);
  if (!s.real) return;
  if (s.arriving) applyReveal(s.arriving, p);
  background.drag(p);
  if (s.back || s.settle) return;
  const cell = navEl.clientWidth / 4;
  for (const a of nav.ind.getAnimations()) a.cancel();
  shift(nav.ind, cell * (s.from + s.dir * p) + (cell - 32) / 2);
}

function endSwipe(vx, canceled) {
  const s = swipe;
  if (!s || s.settle) return;
  const w = root.clientWidth, p = w > 0 ? Math.abs(s.x) / w : 0;
  let go = p > SWIPE_DISTANCE, speed = 0;
  if (Math.abs(vx) > SWIPE_FLING) { // a flick onward, or back again
    go = (vx < 0) === (s.dir > 0) && p > 0;
    speed = Math.abs(vx);
  }
  s.committed = go && s.real && !canceled;
  const from = s.x, to = s.committed ? -s.dir * w : 0, dist = Math.abs(to - from);
  if (s.committed) {
    if (navigator.vibrate) { try { navigator.vibrate(8); } catch (e) { /* not allowed here */ } }
    updateNavBar();
  } else if (s.real) placeIndicator(true);
  const ms = speed && s.committed ? 3 * dist / speed * 1000 : 160 + 120 * (w > 0 ? dist / w : 0);
  s.settle = tween(transitionsOn() ? Math.max(130, Math.min(280, ms)) : 1, decel(1.5),
    (t) => { s.x = from + (to - from) * t; layoutSwipe(); }, () => swipeDone(s));
}

function swipeDone(s) {
  if (swipe !== s) return;
  if (s.settle) s.settle.cancel();
  s.x = s.committed ? -s.dir * root.clientWidth : 0;
  layoutSwipe();
  swipe = null;
  const stays = s.committed ? s.fresh : s.old, goes = s.committed ? s.old : s.fresh;
  if (goes) { goes.view.remove(); if (goes.bar) goes.bar.remove(); }
  for (const v of [stays.view, stays.bar, scrimOf(stays)]) if (v) { v.style.transform = v.style.visibility = v.style.opacity = ''; }
  if (!s.real) return;
  if (s.committed) {
    if (s.oldFeed) s.oldFeed.destroy();
    if (feed && feed.seen) feed.seen();
    if (document.activeElement && document.activeElement !== document.body) document.activeElement.blur();
    if (screen === BOOKS && booksSearch) booksSearch.focus();
    saveScreen();
  } else {
    if (feed) feed.destroy();
    feed = s.oldFeed;
    current = s.old;
    [screen, shownScreen, feedMode, browseBook, browseReturn, savedOrder, savedTop, savedScroll, homeScroll, homeShuffle, gear, feedWidth, homeStats] = s.vars;
    // Looking at Read without going there isn't starting to read.
    if (!s.started) prefs.put({ read_pos: undefined, read_part: undefined });
  }
  background.release(s.committed);
}

/** Ends a swipe at once: to where it was going, or back if the finger was still down. */
function finishSwipe() {
  const s = swipe;
  if (!s || (s.real && !s.fresh)) return; // none, or it's being built right now
  if (s.settle) s.settle.end();
  else {
    swipeDone(s);
    placeIndicator(true);
  }
}

/** Spots sideways drags across the screens; ones that start out up or down are left to what's underneath. */
function watchSwipes() {
  let id = null, downX = 0, downY = 0, startX = 0, dragging = false, samples = [];
  const typing = (t) => t.tagName === 'INPUT' && t === document.activeElement; // dragging there moves its cursor
  root.addEventListener('pointerdown', (e) => {
    if (id !== null && !e.isPrimary) { // two fingers are something else
      if (dragging) e.stopPropagation(); else id = null;
      return;
    }
    id = null;
    dragging = false;
    finishSwipe();
    if (e.button || !e.isPrimary || !bible || screen === LOADING || spot || filterSheet || cover || typing(e.target)) return;
    id = e.pointerId;
    downX = e.clientX; downY = e.clientY;
    samples = [{ t: e.timeStamp, x: e.clientX }];
  }, true);
  root.addEventListener('pointermove', (e) => {
    if (e.pointerId !== id) return;
    const dx = e.clientX - downX, dy = e.clientY - downY, list = e.getCoalescedEvents ? e.getCoalescedEvents() : [];
    for (const c of list.length ? list : [e]) samples.push({ t: c.timeStamp, x: c.clientX });
    if (samples.length > 60) samples.splice(0, samples.length - 40);
    if (!dragging) {
      if (Math.abs(dx) <= 8 || Math.abs(dx) <= 1.3 * Math.abs(dy)) {
        if (Math.abs(dy) > 8) id = null;
        return;
      }
      dragging = true;
      busyUntil = Infinity; // no taps from this touch
      startX = downX + Math.sign(dx) * 8; // from here, so the screen doesn't jump
      try { root.setPointerCapture(id); } catch (x) { /* pointer already gone */ }
      startSwipe(dx < 0 ? 1 : -1);
    }
    moveSwipe(e.clientX - startX);
  }, true);
  const end = (e) => {
    if (e.pointerId !== id) return;
    id = null;
    if (!dragging) return;
    dragging = false;
    suppressClick();
    const last = samples[samples.length - 1], s = samples.filter((q) => last.t - q.t <= 100), dt = last.t - s[0].t;
    endSwipe(dt > 0 && e.timeStamp - last.t <= 60 ? (last.x - s[0].x) / dt * 1000 : 0, e.type !== 'pointerup');
  };
  root.addEventListener('pointerup', end, true);
  root.addEventListener('pointercancel', end, true);
  // Keeps the browser from turning a swipe that drifts up or down into a scroll.
  root.addEventListener('touchmove', (e) => { if (dragging && e.cancelable) e.preventDefault(); }, { passive: false });
}

function updateNavBar() {
  const active = currentTab();
  nav.cells.forEach((c, i) => {
    c.classList.toggle('on', i === active);
    if (i === active) c.setAttribute('aria-current', 'page'); else c.removeAttribute('aria-current');
  });
  const changed = active !== navActive;
  if (changed && navActive === 3) clearFilter(); // left the Search tab
  if (changed && transitionsOn() && navActive >= 0) {
    const ic = nav.icons[active];
    if (ic.bump) ic.bump.cancel();
    ic.bump = animate(ic, (t) => ({ transform: `scale(${.8 + .2 * t})` }), 260, overshoot(2.5));
  }
  navActive = active;
  placeIndicator(changed);
}

function placeIndicator(anim) {
  if (navActive < 0) return;
  const cell = navEl.clientWidth / 4, x = cell * navActive + (cell - 32) / 2, to = `translateX(${x}px)`;
  const from = getComputedStyle(nav.ind).transform;
  nav.ind.style.transform = to;
  for (const a of nav.ind.getAnimations()) a.cancel();
  if (anim && transitionsOn() && from !== 'none') nav.ind.animate([{ transform: from }, { transform: to }], { duration: 280, easing: GLIDE });
}

function openDaily() { navVertical = true; navDir = 1; showFeed(DAILY, dailyIndex()); }
function leaveDaily(toBottom) { navVertical = true; navDir = -1; pendingHomeScroll = toBottom ? 1e6 : 0; showHome(); }

// ---------------------------------------------------------------- browse and search

function browseScaffold(title, subtitle) {
  clearScreen();
  cascadeIndex = 0;
  const scroll = el('scroll'), col = el('browse');
  scroll.appendChild(col);
  addHeader(col, title, subtitle);
  current.view.appendChild(scroll);
  addStatusScrim();
  runTransition();
  return col;
}

/** Back arrow, title and an optional line under it. */
function addHeader(col, title, subtitle) {
  const back = tap(el('', [text('‹', 30, { color: C.text, center: true })], {
    width: '48px', height: '48px', borderRadius: '24px', display: 'flex', alignItems: 'center', justifyContent: 'center', flex: 'none' }), 'Back', handleBack);
  col.appendChild(el('row', [back, text(title, 24, { color: C.text, bold: true, cls: 'grow' })], { minHeight: '48px', marginBottom: subtitle ? '0' : '4px' }));
  if (subtitle) col.appendChild(text(subtitle, 14, { color: C.sub, mb: 12.19, pad: '0 0 0 48px' }));
}

const sectionLabel = (col, s) => col.appendChild(text(s.toUpperCase(), 12, { color: C.sub, bold: true, ls: .1, pad: '0 4px', mt: 16, mb: 8 }));

/** A grid of tiles that pop in one after another, shortly after the screen slides in. */
function grid(labels, cols, fn) {
  const g = el('grid');
  labels.forEach((l, i) => {
    const t = tap(el('tile frost', [text(l, 15, { color: C.text })], { width: `calc(${100 / cols}% - 8.38px)` }), null, () => fn(i));
    g.appendChild(t);
    popIn(t, 70 + Math.min(cascadeIndex++, 28) * 12);
  });
  return g;
}

function showBooks() {
  finishSwipe();
  screen = BOOKS;
  const col = browseScaffold('Search', null);
  const browse = el('stack');
  sectionLabel(browse, 'Old Testament');
  browse.appendChild(grid(NAMES.slice(0, OT), 2, (i) => openBook(i)));
  sectionLabel(browse, 'New Testament');
  browse.appendChild(grid(NAMES.slice(OT), 2, (i) => openBook(OT + i)));
  const box = searchBox({ scroll: col.parentNode, onIdle: (idle) => { browse.hidden = !idle; } });
  col.append(box.row, box.results, browse);
  box.run();
  // The keyboard comes up as soon as you're here (once a swipe to the tab has finished).
  booksSearch = box;
  if (!swipe) box.focus();
}
let booksSearch = null;

// ---------------------------------------------------------------- one search for everything

/** What the search is narrowed to. Each kind lets any of its choices through; the kinds all have to agree. */
const filter = { only: new Set(), testament: new Set(), topics: new Set(), speakers: new Set() };
const filterCount = () => filter.only.size + filter.testament.size + filter.topics.size + filter.speakers.size;
/** Back to no filter: when the swipe-down search closes or you leave the Search tab. */
const clearFilter = () => { for (const set of Object.values(filter)) set.clear(); };

/** Which verses the filter lets through (1 = yes), or null when nothing is filtered. */
function filterMask() {
  if (!filterCount()) return null;
  const B = bible, T = B.tags, n = B.count, mask = new Uint8Array(n).fill(1);
  const keep = (fill) => {
    const m = new Uint8Array(n);
    fill(m);
    for (let i = 0; i < n; i++) mask[i] &= m[i];
  };
  if (filter.only.size) {
    keep((m) => {
      if (filter.only.has('saved')) for (const i of savedIndexes()) m[i] = 1;
      if (filter.only.has('notes')) for (const [k] of myNotes.all()) { const i = likes.indexIn(B, k); if (i >= 0) m[i] = 1; }
    });
  }
  if (filter.testament.size === 1) keep((m) => { for (const i of T.lists[T.oldTestament + [...filter.testament][0]]) m[i] = 1; });
  for (const set of [filter.topics, filter.speakers]) {
    if (set.size) keep((m) => { for (const t of set) for (const i of T.lists[t]) m[i] = 1; });
  }
  return mask;
}

const FILTER_ICON = '<svg viewBox="0 0 24 24"><g fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><path d="M4,7h9M17,7h3M4,17h3M11,17h9"/><circle cx="15" cy="7" r="2.2"/><circle cx="9" cy="17" r="2.2"/></g></svg>';

/**
 * The search bar with its filter button, and the results under it: books and verse references, topics and
 * speakers, your notes, your saved verses and every verse whose words match, all narrowed by the filter.
 * o.scroll: the scroller the results are in (more come as you near its end). o.onIdle(idle): nothing typed or filtered.
 */
function searchBox(o) {
  const input = document.createElement('input');
  input.className = 'search';
  input.type = 'search';
  input.placeholder = 'Search verses, notes, topics…';
  input.setAttribute('aria-label', 'Search');
  input.enterKeyHint = 'search';
  input.autocomplete = 'off';
  input.setAttribute('autocorrect', 'off');
  input.autocapitalize = 'off';
  input.spellcheck = false;
  input.value = o.fresh ? '' : searchQuery;
  const badge = el('fbadge');
  const fbtn = el('fbtn frost', [el('fic'), badge]);
  fbtn.firstChild.innerHTML = FILTER_ICON;
  const row = el('srch', [input, fbtn].concat(o.extra ? [o.extra] : []));
  const results = el('stack results');
  const showBadge = () => {
    const n = filterCount();
    badge.textContent = n ? String(n) : '';
    fbtn.classList.toggle('on', n > 0);
    fbtn.setAttribute('aria-label', n ? 'Filter, ' + n + ' on' : 'Filter');
  };
  tap(fbtn, 'Filter', () => { bump(fbtn); input.blur(); openFilter(() => { showBadge(); run(); }); });
  showBadge();
  let gen = 0, more = null;
  const scroller = () => o.scroll || results;
  const onScroll = () => { if (more && scroller().scrollTop + 2.5 * scroller().clientHeight > scroller().scrollHeight) more(); };
  const label = (s) => text(s, 12, { color: C.sub, bold: true, ls: .08, pad: '0 4px', mt: 14, mb: 4 });
  function run() {
    const my = ++gen, q = input.value.trim();
    if (!o.fresh) searchQuery = input.value;
    more = null;
    results.replaceChildren();
    const mask = filterMask(), idle = !q && !mask;
    if (o.onIdle) o.onIdle(idle);
    if (idle) return;
    let shown = 0;
    const add = (row, into) => { (into || results).appendChild(row); if (shown < 9) popIn(row, shown * 22); shown++; };
    const needle = normalizeText(q);
    if (q && !mask) {
      for (const h of references(bible, q)) {
        add(resultRow(h.title, h.subtitle, '', h.index < 0 ? 1 : 3, () => (h.index < 0 ? openBook(h.book) : openVerse(h.index))));
      }
      // Topics and speakers by name: they open as a feed of their verses.
      const T = bible.tags, names = [];
      if (letterCount(needle) >= 2) {
        for (let t = 0; t < T.oldTestament; t++) {
          const n = normalizeText(T.names[t]);
          if (n.includes(needle)) names.push([t, n.startsWith(needle) ? 0 : 1]);
        }
      }
      names.sort((x, y) => x[1] - y[1] || T.lists[y[0]].length - T.lists[x[0]].length);
      for (const [t] of names.slice(0, 5)) {
        add(resultRow(T.names[t], (t < T.messages ? 'Topic' : 'Speaker') + ' · ' + countOf(T.lists[t].length), '', 1, () => { closeSpot(false); openTopic(t); }));
      }
    }
    // Your notes: the note's words or its verse's.
    const noteHits = [];
    for (const [k, , t] of myNotes.all()) {
      const i = likes.indexIn(bible, k);
      if (i < 0 || (mask && !mask[i])) continue;
      if (!q || normalizeText(t).includes(needle) || normalizeText(likes.ref(k)).includes(needle) || normalizeText(bible.text[i]).includes(needle)) noteHits.push([k, t, i]);
    }
    const wantNotes = !mask || !filter.only.size || filter.only.has('notes');
    if (noteHits.length && wantNotes && (q || filter.only.has('notes'))) {
      results.appendChild(label('YOUR NOTES · ' + noteHits.length));
      for (const [k, t, i] of noteHits.slice(0, 20)) add(resultRow(likes.ref(k), t.replace(/\s+/g, ' ').trim(), needle, 3, () => openVerse(i)));
    }
    const savedHits = savedIndexes().filter((i) => (!mask || mask[i]) && (!q || normalizeText(bible.text[i]).includes(needle) || normalizeText(bible.ref(i)).includes(needle)));
    const wantSaved = !mask || !filter.only.size || filter.only.has('saved');
    if (savedHits.length && wantSaved && (q || filter.only.has('saved'))) {
      results.appendChild(label('SAVED VERSES · ' + savedHits.length));
      for (const i of savedHits.slice(0, 20)) add(resultRow(bible.ref(i), bible.text[i], needle, 3, () => openVerse(i)));
    }
    if (q && letterCount(needle) < 3 && !mask) {
      if (!shown) results.appendChild(text('No matches', 13, { color: C.sub, pad: '0 4px', mt: 12 }));
      return;
    }
    const status = label(q ? 'Searching verses…' : 'Finding verses…');
    results.appendChild(status);
    setTimeout(async () => {
      if (my !== gen) return; // the user kept typing
      let found;
      if (q) found = (await bible.search(needle, Infinity, mask)).found;
      else { found = []; for (let i = 0; i < mask.length; i++) if (mask[i]) found.push(i); }
      if (my !== gen) return;
      if (!found.length) {
        if (!shown) { status.set('No matches'); status.inner.style.fontWeight = '400'; status.inner.style.letterSpacing = '0'; } else status.remove();
        return;
      }
      status.set('VERSES · ' + found.length.toLocaleString() + (found.length === 1 ? ' match' : ' matches'));
      let at = 0;
      more = () => {
        const f = document.createDocumentFragment();
        for (const end = Math.min(found.length, at + 30); at < end; at++) {
          const i = found[at];
          const row = resultRow(bible.ref(i), bible.text[i], needle, 3, () => openVerse(i));
          f.appendChild(row);
          if (at < 9) popIn(row, at * 22);
        }
        results.appendChild(f);
        if (at >= found.length) more = null;
      };
      more();
      onScroll();
    }, q ? 200 : 0);
  }
  input.addEventListener('input', run);
  input.addEventListener('keydown', (e) => {
    e.stopPropagation();
    if (e.key === 'Escape' && o.onEscape) { e.preventDefault(); o.onEscape(); return; }
    if (e.key !== 'Enter') return;
    e.preventDefault();
    const first = results.querySelector('.tap');
    if (first) first.click(); else input.blur();
  });
  (o.scroll || results).addEventListener('scroll', onScroll, { passive: true });
  return {
    row, results, input, run,
    focus: () => { input.focus({ preventScroll: true }); const n = input.value.length; try { input.setSelectionRange(n, n); } catch (e) { /* search inputs */ } },
  };
}
let searchQuery = '';

/** A search result opened: in Read, at that verse (the Spotlight search closes first). */
function openVerse(i) {
  closeSpot(false);
  navDir = 1;
  showFeed(READ, i);
}

/** The filter, as a sheet of choices you can pick any number of. onChange runs after each. */
function openFilter(onChange) {
  if (filterSheet) return;
  const anim = transitionsOn(), T = bible.tags;
  const panel = el('fill fpanel'), dim = el('fill dim'), card = el('sheet filter');
  card.setAttribute('role', 'dialog');
  card.setAttribute('aria-label', 'Filter');
  const chips = [];
  const chip = (label, set, value) => {
    const c = tap(el('chip', [text(label, 14, { bold: true, cls: 'one' })]), label, () => {
      bump(c);
      if (set.has(value)) set.delete(value); else set.add(value);
      for (const x of chips) if (x.set === set && x.value === value) paint(x);
      clear.hidden = !filterCount();
      onChange();
    });
    c.set = set; c.value = value; c.label = normalizeText(label);
    const paint = (x) => { const on = x.set.has(x.value); x.classList.toggle('on', on); x.setAttribute('aria-pressed', on); };
    paint(c);
    chips.push(c);
    return c;
  };
  const group = (title, kids) => {
    const g = el('fgroup', [text(title, 12, { color: C.sub, bold: true, ls: .1, pad: '0 4px', mb: 8 }), el('chips', kids)]);
    g.kids = kids;
    return g;
  };
  const clear = pill('Clear', 'var(--track)', C.text, () => {
    clearFilter();
    for (const x of chips) { x.classList.remove('on'); x.setAttribute('aria-pressed', 'false'); }
    clear.hidden = true;
    onChange();
  });
  clear.hidden = !filterCount();
  const head = el('row', [text('Filter', 20, { color: C.text, bold: true, cls: 'grow' }), clear], { marginBottom: '12px' });
  const find = document.createElement('input');
  find.className = 'search small';
  find.type = 'search';
  find.placeholder = 'Find a topic, tag or speaker';
  find.setAttribute('aria-label', 'Find a topic, tag or speaker');
  find.autocomplete = 'off';
  const byName = (a, b) => T.names[a].localeCompare(T.names[b]);
  const top = topTopics().map(([t]) => t);
  const speakers = [...Array(T.oldTestament - T.messages).keys()].map((k) => k + T.messages).sort((a, b) => T.lists[b].length - T.lists[a].length);
  const groups = [
    group('SHOW', [chip('Saved verses', filter.only, 'saved'), chip('Your notes', filter.only, 'notes')]),
    group('TESTAMENT', [chip('Old Testament', filter.testament, 0), chip('New Testament', filter.testament, 1)]),
    group('YOUR TOPICS', top.map((t) => chip(T.names[t], filter.topics, t))),
    group('ALL TAGS', [...Array(T.messages).keys()].sort(byName).map((t) => chip(T.names[t], filter.topics, t))),
    group('SPEAKERS', speakers.map((t) => chip(T.names[t], filter.speakers, t))),
  ];
  const nothing = text('Nothing by that name', 14, { color: C.sub, pad: '4px 4px 0' });
  nothing.hidden = true;
  find.addEventListener('input', () => {
    const q = normalizeText(find.value.trim());
    let any = false;
    groups.forEach((g, k) => {
      if (k < 2) { g.hidden = !!q; return; }
      let n = 0;
      for (const c of g.kids) { const ok = !q || c.label.includes(q); c.hidden = !ok; if (ok) n++; }
      g.hidden = !n;
      if (n) any = true;
    });
    nothing.hidden = !q || any;
  });
  find.addEventListener('keydown', (e) => { e.stopPropagation(); if (e.key === 'Enter') { e.preventDefault(); find.blur(); } });
  const body = el('fbody', [find, ...groups, nothing]);
  const done = pill('Done', 'var(--text)', 'var(--bg)', () => closeFilter());
  card.append(head, body, el('nrow', [el('grow'), done]));
  dim.addEventListener('click', () => closeFilter());
  panel.append(dim, card);
  panels.appendChild(panel);
  filterSheet = { panel, dim, card };
  syncHistory();
  if (!anim) return;
  animate(dim, (t) => ({ opacity: t }), 220, (t) => Math.cos((t + 1) * Math.PI) / 2 + .5);
  animate(card, (t) => ({ opacity: clamp01(t * 1.6), transform: `translateY(${(1 - t) * 40}px) scale(${.94 + .06 * t})` }), 340, overshoot(.8));
  popIn(head, 60);
  popIn(body, 110);
}
let filterSheet = null;

function closeFilter() {
  const s = filterSheet;
  if (!s) return;
  filterSheet = null;
  syncHistory();
  if (!transitionsOn()) { s.panel.remove(); return; }
  s.panel.style.pointerEvents = 'none';
  for (const c of s.panel.children) c.style.pointerEvents = 'none';
  s.dim.animate([{ opacity: 1 }, { opacity: 0 }], { duration: 200, easing: 'cubic-bezier(.3642,0,.6358,1)', fill: 'forwards' });
  const a = animate(s.card, (t) => ({ opacity: 1 - t, transform: `translateY(${t * 40}px) scale(${1 - .04 * t})` }), 200, accel(1.4));
  a.effect.updateTiming({ fill: 'both' });
  a.onfinish = () => s.panel.remove();
}

// ---------------------------------------------------------------- Spotlight: swipe down on Home to search

let spot = null;

/** The search that comes down over Home: everything behind blurs and the bar drops in from the top. */
function makeSpot() {
  const blur = el('fill spotblur'), bar = el('spotbar'), scroll = el('spotscroll');
  const cancel = tap(el('spotcancel', [text('Cancel', 16, { bold: true, color: C.text })]), 'Cancel', () => closeSpot(true));
  const box = searchBox({ scroll, extra: cancel, fresh: true, onEscape: () => closeSpot(true) });
  bar.appendChild(box.row);
  scroll.appendChild(box.results);
  const panel = el('fill spot', [blur, scroll, bar]);
  // A tap on the blur itself (not a result) closes it, as does a drag upwards.
  scroll.addEventListener('click', (e) => { if (e.target === scroll || e.target === box.results) closeSpot(true); });
  let y0 = null;
  panel.addEventListener('touchstart', (e) => { y0 = scroll.scrollTop <= 0 && e.touches.length === 1 ? e.touches[0].clientY : null; }, { passive: true });
  panel.addEventListener('touchmove', (e) => { if (y0 !== null && y0 - e.touches[0].clientY > 70) { y0 = null; closeSpot(true); } }, { passive: true });
  return { panel, blur, bar, scroll, box, p: 0 };
}

/** Partway down (p from 0 to 1, more past 1 while still pulling). */
function placeSpot(s, p) {
  s.p = p;
  const t = clamp01(p);
  s.blur.style.opacity = t;
  s.bar.style.opacity = clamp01(p * 1.4);
  s.bar.style.transform = `translateY(${(t - 1) * 64 + Math.max(0, p - 1) * 14}px)`;
  s.scroll.style.opacity = 0;
}

function openSpot(fromPull) {
  if (!spot) { spot = makeSpot(); panels.appendChild(spot.panel); placeSpot(spot, 0); }
  const s = spot, from = s.p;
  s.open = true;
  s.box.run();
  s.box.focus(); // in the touch's own handler, so the phone brings up its keyboard
  syncHistory();
  if (!transitionsOn()) { placeSpot(s, 1); s.scroll.style.opacity = 1; return; }
  s.anim = tween(fromPull ? 320 : 380, overshoot(fromPull ? .6 : 1), (t) => placeSpot(s, from + (1 - from) * t), () => { s.anim = null; });
  s.scroll.animate([{ opacity: 0, transform: 'translateY(-8px)' }, { opacity: 1, transform: 'none' }],
    { duration: 260, delay: 90, easing: 'cubic-bezier(.2,0,0,1)', fill: 'forwards' });
}

/** Back up and away. anim: slide; otherwise at once (a result was opened). */
function closeSpot(anim) {
  const s = spot;
  if (!s) return;
  spot = null;
  clearFilter();
  if (s.anim) s.anim.cancel();
  s.box.input.blur();
  syncHistory();
  if (!anim || !transitionsOn()) { s.panel.remove(); return; }
  s.panel.style.pointerEvents = 'none';
  for (const c of s.panel.children) c.style.pointerEvents = 'none';
  const from = s.p;
  s.scroll.getAnimations().forEach((a) => a.cancel());
  s.scroll.animate([{ opacity: 1 }, { opacity: 0 }], { duration: 140, fill: 'forwards' });
  tween(240, accel(1.4), (t) => placeSpot(s, from * (1 - t)), () => s.panel.remove());
}

/** Home's pull down from the top: the bar follows the finger; far enough, and it opens. */
function pullPastTop(scroll) {
  let id = null, downY = 0, lift = 0, pulling = false, sideways = false;
  const top = () => scroll.scrollTop <= 0;
  const move = (x, y, dx) => {
    if (swipe || settings || tutorial) return false;
    if (!pulling) {
      if (sideways || Math.abs(dx) > Math.abs(y - downY)) { if (Math.abs(dx) > 8) sideways = true; return false; }
      if (y - downY > 8 && top()) {
        pulling = true;
        downY = y;
        if (!spot) { spot = makeSpot(); panels.appendChild(spot.panel); }
      } else return false;
    }
    lift = Math.max(0, y - downY);
    placeSpot(spot, Math.min(1.6, lift / 110));
    return true;
  };
  const up = (ok) => {
    if (!pulling) return;
    pulling = false;
    suppressClick();
    if (!spot) return;
    if (ok && lift >= 110 * .7) { openSpot(true); return; }
    const s = spot;
    spot = null;
    const from = s.p;
    tween(200, decel(1.6), (t) => placeSpot(s, from * (1 - t)), () => s.panel.remove());
  };
  let x0 = 0;
  scroll.addEventListener('touchstart', (e) => {
    if (e.touches.length !== 1) { id = null; return; }
    id = e.touches[0].identifier; downY = e.touches[0].clientY; x0 = e.touches[0].clientX; lift = 0; pulling = false; sideways = false;
  }, { passive: true });
  scroll.addEventListener('touchmove', (e) => {
    const t = [...e.changedTouches].find((x) => x.identifier === id);
    if (!t) return;
    const claim = move(t.clientX, t.clientY, t.clientX - x0);
    if (claim && e.cancelable) e.preventDefault();
  }, { passive: false });
  const end = (ok) => (e) => { if ([...e.changedTouches].some((x) => x.identifier === id)) { id = null; up(ok); } };
  scroll.addEventListener('touchend', end(true));
  scroll.addEventListener('touchcancel', end(false));
  scroll.addEventListener('pointerdown', (e) => { // mouse (the computer preview)
    if (e.pointerType !== 'mouse' || e.button) return;
    downY = e.clientY; x0 = e.clientX; lift = 0; pulling = false; sideways = false;
    const mv = (m) => move(m.clientX, m.clientY, m.clientX - x0), fin = () => { removeEventListener('pointermove', mv); removeEventListener('pointerup', fin); up(true); };
    addEventListener('pointermove', mv);
    addEventListener('pointerup', fin);
  });
}

/** One line of a result, with every occurrence of the needle in bold. marks: [from, to] pairs. */
function markLine(s, from, to, marks) {
  const line = el('');
  let at = from;
  for (const [a, b] of marks) {
    const x = Math.max(a, from), y = Math.min(b, to);
    if (x >= y) continue;
    line.append(s.slice(at, x));
    const bold = document.createElement('b');
    bold.style.color = C.text;
    bold.textContent = s.slice(x, y);
    line.append(bold);
    at = y;
  }
  line.append(s.slice(at, to));
  return line;
}

/** Text broken Android's way, cut with an ellipsis after maxLines. marks: [from, to] pairs in bold. */
function clippedText(sub, sp, width, maxLines, marks) {
  const t = text('', sp, { color: C.sub, mt: 1.9 });
  const starts = breakLines(sub, sp, width, { sans: true, best: true, marks }), n = Math.min(starts.length, maxLines);
  t.inner.replaceChildren();
  for (let k = 0; k < n; k++) {
    const last = k === n - 1, line = markLine(sub, starts[k], last ? sub.length : starts[k + 1], marks);
    line.className = last && starts.length > maxLines ? 'cut' : 'line';
    t.inner.appendChild(line);
  }
  return t;
}

function resultRow(title, sub, needle, maxLines, fn) {
  const marks = [];
  if (needle) {
    const norm = normalizeText(sub);
    if (norm.length === sub.length) {
      for (let at = norm.indexOf(needle); at >= 0; at = norm.indexOf(needle, at + needle.length)) marks.push([at, at + needle.length]);
    }
  }
  const t = clippedText(sub, 14, root.getBoundingClientRect().width - 2 * 16 - 2 * 16, maxLines, marks);
  return tap(el('frost', [text(title, 16, { color: C.text, bold: true }), t], { borderRadius: '16px', padding: '12.28px 16px', margin: '4.19px 0' }), null, fn);
}

function openBook(b) {
  browseBook = b;
  if (bible.chapterCount(b) === 1) showVerses(b, 1); else showChapters(b);
}

function showChapters(b) {
  finishSwipe();
  screen = CHAPTERS;
  browseBook = b;
  const col = browseScaffold(NAMES[b], 'Choose a chapter');
  col.appendChild(grid(Array.from({ length: bible.chapterCount(b) }, (_, i) => String(i + 1)), 5, (i) => showVerses(b, i + 1)));
}

function showVerses(b, ch) {
  finishSwipe();
  screen = VERSES;
  browseBook = b;
  prefs.put({ browse_verses_book: b, browse_verses_chapter: ch });
  const name = b === PSALMS ? 'Psalm' : NAMES[b];
  const col = browseScaffold(bible.chapterCount(b) === 1 ? NAMES[b] : name + ' ' + ch, 'Choose a verse to start scrolling from');
  const start = bible.chapterStart[b][ch - 1], end = bible.chapterEnd(b, ch);
  col.appendChild(grid(bible.verse.slice(start, end).map(String), 5, (i) => showFeed(READ, start + i)));
}

// ---------------------------------------------------------------- saved verses

const countOf = (n) => (n === 1 ? '1 verse' : n.toLocaleString() + ' verses');
const verses = (n) => (n === 1 ? '1 verse' : n + ' verses');

/** Saved verses that exist in this translation, newest first, as verse indexes. */
const savedIndexes = () => likes.newestFirst().map((k) => likes.indexIn(bible, k)).filter((i) => i >= 0);

/** The list of liked verses, newest first, with export and import. Rows are added as you scroll. */
function showSaved() {
  finishSwipe();
  screen = SAVED;
  clearScreen();
  const ids = likes.newestFirst(), n = ids.length, times = new Map(ids.map((k) => [k, likes.time(k)]));
  savedOrder = savedIndexes();
  const scroll = el('scroll'), col = el('browse');
  scroll.appendChild(col);
  addHeader(col, 'Saved verses', n ? countOf(n) : 'Verses you like are kept here');
  const tools = el('tools', [n ? glassPill('Export', exportLikes) : null, glassPill('Import', importLikes)]);
  col.appendChild(tools);
  popIn(tools, 70);
  if (!n) {
    const heart = heartIcon(56);
    heart.el.style.margin = '0 auto';
    heart.el.style.color = C.sub;
    const empty = el('', [heart.el, text('No saved verses yet', 17, { color: C.text, bold: true, center: true, mt: 16 }),
      text('Double-tap a verse while you read, or tap its heart.', 14, { color: C.sub, center: true, mt: 4 })], { padding: '72px 24px 0' });
    col.appendChild(empty);
    popIn(empty, 110);
  }
  // Its own search: a verse's words or its reference.
  let rows = ids, shown = 0, needle = '';
  const list = el('stack');
  const more = (to, first) => {
    const f = document.createDocumentFragment();
    for (; shown < Math.min(rows.length, to); shown++) {
      const row = savedRow(rows[shown], times, scroll, needle);
      f.appendChild(row);
      if (first && shown < 12) popIn(row, 110 + shown * 24);
    }
    list.appendChild(f);
  };
  const fill = () => { while (shown < rows.length && scroll.scrollTop + 2.5 * scroll.clientHeight > scroll.scrollHeight) more(shown + 30); };
  if (n) {
    const input = document.createElement('input');
    input.className = 'search';
    input.type = 'search';
    input.placeholder = 'Search your saved verses';
    input.setAttribute('aria-label', 'Search your saved verses');
    input.enterKeyHint = 'search';
    input.autocomplete = 'off';
    input.value = savedQuery;
    const apply = () => {
      savedQuery = input.value;
      needle = normalizeText(savedQuery.trim());
      rows = needle ? ids.filter((k) => {
        const i = likes.indexIn(bible, k);
        return normalizeText(likes.ref(k)).includes(needle) || (i >= 0 && normalizeText(bible.text[i]).includes(needle));
      }) : ids;
      shown = 0;
      list.replaceChildren();
      if (!rows.length) list.appendChild(text('No saved verses match', 13, { color: C.sub, pad: '0 4px', mt: 12 }));
    };
    input.addEventListener('input', () => { apply(); more(16, false); fill(); });
    input.addEventListener('keydown', (e) => { e.stopPropagation(); if (e.key === 'Enter') { e.preventDefault(); input.blur(); } });
    col.appendChild(input);
    popIn(input, 90);
    apply();
  }
  col.appendChild(list);
  current.view.appendChild(scroll);
  more(16, savedTop < 0);
  if (savedTop > 0) {
    while (shown < rows.length && scroll.scrollHeight < savedTop + 2 * scroll.clientHeight) more(shown + 60);
    scroll.scrollTop = savedTop;
  }
  savedTop = -1;
  scroll.addEventListener('scroll', fill, { passive: true });
  requestAnimationFrame(fill);
  savedScroll = scroll;
  addStatusScrim();
  runTransition();
}

function savedRow(id, times, scroll, needle) {
  const idx = likes.indexIn(bible, id), words = el('grow');
  const sub = idx >= 0 ? bible.text[idx] : 'Not in the ' + bible.title, marks = [];
  if (needle) {
    const norm = normalizeText(sub);
    if (norm.length === sub.length) for (let a = norm.indexOf(needle); a >= 0; a = norm.indexOf(needle, a + needle.length)) marks.push([a, a + needle.length]);
  }
  words.append(text(likes.ref(id), 16, { color: C.text, bold: true }), clippedText(sub, 14, root.getBoundingClientRect().width - 32.1 - 70, 3, marks));
  const icon = heartIcon(22);
  icon.set(true);
  const heart = el('rowheart', [icon.el]);
  // Un-liking here keeps the row in place (dimmed) until you leave, so a slip is one tap to undo.
  tap(heart, 'Unlike ' + likes.ref(id), (e) => {
    e.stopPropagation();
    bump(heart);
    const on = !likes.time(id);
    if (on) likes.add(id, times.get(id)); else likes.remove(id);
    savedOrder = savedIndexes();
    icon.animate(on);
    heart.setAttribute('aria-label', (on ? 'Unlike ' : 'Like ') + likes.ref(id));
    words.style.opacity = on ? 1 : .45;
  });
  heart.addEventListener('pointerdown', (e) => e.stopPropagation());
  heart.addEventListener('keydown', (e) => e.stopPropagation());
  const row = el('frost saved', [words, heart]);
  if (idx >= 0) {
    tap(row, null, () => {
      const at = savedOrder.indexOf(idx);
      if (at < 0) return;
      savedTop = scroll.scrollTop;
      showFeed(MY_SAVED, at);
    });
  }
  return row;
}

// ---------------------------------------------------------------- streak and progress

const homePage = () => [SAVED, STREAK, STATS, TESTAMENT, NOTES, TOPICS, SETTINGS].includes(screen);
const days = (n) => (n === 1 ? '1 day' : n.toLocaleString() + ' days');

/** The streak, beside the gear: a flame and the days in a row. */
function streakPill() {
  const n = streak.current();
  const flame = el('flame');
  flame.innerHTML = svg('flame');
  const num = text(String(n), 17, { color: C.text, bold: true });
  const st = tap(el('streak frost', [flame, num]), 'Streak: ' + days(n), () => { bump(st); showStreak(); });
  homeStats = Object.assign(homeStats || {}, { num, st, flame });
  return st;
}

/** Above the verse of the day: how much of the Bible you've read. */
function progressTile() {
  const read = reading.total(bible);
  const pct = text(percent(read, bible.count), 22, { color: C.text, bold: true });
  const fill = el('meter-fill');
  fill.style.transform = `scaleX(${shown(read / bible.count)})`;
  const pr = tap(el('stat frost', [el('grow', [el('row', [pct, text('of the Bible', 12, { color: C.sub, bold: true, pad: '0 0 0 6px' })],
    { alignItems: 'baseline' }), el('meter', [fill])])]), 'Statistics: ' + percent(read, bible.count) + ' of the Bible read', () => { bump(pr); showStats(); });
  pr.style.marginBottom = '10px';
  pr.style.flex = 'none';
  homeStats = Object.assign(homeStats || {}, { pct, fill, pr });
  return pr;
}

/** New numbers on Home's tiles. grow: the streak just went up, so its flame flickers. */
function refreshStats(grow) {
  const h = homeStats;
  if (!h || !bible || screen !== HOME) return;
  const n = streak.current(), read = reading.total(bible), p = percent(read, bible.count);
  h.num.set(String(n));
  h.st.setAttribute('aria-label', 'Streak: ' + days(n));
  h.pct.set(p);
  h.pr.setAttribute('aria-label', 'Statistics: ' + p + ' of the Bible read');
  h.fill.style.transform = `scaleX(${shown(read / bible.count)})`;
  if (grow && transitionsOn()) bump(h.flame);
}

/** A month at a time, newest first, with the days you opened the app filled in. */
function showStreak() {
  finishSwipe();
  screen = STREAK;
  const n = streak.current(), best = streak.longest();
  const col = browseScaffold('Streak', n ? days(n) + ' in a row' : 'Open the app each day to start one');
  const tile = (v, label) => el('stat frost tall', [text(v, 22, { color: C.text, bold: true, center: true }), text(label, 12, { color: C.sub, bold: true, center: true, mt: 2 })]);
  const tiles = el('row', [tile(String(n), 'Current'), tile(String(best), 'Longest'), tile(streak.count().toLocaleString(), 'Days opened')], { gap: '8px', margin: '4px 0 6px' });
  col.appendChild(tiles);
  popIn(tiles, 70);
  dayLog.flush(); // today's time so far
  picked = null;
  const now = new Date(), today = dayNumber(now), first = new Date(Date.UTC(1970, 0, 1 + streak.first()));
  let y = now.getFullYear(), m = now.getMonth(), k = 0;
  const lastY = first.getUTCFullYear(), lastM = first.getUTCMonth();
  while (y > lastY || (y === lastY && m >= lastM)) {
    const card = monthCard(y, m, today);
    col.appendChild(card);
    if (k < 6) popIn(card, 110 + k * 45);
    k++;
    if (--m < 0) { m = 11; y--; }
  }
}

function monthCard(y, m, today) {
  const name = new Date(y, m, 1).toLocaleDateString(undefined, { month: 'long', year: 'numeric' });
  const g = el('cal');
  for (const d of ['S', 'M', 'T', 'W', 'T', 'F', 'S']) g.appendChild(text(d, 12, { color: C.sub, bold: true, center: true, cls: 'wd' }));
  const start = new Date(y, m, 1).getDay(), count = new Date(y, m + 1, 0).getDate(), d0 = dayNumber(new Date(y, m, 1));
  for (let i = 0; i < start; i++) g.appendChild(el(''));
  for (let i = 0; i < count; i++) {
    const d = d0 + i, col = (start + i) % 7, on = streak.has(d);
    const cell = el('day' + (on ? ' on' : '') + (d === today ? ' today' : '') + (d > today ? ' later' : ''));
    if (on && col > 0 && i > 0 && streak.has(d - 1)) cell.classList.add('l');
    if (on && col < 6 && i < count - 1 && streak.has(d + 1)) cell.classList.add('r');
    cell.appendChild(el('dot', [text(String(i + 1), 14, { bold: on || d === today, center: true })]));
    g.appendChild(cell);
    if (on) {
      const label = new Date(y, m, i + 1).toLocaleDateString(undefined, { weekday: 'long', month: 'long', day: 'numeric' });
      tap(cell, label, () => pickDay(card, cell, d, label));
      cell.setAttribute('aria-expanded', 'false');
    }
  }
  const card = el('month frost', [text(name, 16, { color: C.text, bold: true, mb: 10, pad: '0 4px' }), g]);
  return card;
}

let picked = null; // the day open on the streak calendar: { card, cell, day, box }

/** How long, in words: "< 1 min", "18 min", "1 hr 5 min". */
function duration(s) {
  const min = Math.floor(s / 60);
  if (min < 1) return '< 1 min';
  return min < 60 ? min + ' min' : Math.floor(min / 60) + ' hr' + (min % 60 ? ' ' + (min % 60) + ' min' : '');
}

/** A day on the calendar: what you read that day and how long you spent in the app. Again: closes. */
function pickDay(card, cell, day, label) {
  const old = picked;
  if (old && old.card === card && old.day !== day) {
    // Another day in the same month: the open details stay put and only their numbers change. (Closing
    // one drawer while opening another in the same card would stack both for a moment.)
    old.cell.classList.remove('picked');
    old.cell.setAttribute('aria-expanded', 'false');
    cell.classList.add('picked');
    cell.setAttribute('aria-expanded', 'true');
    const dir = day > old.day ? 1 : -1; // a later day comes in from the right
    Object.assign(old, { cell, day });
    swapDay(old.box, day, label, dir);
    return;
  }
  if (old) closeDay(old);
  picked = null;
  if (old && old.day === day) return;
  const box = el('daybox', [dayInner(day, label)]);
  box.setAttribute('role', 'region');
  dayLabel(box, day, label);
  card.appendChild(box);
  cell.classList.add('picked');
  cell.setAttribute('aria-expanded', 'true');
  picked = { card, cell, day, box };
  if (transitionsOn()) {
    const h = box.scrollHeight;
    // Opens like a drawer first; the day's numbers come in once it has nearly finished.
    box.animate([{ height: '0px' }, { height: h + 'px' }], { duration: 260, easing: 'cubic-bezier(.2,0,0,1)' });
    box.firstChild.animate([{ opacity: 0, transform: 'translateY(-6px)' }, { opacity: 1, transform: 'none' }],
      { duration: 200, delay: 150, easing: 'ease-out', fill: 'backwards' });
  }
}

/** A day's details: its date, then what you read and how long you were in the app. */
function dayInner(day, label) {
  const tile = (i) => el('stat tall dtile', [dayText(day, i)]);
  return el('', [el('dslot', [dateText(label)]),
    el('row', [tile(0), tile(1), tile(2)], { gap: '8px' })],
  { paddingTop: '12px' });
}

function dateText(label) {
  return text(label, 13, { color: C.sub, bold: true, pad: '0 4px', mb: 8 });
}

/** What tile i of a day's details says: a value, and under it what it counts. */
function dayText(day, i) {
  const [v, s, all] = dayLog.get(day);
  const [value, sub] = i === 0 ? [v.toLocaleString(), v === 1 ? 'verse read' : 'verses read']
    : i === 1 ? [percent(all, bible.count), 'through the Bible'] : [duration(s), 'in the app'];
  // Long values ("1 hr 30 min") get a smaller size so they fit on one line.
  // Its line is always as tall as a 20 one, so a smaller value doesn't make the tile shorter.
  const line = (Math.ceil(ROBOTO.top * 20 * D) + Math.ceil(ROBOTO.bottom * 20 * D)) / D;
  const val = el('dval', [text(value, value.length > 9 ? 14 : value.length > 7 ? 16 : 20, { color: C.text, bold: true, center: true, cls: 'one' })],
    { height: line + 'px' });
  return el('dtext', [val, text(sub, 12, { color: C.sub, bold: true, center: true, mt: 2 })]);
}

function dayLabel(box, day, label) {
  const [v, s, all] = dayLog.get(day);
  box.setAttribute('aria-label', label + ': ' + v + ' verses read, ' + percent(all, bible.count) + ' through the Bible, ' + duration(s) + ' in the app');
}

/**
 * New day in open details. The tiles stay where they are: the text in each, and the date above them,
 * slides and shrinks out one way as the next day's slides and grows in from the other (dir 1: a later
 * day, from the right). The drawer keeps its height.
 */
function swapDay(box, day, label, dir) {
  dayLabel(box, day, label);
  const inner = box.firstChild, tiles = inner.querySelectorAll('.dtile');
  const w = tiles[0].offsetWidth * 0.6;
  slideSwap(inner.firstChild, dateText(label), dir, w, 'left center');
  tiles.forEach((t, i) => slideSwap(t, dayText(day, i), dir, w));
}

/**
 * Puts next in holder in place of what's there: the old slides out (dir 1: to the left) as the new slides
 * in from the other side. Each zooms as it slides (out: shrinking, in: growing), and the new one starts a
 * little later, so the two never sit on top of each other. origin: the point they zoom around.
 */
function slideSwap(holder, next, dir, w, origin) {
  // A quick second tap: whatever was still leaving goes now.
  holder.querySelectorAll(':scope > .leaving').forEach((x) => x.remove());
  const prev = holder.firstElementChild;
  holder.appendChild(next);
  if (!prev) return;
  if (!transitionsOn()) { prev.remove(); return; }
  if (origin) prev.style.transformOrigin = next.style.transformOrigin = origin;
  const at = getComputedStyle(prev).transform, op = getComputedStyle(prev).opacity;
  prev.getAnimations().forEach((a) => a.cancel());
  prev.classList.add('leaving');
  // It starts fading at once (it would seem to blink out if it faded only at the end of its slide).
  prev.animate([{ opacity: op }, { opacity: 0 }], { duration: 180, easing: 'cubic-bezier(0,0,.4,1)', fill: 'forwards' });
  prev.animate([{ transform: at === 'none' ? 'none' : at }, { transform: `translateX(${-dir * w}px) scale(.5)` }],
    { duration: 200, easing: 'cubic-bezier(.4,0,1,1)', fill: 'forwards' }).onfinish = () => prev.remove();
  next.animate([{ transform: `translateX(${dir * w}px) scale(.5)`, opacity: 0 }, { transform: 'none', opacity: 1 }],
    { duration: 300, delay: 90, easing: 'cubic-bezier(.2,0,0,1)', fill: 'backwards' });
}

function closeDay(p) {
  p.cell.classList.remove('picked');
  p.cell.setAttribute('aria-expanded', 'false');
  if (!transitionsOn()) { p.box.remove(); return; }
  const h = p.box.offsetHeight;
  // The numbers go first, then the drawer closes.
  p.box.firstChild.animate([{ opacity: 1 }, { opacity: 0 }], { duration: 100, easing: 'ease-in', fill: 'forwards' });
  p.box.animate([{ height: h + 'px' }, { height: '0px' }], { duration: 200, easing: 'cubic-bezier(.4,0,1,1)', fill: 'forwards' }).onfinish = () => p.box.remove();
}

/** How much of each book you've read. The bars fill as the page opens. */
/** Fills a bar to its share, growing it in as the page opens. */
function growBar(fill, share, delay) {
  share = shown(share);
  fill.style.transform = `scaleX(${share})`;
  if (transitionsOn() && share > 0) animate(fill, (t) => ({ transform: `scaleX(${share * t})` }), 520, decel(1.6), delay);
}

/** A stat in a tile: the number, and what it counts under it. Long values get a smaller size. */
function statTile(value, label) {
  return el('stat tall dtile', [text(value, value.length > 9 ? 14 : value.length > 7 ? 16 : 20, { color: C.text, bold: true, center: true, cls: 'one' }),
    text(label, 12, { color: C.sub, bold: true, center: true, mt: 2 })]);
}

const plural = (n, one, many) => (n === 1 ? '1 ' + one : n.toLocaleString() + ' ' + many);

// ---------------------------------------------------------------- statistics

const RECAP_DAYS = [7, 30, 182, 365, 0], RECAP_NAMES = ['Week', 'Month', '6 months', 'Year', 'All time']; // 0: all time
let testament = 0; // the testament whose books are open

/** What you did in the last n days, today included (n = 0: since you started). */
function recapOf(n) {
  dayLog.flush(); // today's time so far
  const today = dayNumber(new Date()), start = new Date();
  const all = !n;
  if (all) n = today - Math.min(streak.first(), dayLog.first()) + 1;
  start.setHours(0, 0, 0, 0);
  start.setDate(start.getDate() - n + 1);
  const from = all ? 0 : start.getTime();
  let opened = 0, read = 0, secs = 0, run = 0, best = 0;
  const first = today - n + 1;
  for (let d = first; d <= today; d++) {
    const o = dayLog.get(d);
    read += o[0];
    secs += o[1];
    if (streak.has(d)) { opened++; run++; best = Math.max(best, run); } else run = 0;
  }
  const saved = likes.newestFirst().filter((k) => likes.time(k) >= from).length;
  const notes = myNotes.all().filter(([, at]) => at >= from).length;
  return { opened, read, secs, best, saved, notes, topics: topicViews.since(all ? 0 : first).slice(0, 3) };
}

/** Your recap (a week up to a year), your favorite topics, and how much of the Bible you've read. */
function showStats() {
  finishSwipe();
  screen = STATS;
  const T = bible.tags, total = reading.total(bible), per = reading.books(bible);
  const col = browseScaffold('Statistics', 'What you’ve read, saved and written');
  let k = 0;
  const next = () => 70 + Math.min(k++, 14) * 30;

  // The recap, for the time picked above it.
  sectionLabel(col, 'Recap');
  const body = el('');
  const seg = segmented(RECAP_NAMES, RECAP_DAYS, 'recap_days', 7, (n) => fillRecap(n, true), 13);
  const recap = el('month frost', [seg, body], { padding: '12px' });
  col.appendChild(recap);
  popIn(recap, next());
  requestAnimationFrame(() => seg.place());
  function fillRecap(n, anim) {
    const r = recapOf(n);
    const rows = [
      el('row', [statTile(r.opened.toLocaleString(), r.opened === 1 ? 'day opened' : 'days opened'),
        statTile(r.read.toLocaleString(), r.read === 1 ? 'verse read' : 'verses read'), statTile(duration(r.secs), 'in the app')],
      { gap: '8px', marginTop: '12px' }),
      el('row', [statTile(r.saved.toLocaleString(), r.saved === 1 ? 'verse saved' : 'verses saved'),
        statTile(r.notes.toLocaleString(), r.notes === 1 ? 'note written' : 'notes written'), statTile(plural(r.best, 'day', 'days'), 'best streak')],
      { gap: '8px', marginTop: '8px' }),
      text('MOST VIEWED TOPICS', 12, { color: C.sub, bold: true, ls: .1, pad: '0 4px', mt: 14, mb: 8 }),
      r.topics.length ? el('chips', r.topics.map(([t]) => tap(el('pill frost', [text(T.names[t], 14, { bold: true, color: C.text })]),
        T.names[t], () => openTopic(t))))
        : text('Read a few verses, and the topics you see most show here.', 13, { color: C.sub, pad: '0 4px' }),
    ];
    body.replaceChildren(...rows);
    body.setAttribute('aria-label', RECAP_NAMES[RECAP_DAYS.indexOf(n)] + ': ' + plural(r.opened, 'day', 'days') + ' opened, '
      + plural(r.read, 'verse', 'verses') + ' read, ' + duration(r.secs) + ' in the app, ' + plural(r.saved, 'verse', 'verses') + ' saved, '
      + plural(r.notes, 'note', 'notes') + ' written, best streak ' + plural(r.best, 'day', 'days'));
    if (anim && transitionsOn()) {
      body.animate([{ opacity: 0, transform: 'translateY(-4px)' }, { opacity: 1, transform: 'none' }], { duration: 220, easing: 'ease-out' });
    }
  }
  fillRecap(RECAP_DAYS.includes(prefs.get('recap_days', 7)) ? prefs.get('recap_days', 7) : 7, false);

  // The topics you come back to most, over everything you've saved and written.
  sectionLabel(col, 'Favorite topics');
  const fav = topicCounts().slice(0, 5);
  if (!fav.length) {
    const none = text('Save verses or write notes, and the topics you come back to most show here.', 14, { color: C.sub, pad: '0 4px' });
    col.appendChild(none);
    popIn(none, next());
  }
  for (const [t, c] of fav) {
    const fill = el('meter-fill');
    const row = tap(el('book frost', [el('row', [text(T.names[t], 15, { color: C.text, bold: true, cls: 'grow' }),
      text(c.toLocaleString(), 14, { color: C.text, bold: true })]), el('meter', [fill])]), T.names[t] + ': ' + plural(c, 'verse', 'verses'),
    () => openTopic(t));
    col.appendChild(row);
    const delay = next();
    popIn(row, delay);
    growBar(fill, c / fav[0][1], delay + 80);
  }

  // How much of the Bible you've read; each testament's books are a page of their own.
  sectionLabel(col, 'Bible progress');
  const big = el('meter big', [el('meter-fill')]);
  const head = el('month frost', [
    el('row', [text(percent(total, bible.count), 34, { color: C.text, bold: true }), text('of the Bible', 14, { color: C.sub, bold: true, pad: '0 0 0 8px' })],
      { alignItems: 'baseline' }),
    big,
    text(total.toLocaleString() + ' of ' + bible.count.toLocaleString() + ' verses read', 13, { color: C.sub, bold: true, mt: 10 }),
  ]);
  col.appendChild(head);
  let d = next();
  popIn(head, d);
  growBar(big.firstChild, total / bible.count, d + 80);
  for (const [label, a, b, which] of [['Old Testament', 0, OT, 0], ['New Testament', OT, NAMES.length, 1]]) {
    const s = per.slice(a, b).reduce((x, o) => [x[0] + o[0], x[1] + o[1]], [0, 0]), fill = el('meter-fill');
    const row = tap(el('book frost', [el('row', [text(label, 15, { color: C.text, bold: true, cls: 'grow' }),
      text(percent(s[0], s[1]), 14, { color: s[0] ? C.text : C.sub, bold: !!s[0] }), text('›', 20, { color: C.sub, pad: '0 0 0 10px' })]),
    el('meter', [fill])]), label + ': ' + percent(s[0], s[1]) + ' read', () => { navDir = 1; showTestament(which); });
    col.appendChild(row);
    d = next();
    popIn(row, d);
    growBar(fill, s[1] ? s[0] / s[1] : 0, d + 80);
  }
}

/** A testament's books, each with how much of it you've read. */
function showTestament(which) {
  finishSwipe();
  screen = TESTAMENT;
  testament = which;
  const [a, b] = which ? [OT, NAMES.length] : [0, OT], per = reading.books(bible);
  const s = per.slice(a, b).reduce((x, o) => [x[0] + o[0], x[1] + o[1]], [0, 0]);
  const col = browseScaffold(which ? 'New Testament' : 'Old Testament',
    percent(s[0], s[1]) + ' read · ' + s[0].toLocaleString() + ' of ' + s[1].toLocaleString() + ' verses');
  for (let i = a, k = 0; i < b; i++, k++) {
    const [r, all] = per[i], fill = el('meter-fill');
    const row = el('book frost', [el('row', [text(NAMES[i], 15, { color: C.text, bold: true, cls: 'grow' }), text(percent(r, all), 14, { color: r ? C.text : C.sub, bold: !!r })]),
      el('meter', [fill])]);
    row.setAttribute('aria-label', NAMES[i] + ': ' + percent(r, all) + ' read');
    col.appendChild(row);
    const delay = 70 + Math.min(k, 14) * 22;
    if (k < 15) popIn(row, delay);
    growBar(fill, all ? r / all : 0, k < 15 ? delay + 80 : 0);
  }
}

// ---------------------------------------------------------------- topics

let topicTag = prefs.get('topic_tag', -1), topicOrder = null;

/**
 * How often each topic (the tags that are messages, not speakers) comes up in the verses you've saved
 * and written notes on, the most first: [[tag, count]]. Only what you did from `from` (ms), if given.
 */
function topicCounts(from = 0) {
  const T = bible.tags, c = new Map();
  const add = (k) => {
    const i = likes.indexIn(bible, k);
    if (i < 0) return;
    for (let j = 0; j < PER_VERSE; j++) {
      const t = T.get(i, j);
      if (t < 0) break;
      if (t < T.messages) c.set(t, (c.get(t) || 0) + 1);
    }
  };
  for (const k of likes.newestFirst()) if (likes.time(k) >= from) add(k);
  for (const [k, at] of myNotes.all()) if (at >= from) add(k);
  return [...c].sort((a, b) => b[1] - a[1] || a[0] - b[0]);
}

/** The ten topics on the Topics page: yours first, then the Bible's most common ones. [[tag, your count]]. */
function topTopics() {
  const T = bible.tags, top = topicCounts().slice(0, 10);
  if (top.length < 10) {
    const have = new Set(top.map((x) => x[0]));
    const common = [...Array(T.messages).keys()].filter((t) => !have.has(t)).sort((a, b) => T.lists[b].length - T.lists[a].length || a - b);
    for (const t of common) { if (top.length >= 10) break; top.push([t, 0]); }
  }
  return top;
}

const topicsSubtitle = () => topTopics().slice(0, 3).map(([t]) => bible.tags.names[t]).join(', ') + ' and more';

function showTopics() {
  finishSwipe();
  screen = TOPICS;
  const T = bible.tags, top = topTopics(), yours = top.some((x) => x[1] > 0);
  const col = browseScaffold('Topics', yours ? 'Your top 10, from the verses you save and write about' : 'Save verses or write notes to make these yours');
  const most = Math.max(1, ...top.map((x) => x[1]));
  top.forEach(([t, n], k) => {
    const sub = plural(T.lists[t].length, 'verse', 'verses') + (n ? ' · ' + n.toLocaleString() + ' of yours' : '');
    const fill = el('meter-fill');
    const row = tap(el('book frost', [
      el('row', [text(T.names[t], 16, { color: C.text, bold: true, cls: 'grow' }), text('›', 20, { color: C.sub, pad: '0 0 0 10px' })]),
      text(sub, 13, { color: C.sub, mt: 2 }),
      n ? el('meter', [fill]) : null,
    ]), T.names[t] + ', ' + sub, () => openTopic(t));
    col.appendChild(row);
    const delay = 70 + k * 30;
    popIn(row, delay);
    if (n) growBar(fill, n / most, delay + 80);
  });
}

/**
 * A topic's verses as a feed, in a random order (like Shuffle, without the learning). The last topic you
 * opened keeps its order and your place; another topic gets an order of its own.
 */
function openTopic(t) {
  const same = t === prefs.get('topic_tag', -1) && prefs.get('topic_seed', 0) !== 0;
  if (!same) prefs.put({ topic_tag: t, topic_pos: 0, topic_part: 0, topic_seed: newSeed() });
  topicTag = t;
  topicOrder = topicVerses(t);
  navDir = 1;
  showFeed(TOPIC, same ? -1 : 0);
}

/** A seed for a topic's order: any 32-bit number but 0 (which means none yet). */
const newSeed = () => (Math.random() * 4294967295 | 0) || 1;

/** Topic t's verses, shuffled by its seed (the same order every time for the same seed, on every platform). */
function topicVerses(t) {
  let seed = prefs.get('topic_seed', 0);
  if (!seed) prefs.put({ topic_seed: seed = newSeed() }); // a topic opened before topics were shuffled
  return seededShuffle(bible.tags.lists[t], seed);
}

/** A copy of list in an order set by seed (Fisher-Yates, with the small generator mulberry32). */
function seededShuffle(list, seed) {
  const out = Array.from(list);
  let a = seed | 0;
  const next = () => {
    a = (a + 0x6D2B79F5) | 0;
    let t = Math.imul(a ^ (a >>> 15), 1 | a);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
  for (let i = out.length - 1; i > 0; i--) {
    const j = Math.floor(next() * (i + 1));
    const x = out[i]; out[i] = out[j]; out[j] = x;
  }
  return out;
}

// ---------------------------------------------------------------- your notes

let notedOrder = null, notesQuery = '', notesTop = -1;
const noteCount = (n) => plural(n, 'note', 'notes');

/** Your notes that match the search (in the note or its reference), the newest first. */
function matchingNotes() {
  const q = normalizeText(notesQuery.trim());
  return myNotes.all().filter(([k, , t]) => !q || normalizeText(t).includes(q) || normalizeText(likes.ref(k)).includes(q));
}

/** The verses of a feed over a list, and the page it's opened from. */
const listOf = (m) => {
  // A topic feed put back after a reload: its verses again, in the same order.
  if (m === TOPIC && !topicOrder && topicTag >= 0 && bible) topicOrder = topicVerses(topicTag);
  return (m === MY_SAVED ? savedOrder : m === TOPIC ? topicOrder : notedOrder) || [];
};
function showListPage(m) {
  if (m === MY_SAVED) showSaved(); else if (m === TOPIC) showTopics(); else showNotes();
}

function showNotes() {
  finishSwipe();
  screen = NOTES;
  clearScreen();
  const all = myNotes.count();
  const scroll = el('scroll'), col = el('browse');
  scroll.appendChild(col);
  addHeader(col, 'Your notes', all ? noteCount(all) : 'What you write about verses is kept here');
  const tools = el('tools', [all ? glassPill('Export', exportNotes) : null, glassPill('Import', importNotes)]);
  col.appendChild(tools);
  popIn(tools, 70);
  const list = el('stack');
  let rows = [], shown = 0, needle = '';
  const more = (to, pop) => {
    const f = document.createDocumentFragment();
    for (; shown < Math.min(rows.length, to); shown++) {
      const row = noteRow(rows[shown], needle, scroll);
      f.appendChild(row);
      if (pop && shown < 12) popIn(row, 110 + shown * 24);
    }
    list.appendChild(f);
  };
  const fill = (fresh, pop) => {
    if (fresh) {
      rows = matchingNotes();
      needle = normalizeText(notesQuery.trim());
      notedOrder = rows.map(([k]) => likes.indexIn(bible, k)).filter((i) => i >= 0);
      shown = 0;
      list.replaceChildren();
      if (all && !rows.length) list.appendChild(text('No notes match', 13, { color: C.sub, pad: '0 4px', mt: 12 }));
      more(16, pop);
    }
    while (shown < rows.length && scroll.scrollTop + 2.5 * scroll.clientHeight > scroll.scrollHeight) more(shown + 30);
  };
  if (all) {
    const input = document.createElement('input');
    input.className = 'search';
    input.type = 'search';
    input.placeholder = 'Search your notes';
    input.setAttribute('aria-label', 'Search your notes');
    input.enterKeyHint = 'search';
    input.autocomplete = 'off';
    input.value = notesQuery;
    input.addEventListener('input', () => { notesQuery = input.value; fill(true, false); });
    input.addEventListener('keydown', (e) => { if (e.key === 'Enter') { e.preventDefault(); input.blur(); } });
    col.appendChild(input);
    popIn(input, 90);
  } else {
    const icon = el('', null, { width: '56px', height: '56px', margin: '0 auto', color: C.sub });
    icon.innerHTML = svg('note');
    const empty = el('', [icon, text('No notes yet', 17, { color: C.text, bold: true, center: true, mt: 16 }),
      text('Tap the pencil beside a verse while you read, and what you write is kept here.', 14, { color: C.sub, center: true, mt: 4 })],
    { padding: '72px 24px 0' });
    col.appendChild(empty);
    popIn(empty, 110);
  }
  col.appendChild(list);
  current.view.appendChild(scroll);
  fill(true, notesTop < 0);
  if (notesTop > 0) {
    while (shown < rows.length && scroll.scrollHeight < notesTop + 2 * scroll.clientHeight) more(shown + 60);
    scroll.scrollTop = notesTop;
  }
  notesTop = -1;
  scroll.addEventListener('scroll', () => fill(false), { passive: true });
  requestAnimationFrame(() => fill(false));
  addStatusScrim();
  runTransition();
}

/** A note in the list: its verse, when you wrote it, and the note (the search's matches marked). */
function noteRow([k, at, t], needle, scroll) {
  const idx = likes.indexIn(bible, k), flat = t.replace(/\s+/g, ' ').trim();
  const d = new Date(at), when = d.toLocaleDateString(undefined, d.getFullYear() === new Date().getFullYear()
    ? { month: 'short', day: 'numeric' } : { month: 'short', day: 'numeric', year: 'numeric' });
  const marks = [];
  if (needle) {
    const norm = normalizeText(flat);
    if (norm.length === flat.length) {
      for (let a = norm.indexOf(needle); a >= 0; a = norm.indexOf(needle, a + needle.length)) marks.push([a, a + needle.length]);
    }
  }
  const body = clippedText(flat, 14, root.getBoundingClientRect().width - 2 * 16 - 2 * 16, 3, marks);
  body.style.color = C.text;
  const row = el('frost', [el('row', [text(likes.ref(k), 16, { color: C.text, bold: true, cls: 'grow' }), text(when, 12, { color: C.sub })]), body],
    { borderRadius: '16px', padding: '12.28px 16px', margin: '4.19px 0' });
  if (idx >= 0) {
    tap(row, likes.ref(k) + ': ' + flat, () => {
      const i = notedOrder.indexOf(idx);
      if (i < 0) return;
      notesTop = scroll.scrollTop;
      navDir = 1;
      showFeed(NOTED, i);
    });
  } else row.style.opacity = .6; // a verse this translation doesn't have
  return row;
}

function glassPill(label, fn) {
  const p = tap(el('pill frost', [text(label, 14, { bold: true, color: C.text })]), null, () => { bump(p); fn(); });
  return p;
}

/** Saves a JSON file named "verse-feed-<what>-<date>.json". */
function downloadJson(json, what) {
  const d = new Date(), two = (v) => String(v).padStart(2, '0');
  const a = document.createElement('a');
  a.href = URL.createObjectURL(new Blob([json], { type: 'application/json' }));
  a.download = 'verse-feed-' + what + '-' + d.getFullYear() + '-' + two(d.getMonth() + 1) + '-' + two(d.getDate()) + '.json';
  document.body.appendChild(a);
  a.click();
  a.remove();
  setTimeout(() => URL.revokeObjectURL(a.href), 60000);
}

/** Lets you pick a file and hands over its text (null if it can't be read). */
function pickJson(done) {
  const input = document.createElement('input');
  input.type = 'file';
  input.accept = '.json,application/json,text/plain';
  input.style.display = 'none';
  input.onchange = async () => {
    const f = input.files[0];
    input.remove();
    if (!f) return;
    let json = null;
    if (f.size <= 8 << 20) { try { json = await f.text(); } catch (e) { /* unreadable */ } }
    done(json);
  };
  document.body.appendChild(input); // some browsers drop a picker whose input isn't in the page
  input.click();
}

function exportLikes() {
  downloadJson(likes.export(), 'saved');
  toast('Exported ' + verses(likes.count()));
}

function importLikes() { pickJson(finishImport); }

function exportNotes() {
  downloadJson(myNotes.export(), 'notes');
  toast('Exported ' + noteCount(myNotes.count()));
}

function importNotes() { pickJson(finishNotesImport); }

function finishNotesImport(json) {
  const r = json === null ? null : myNotes.import(json.replace(/^﻿/, ''), bible, Date.now());
  if (!r) { toast('That isn’t a Verse Feed notes file'); return; }
  toast(!r[0] ? (r[1] ? 'You already have notes on ' + verses(r[1]) : 'No notes in that file')
    : 'Added ' + noteCount(r[0]) + (r[1] ? ', ' + r[1] + ' kept as they were' : ''));
  finishSwipe();
  if (r[0] && screen === NOTES) {
    navDir = 0; // crossfade to the longer list
    notesTop = -1;
    showNotes();
  }
}

function finishImport(json) {
  const r = json === null ? null : likes.import(json.replace(/^\uFEFF/, ''), bible, Date.now());
  if (!r) { toast('That isn\u2019t a Verse Feed saved-verses file'); return; }
  toast(!r[0] ? (r[1] ? 'Already saved: ' + verses(r[1]) : 'No verses in that file')
    : 'Added ' + verses(r[0]) + (r[1] ? ', ' + r[1] + ' already saved' : ''));
  finishSwipe();
  if (r[0] && screen === SAVED) {
    navDir = 0; // crossfade to the longer list
    savedTop = -1;
    showSaved();
  }
}

// ---------------------------------------------------------------- shared pieces

function pill(label, fill, color, fn) {
  return tap(el('pill', [text(label, 14, { bold: true, color })], { background: fill }), null, fn);
}

function action(title, sub, fn) {
  return tap(el('frost', [text(title, 17, { color: C.text, bold: true }), text(sub, 14, { color: C.sub, mt: 2 })],
    { borderRadius: '18px', padding: '16px 18px', marginBottom: '10px', flex: 'none' }), null, fn);
}

// ---------------------------------------------------------------- settings

/** Settings opens as its own screen: a list of what can be changed, each with a page of its own. */
function openSettings() {
  if (!bible) return;
  navDir = 1;
  showSettings('');
}
let settingsPage = '';

const PAGES = {
  translation: 'Translation', look: 'Theme', text: 'Text', shuffle: 'Shuffle', progress: 'Reading progress',
};

function showSettings(page) {
  finishSwipe();
  screen = SETTINGS;
  settingsPage = page;
  translationStatus = algorithmStatus = progressStatus = null;
  const col = browseScaffold(page ? PAGES[page] : 'Settings', null);
  const parts = [];
  const add = (e) => { col.appendChild(e); parts.push(e); };
  const go = (p) => () => { navDir = 1; showSettings(p); };
  if (!page) {
    const themes = ['Colorful', 'Light', 'Dark', 'Custom'];
    const font = chosenFont();
    add(action('Translation', bible.title, go('translation')));
    add(action('Theme', themes[bgStyle()] || 'Colorful', go('look')));
    add(action('Text', prefs.get('text_scale', 100) + '% · ' + (font ? font.name : 'Default font') + ' · ' + verseLines() + ' lines a verse', go('text')));
    add(action('Shuffle', algorithmOn() ? 'Learns from the verses you save' : 'Random verses', go('shuffle')));
    add(action('Reading progress', progressState(), go('progress')));
    add(action('Replay the tour', 'A quick look at how to get around', () => {
      navDir = -1;
      showHome();
      setTimeout(() => showTutorial(true), transitionsOn() ? 260 : 0);
    }));
  } else if (page === 'translation') {
    const s1 = section('Translation', ABBR, [0, 1], 'translation', 0, switchTranslation);
    translationStatus = text(bible.title, 13, { color: C.sub, pad: '0 4px', mt: 8 });
    s1.appendChild(translationStatus);
    add(s1);
  } else if (page === 'look') {
    const s2 = section('Theme', ['Colorful', 'Light', 'Dark', 'Custom'], [COLORFUL, BLUR_LIGHT, BLUR_DARK, CUSTOM], 'bg_style', COLORFUL, switchTheme);
    s2.appendChild(bubbleControls());
    add(s2);
  } else if (page === 'text') {
    add(textControls());
  } else if (page === 'shuffle') {
    const s3 = section('Shuffle algorithm', ['On', 'Off'], [1, 0], 'algorithm', 1, algorithmChanged);
    algorithmStatus = text(algorithmState(), 13, { color: C.sub, pad: '0 4px', mt: 8 });
    s3.append(algorithmStatus, clearButton('Clear algorithm', () => prefs.put({ algorithm_cleared: Date.now() })));
    add(s3);
  } else if (page === 'progress') {
    const s4 = el('', [text('READING PROGRESS', 12, { color: C.sub, bold: true, ls: .1, pad: '0 4px', mb: 8 })], { paddingTop: '18px' });
    progressStatus = text(progressState(), 13, { color: C.sub, pad: '0 4px' });
    s4.append(progressStatus, clearButton('Clear progress', () => {
      reading.clear();
      progressStatus.set(progressState());
      refreshStats();
    }));
    add(s4);
  }
  requestAnimationFrame(() => { for (const e of parts) if (e.seg) e.seg.place(); });
  parts.forEach((e, i) => popIn(e, 70 + i * 40));
}

// ---------------------------------------------------------------- tutorial

/**
 * A guided tour of Home: everything around it dims, a spotlight moves to each thing in turn (the tabs,
 * Topics, your saved verses and notes, Statistics, Settings) and a card beside it says how to use it.
 * Swipes are shown by a finger that slides across the screen. It opens the first time the app is
 * opened, and Settings can play it again.
 */
const TOUR = [
  [null, 'Welcome to Verse Feed', 'Here’s a quick look at how to get around.', null],
  ['tab1', 'Read', 'Tap Read to read the Bible from Genesis on. Swipe up for the next verse, and down to go back.', 'up'],
  [null, 'Hold a verse', 'Hold any verse to open its footnotes and study notes, and hold again to close them. The compare button shows it in both translations.', 'hold'],
  ['tab2', 'Shuffle', 'An endless feed of verses that learns from the ones you save.', null],
  ['tab3', 'Search', 'Search everything: verses, your notes and saved verses, topics and who’s speaking. The button beside the bar filters it.', null],
  [null, 'Swipe down to search', 'On Home, pull down from the top and the search drops in, wherever you are on the page.', 'down'],
  [null, 'Swipe between tabs', 'Swipe left or right anywhere to move from one tab to the next.', 'side'],
  ['topics', 'Topics', 'Verses gathered by topic, starting with the ones you come back to most.', null],
  ['pair', 'Saved verses and notes', 'Double-tap a verse to save it, or tap its pencil to write a note. Both have their own search.', null],
  ['stats', 'Statistics', 'Tap here for your recap, favorite topics and how much of the Bible you’ve read. The flame is your streak.', null],
  ['gear', 'Settings', 'Your translation, a theme of your own colors, the text size and font, and this tour again.', null],
];
let tutorial = null, homeTour = null; // homeTour: Home's Topics row and the Saved/Notes pair

/** The first time the app opens (not after an update): the tour. Settings can play it again. */
function maybeTutorial() {
  if (prefs.get('tutorial_seen', 0)) return;
  // Someone already using the app (from before there was a tutorial) doesn't need it.
  const today = dayNumber(new Date());
  const before = prefs.getStr('days_opened').split(',').some((d) => /^\d+$/.test(d) && +d < today);
  if (before || likes.count() || myNotes.count() || prefs.get('read_pos', -1) >= 0) { prefs.put({ tutorial_seen: 1 }); return; }
  showTutorial(true);
}

/** What a step points at, on screen. */
function tourTarget(key) {
  if (!key) return null;
  if (key.startsWith('tab')) return nav.cells[+key.slice(3)];
  if (key === 'gear') return gear;
  if (key === 'stats') return homeStats && homeStats.pr;
  return homeTour && homeTour[key];
}

function showTutorial(anim) {
  if (tutorial || !bible) return;
  if (spot) closeSpot(false);
  if (screen !== HOME) { navDir = 0; showHome(); setTimeout(() => showTutorial(anim), transitionsOn() ? 380 : 0); return; }
  anim = anim && transitionsOn();
  if (homeScroll) homeScroll.scrollTop = 0;
  const panel = el('fill tour'), hole = el('thole'), finger = el('tfinger'), card = el('tutorial sheet notecard');
  card.setAttribute('role', 'dialog');
  const body = el('tbody'), dots = el('tdots');
  const dotEls = TOUR.map(() => { const d = el('tdot'); dots.appendChild(d); return d; });
  const skip = tap(el('pill', [text('Skip', 14, { bold: true, color: C.sub })]), 'Skip the tour', () => closeTutorial());
  const nextLabel = text('Next', 14, { bold: true, color: 'var(--bg)' });
  const next = tap(el('pill', [nextLabel], { background: 'var(--text)' }), 'Next', () => {
    if (tutorial.step + 1 < TOUR.length) go(tutorial.step + 1); else closeTutorial();
  });
  card.append(body, dots, el('row', [skip, el('grow'), next], { marginTop: '16px', alignItems: 'center' }));
  panel.append(hole, finger, card);
  panels.appendChild(panel);
  tutorial = { panel, hole, finger, card, step: 0, gesture: null };

  const fill = (i) => {
    const [, title, words] = TOUR[i];
    body.replaceChildren(text(title, 20, { color: C.text, bold: true }), text(words, 15, { color: C.sub, mt: 6, spacing: 1.2 }));
    dotEls.forEach((d, k) => d.classList.toggle('on', k === i));
    const last = i === TOUR.length - 1;
    nextLabel.set(last ? 'Done' : 'Next');
    next.setAttribute('aria-label', last ? 'Done' : 'Next');
    skip.style.visibility = last ? 'hidden' : '';
    card.setAttribute('aria-label', 'Tour, ' + (i + 1) + ' of ' + TOUR.length + ': ' + title + '. ' + words);
  };

  // The spotlight goes to the step's target (scrolled into view first) and the card sits beside it.
  const place = (i, moving) => {
    const t = tourTarget(TOUR[i][0]), box = app.getBoundingClientRect(), pad = 6;
    let r = null;
    if (t && t.isConnected) {
      const b = t.getBoundingClientRect();
      r = { x: b.left - box.left - pad, y: b.top - box.top - pad, w: b.width + 2 * pad, h: b.height + 2 * pad };
    }
    const radius = t && t.closest && t.closest('.nav-row') ? 20 : 22;
    Object.assign(hole.style, r ? { left: r.x + 'px', top: r.y + 'px', width: r.w + 'px', height: r.h + 'px', borderRadius: radius + 'px', opacity: 1 }
      : { left: box.width / 2 + 'px', top: box.height / 2 + 'px', width: '0px', height: '0px', borderRadius: '0px', opacity: 1 });
    hole.classList.toggle('moving', !!moving);
    // Below the spotlight if it's in the top half, above it otherwise; in the middle when there's none.
    const ch = card.offsetHeight, gap = 14, top = r ? (r.y + r.h / 2 < box.height / 2 ? r.y + r.h + gap : r.y - gap - ch) : (box.height - ch) / 2;
    card.style.top = Math.max(12, Math.min(box.height - ch - 12, top)) + 'px';
    // A finger shows the swipe.
    if (tutorial.gesture) { tutorial.gesture.cancel(); tutorial.gesture = null; }
    const g = TOUR[i][3];
    finger.style.opacity = g ? 1 : 0;
    if (g && transitionsOn()) {
      const cx = box.width / 2 - 22, cy = (r ? Math.min(r.y, box.height * .62) : box.height * .3) - 70;
      const k = g === 'up'
        ? [{ transform: `translate(${cx}px, ${cy + 60}px)`, opacity: 0 }, { opacity: 1, offset: .2 }, { opacity: 1, offset: .75 }, { transform: `translate(${cx}px, ${cy - 60}px)`, opacity: 0 }]
        : g === 'down'
          ? [{ transform: `translate(${cx}px, ${cy - 60}px)`, opacity: 0 }, { opacity: 1, offset: .2 }, { opacity: 1, offset: .75 }, { transform: `translate(${cx}px, ${cy + 60}px)`, opacity: 0 }]
          : g === 'hold' // a press that stays down: it sinks in, holds, and lets go
            ? [{ transform: `translate(${cx}px, ${cy}px) scale(1.25)`, opacity: 0 }, { transform: `translate(${cx}px, ${cy}px) scale(1)`, opacity: 1, offset: .2 },
              { transform: `translate(${cx}px, ${cy}px) scale(.86)`, opacity: 1, offset: .7 }, { transform: `translate(${cx}px, ${cy}px) scale(1.2)`, opacity: 0 }]
            : [{ transform: `translate(${cx + 90}px, ${cy}px)`, opacity: 0 }, { opacity: 1, offset: .2 }, { opacity: 1, offset: .75 }, { transform: `translate(${cx - 90}px, ${cy}px)`, opacity: 0 }];
      tutorial.gesture = finger.animate(k, { duration: 1300, easing: 'cubic-bezier(.4,0,.2,1)', iterations: Infinity });
    } else if (g) {
      finger.style.transform = `translate(${box.width / 2 - 22}px, ${box.height * .3 - 70}px)`;
    }
  };

  const reveal = (i) => {
    const t = tourTarget(TOUR[i][0]);
    // Home's rows may be below the fold: bring them up first.
    if (t && homeScroll && homeScroll.contains(t)) {
      const b = t.getBoundingClientRect(), view = homeScroll.getBoundingClientRect(), roomBelow = 190;
      const over = b.bottom - (view.bottom - roomBelow), under = view.top + 80 - b.top;
      const dy = over > 0 ? over : under > 0 ? -under : 0;
      if (dy) {
        homeScroll.scrollBy({ top: dy, behavior: transitionsOn() ? 'smooth' : 'auto' });
        return transitionsOn() ? 320 : 0;
      }
    }
    return 0;
  };

  function go(i) {
    tutorial.step = i;
    const wait = reveal(i);
    if (!transitionsOn()) { fill(i); place(i, true); return; }
    const out = body.animate([{ opacity: 1 }, { opacity: 0 }], { duration: 120, easing: 'ease-in', fill: 'forwards' });
    setTimeout(() => {
      if (!tutorial) return;
      fill(i);
      out.cancel();
      place(i, true);
      body.animate([{ opacity: 0, transform: 'translateY(4px)' }, { opacity: 1, transform: 'none' }], { duration: 220, easing: 'ease-out' });
    }, Math.max(120, wait));
  }

  fill(0);
  place(0, false);
  syncHistory();
  if (!anim) return;
  panel.animate([{ opacity: 0 }, { opacity: 1 }], { duration: 260, easing: 'ease-out' });
  animate(card, (t) => ({ opacity: clamp01(t * 1.4), transform: `scale(${.9 + .1 * t})` }), 380, overshoot(1.2));
}

function closeTutorial() {
  const t = tutorial;
  if (!t) return;
  tutorial = null;
  prefs.put({ tutorial_seen: 1 });
  syncHistory();
  if (t.gesture) t.gesture.cancel();
  if (!transitionsOn()) { t.panel.remove(); return; }
  t.panel.style.pointerEvents = 'none';
  t.panel.inert = true;
  t.panel.animate([{ opacity: 1 }, { opacity: 0 }], { duration: 220, easing: 'ease-in', fill: 'forwards' }).onfinish = () => t.panel.remove();
}

const algorithmOn = () => prefs.get('algorithm', 1) !== 0;
const shuffleSubtitle = () => (algorithmOn() ? 'An endless feed that learns what you like' : 'An endless feed of random verses');

/** The likes the algorithm learns from: none while it's off, and only those since it was last cleared. */
function learnedFrom() {
  if (!algorithmOn()) return [];
  const cleared = prefs.get('algorithm_cleared', 0);
  return likes.newestFirst().filter((k) => likes.time(k) > cleared).map((k) => likes.indexIn(bible, k)).filter((i) => i >= 0);
}

/** What Shuffle does, under the algorithm's switch in settings. */
const algorithmState = () => (algorithmOn() ? 'Shuffle follows your likes' : 'Shuffle is completely random');

function algorithmChanged() {
  if (homeShuffle) homeShuffle.set(shuffleSubtitle());
  if (algorithmStatus) algorithmStatus.set(algorithmState());
}

/**
 * "Clear algorithm" and "Clear progress". So nothing is cleared by accident: tap it, slide the knob all
 * the way right, then all the way back. Let go early and the knob goes back to where that slide began;
 * leave it alone for 5 seconds and it's a plain button again. From the keyboard (or a screen reader),
 * a second press clears. The saved verses stay.
 */
function clearButton(label, clear) {
  const IDLE = 0, RIGHT = 1, BACK = 2, DONE = 3, INSET = 4;
  const words = el('cwords'), trail = el('ctrail'), warm = el('cwarm');
  const knob = el('cknob', [warm]);
  knob.insertAdjacentHTML('beforeend', '<svg viewBox="0 0 24 24" fill="none" stroke="#fff" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"><path d="M10 7l5 5-5 5"/></svg>');
  const b = el('clear slide tap', [trail, words, knob]);
  b.setAttribute('role', 'button');
  b.tabIndex = 0;
  let state = IDLE, p = 0, k = 0, flip = 0, timer = 0, after = 0, drag = null, shown = null;
  const runs = {};
  const draw = () => {
    const w = b.clientWidth, s = b.clientHeight - 2 * INSET, travel = w - 2 * INSET - s, x = INSET + p * travel;
    knob.style.transform = `translateX(${x}px) scale(${k})`;
    knob.style.opacity = Math.min(1, k * 2);
    warm.style.opacity = flip * .6;
    knob.lastChild.style.transform = `rotate(${180 * flip}deg)`;
    trail.style.width = Math.max(0, x + s - INSET) + 'px';
    trail.style.opacity = Math.min(1, k);
    // Warmer once the knob is on its way back to clear.
    const mix = (a, c) => Math.round(a + (c - a) * flip);
    trail.style.background = `rgba(${mix(124, 229)}, ${mix(58, 72)}, ${mix(237, 77)}, .25)`;
    const room = (s + INSET) * Math.min(1, k);
    words.style.transform = `translateX(${room / 2 * (1 - 2 * p)}px)`;
    words.style.opacity = k > .001 ? 1 - .55 * (state === BACK ? 1 - p : p) : 1;
  };
  /** Moves one of the knob's values to `to` over ms, redrawing each frame. */
  const tween = (key, to, ms, ease) => {
    if (runs[key]) cancelAnimationFrame(runs[key]);
    runs[key] = 0;
    const get = () => (key === 'p' ? p : key === 'k' ? k : flip);
    const put = (v) => { if (key === 'p') p = v; else if (key === 'k') k = v; else flip = v; };
    const from = get();
    if (!transitionsOn() || from === to) { put(to); draw(); return; }
    const t0 = performance.now();
    const step = (now) => {
      const t = Math.min(1, (now - t0) / ms);
      put(from + (to - from) * ease(t));
      draw();
      runs[key] = t < 1 ? requestAnimationFrame(step) : 0;
    };
    runs[key] = requestAnimationFrame(step);
  };
  /** New words: the old ones fade out as the new ones fade in. */
  const say = (t) => {
    b.setAttribute('aria-label', t);
    if (shown && shown.textContent === t) return;
    const old = shown;
    shown = document.createElement('span');
    shown.textContent = t;
    words.appendChild(shown);
    if (old) {
      if (transitionsOn()) {
        old.animate([{ opacity: 1 }, { opacity: 0 }], { duration: 160, fill: 'forwards' }).onfinish = () => old.remove();
        shown.animate([{ opacity: 0 }, { opacity: 1 }], { duration: 180 });
      } else old.remove();
    }
  };
  const buzz = (ms) => { if (navigator.vibrate) { try { navigator.vibrate(ms); } catch (e) { /* not allowed here */ } } };
  const wait = () => { clearTimeout(timer); timer = setTimeout(() => { if (state === RIGHT || state === BACK) toIdle(); }, 5000); };
  const arm = () => {
    clearTimeout(after);
    state = RIGHT;
    b.classList.add('armed');
    p = 0; flip = 0;
    say('Slide right  →');
    tween('k', 1, 300, overshoot(1.6));
    wait();
  };
  const done = () => {
    clearTimeout(timer);
    state = DONE;
    b.classList.remove('armed');
    clear();
    buzz(15);
    say('Cleared  ✓');
    tween('k', 0, 200, decel(1));
    after = setTimeout(toIdle, 1800);
  };
  const toIdle = () => {
    state = IDLE;
    b.classList.remove('armed');
    say(label);
    tween('k', 0, 200, decel(1));
    tween('p', 0, 240, decel(1));
  };
  /** A tap on the armed slider: the knob hops right a little and back, to show it slides. */
  const nudge = () => {
    if (!transitionsOn()) return;
    if (runs.p) cancelAnimationFrame(runs.p);
    const t0 = performance.now();
    const step = (now) => {
      const t = Math.min(1, (now - t0) / 420);
      p = .14 * Math.sin(Math.PI * t) * (1 - t * .3);
      draw();
      runs.p = t < 1 ? requestAnimationFrame(step) : 0;
    };
    runs.p = requestAnimationFrame(step);
  };
  const press = () => {
    if (state === IDLE || state === DONE) { bump(b); arm(); } else done();
  };
  b.addEventListener('pointerdown', (ev) => {
    if (ev.button > 0) return;
    if (state === RIGHT || state === BACK) {
      if (runs.p) { cancelAnimationFrame(runs.p); runs.p = 0; }
      clearTimeout(timer);
      b.setPointerCapture(ev.pointerId);
      drag = { id: ev.pointerId, x: ev.clientX, p, moving: false, armed: true };
    } else {
      ripple(b, ev);
      drag = { id: ev.pointerId, x: ev.clientX, y: ev.clientY, armed: false };
    }
  });
  b.addEventListener('pointermove', (ev) => {
    const d = drag;
    if (!d || d.id !== ev.pointerId || !d.armed) return;
    const dx = ev.clientX - d.x;
    if (!d.moving) {
      if (Math.abs(dx) < 6) return;
      d.moving = true; // from here the knob follows the finger exactly
    }
    const travel = b.clientWidth - 2 * INSET - (b.clientHeight - 2 * INSET);
    p = Math.max(0, Math.min(1, d.p + dx / Math.max(1, travel)));
    if (state === RIGHT && p >= 1) {
      state = BACK;
      buzz(8);
      say('←  Slide back to clear');
      tween('f', 1, 220, decel(1.5));
    } else if (state === BACK && p <= 0) {
      drag = null;
      done();
      return;
    }
    draw();
  });
  const up = (ev) => {
    const d = drag;
    if (!d || d.id !== ev.pointerId) return;
    drag = null;
    busyUntil = performance.now() + 350; // the click that follows isn't a press
    if (!d.armed) {
      const r = b.getBoundingClientRect();
      if (ev.type === 'pointerup' && Math.hypot(ev.clientX - d.x, ev.clientY - d.y) <= 12
        && ev.clientX >= r.left && ev.clientX <= r.right && ev.clientY >= r.top && ev.clientY <= r.bottom) press();
      return;
    }
    if (state === RIGHT) { if (d.moving) tween('p', 0, 160 + 160 * p, overshoot(.8)); else nudge(); }
    else if (state === BACK) tween('p', 1, 160 + 160 * (1 - p), overshoot(.8));
    if (state === RIGHT || state === BACK) wait();
  };
  b.addEventListener('pointerup', up);
  b.addEventListener('pointercancel', up);
  // Keyboard and screen readers: a press arms it, the next one clears. Clicks from a finger or a mouse
  // are handled above.
  b.addEventListener('click', (ev) => { if (ev.detail === 0 && !busy()) press(); });
  b.addEventListener('keydown', (ev) => {
    if (ev.key === 'Enter' || ev.key === ' ') { ev.preventDefault(); press(); }
  });
  say(label);
  return b;
}

const progressState = () => {
  const n = reading.total(bible);
  return (n === 1 ? '1 verse' : n.toLocaleString() + ' verses') + ' read · ' + percent(n, bible.count) + ' of the Bible';
};

function turnGear(open, anim) {
  if (!gear) return;
  const to = open ? 90 : 0;
  gear.spin.style.transform = `rotate(${to}deg)`;
  if (anim && transitionsOn()) animate(gear.spin, (t) => ({ transform: `rotate(${90 - to + (2 * to - 90) * t}deg)` }), 320, decel(1.8));
}

function section(label, labels, values, prefKey, def, onPick) {
  const seg = segmented(labels, values, prefKey, def, onPick);
  const s = el('', [text(label.toUpperCase(), 12, { color: C.sub, bold: true, ls: .1, pad: '0 4px', mb: 8 }), seg], { paddingTop: '18px' });
  s.seg = seg;
  return s;
}

/** A colour of your own: the swatch opens the phone's colour picker. */
function colorRow(label, prefKey, def, onInput, onCommit) {
  const swatch = el('swatch', null, { background: hexOf(prefs.get(prefKey, def)) });
  const input = document.createElement('input');
  input.type = 'color';
  input.value = hexOf(prefs.get(prefKey, def));
  input.setAttribute('aria-label', label);
  input.addEventListener('input', () => {
    const n = parseInt(input.value.slice(1), 16);
    swatch.style.background = input.value;
    prefs.put({ [prefKey]: n });
    onInput(n);
  });
  input.addEventListener('change', () => onCommit && onCommit());
  swatch.appendChild(input);
  return el('srow', [text(label, 15, { color: C.text, cls: 'grow' }), swatch]);
}

/** A slider, with its value beside its name. */
function sliderRow(label, prefKey, min, max, step, def, fmt, onInput, onCommit) {
  const value = text(fmt(prefs.get(prefKey, def)), 13, { color: C.sub, bold: true });
  const input = document.createElement('input');
  input.type = 'range';
  input.className = 'vslider';
  Object.assign(input, { min, max, step, value: prefs.get(prefKey, def) });
  input.setAttribute('aria-label', label);
  const paint = () => input.style.setProperty('--p', (input.value - min) / (max - min) * 100 + '%');
  paint();
  input.addEventListener('input', () => {
    const v = +input.value;
    paint();
    value.set(fmt(v));
    prefs.put({ [prefKey]: v });
    onInput(v);
  });
  input.addEventListener('change', () => onCommit && onCommit(+input.value));
  input.addEventListener('pointerdown', (e) => e.stopPropagation());
  return el('slrow', [el('row', [text(label, 15, { color: C.text, cls: 'grow' }), value]), input]);
}

/** Text: how big every word is, and the font (yours, once imported). */
function textControls() {
  const box = el('', null, { paddingTop: '8px' });
  box.appendChild(sliderRow('Size', 'text_scale', 80, 150, 5, 100, (v) => v + '%', () => {}, () => switchTheme()));
  box.appendChild(sliderRow('Lines a verse page shows', 'verse_lines', 3, 12, 1, 6, (v) => String(v), () => {}));
  const chips = el('chips fonts');
  const choose = (id) => {
    if (prefs.getStr('font') === id) return;
    prefs.put({ font: id });
    switchTheme();
  };
  const chip = (label, id, family) => {
    const on = (prefs.getStr('font') || '') === id;
    const t = text(label, 14, { bold: true, cls: 'one' });
    if (family) t.style.fontFamily = family;
    const c = tap(el('chip' + (on ? ' on' : ''), [t]), label, () => { bump(c); choose(id); });
    c.setAttribute('aria-pressed', on);
    return c;
  };
  box.appendChild(text('FONT', 12, { color: C.sub, bold: true, ls: .1, pad: '0 4px', mt: 20 }));
  chips.appendChild(chip('Default', '', ''));
  for (const f of userFonts) {
    const c = chip(f.name, f.id, `"${familyOf(f)}"`);
    const x = el('chipx');
    x.innerHTML = '<svg viewBox="0 0 24 24"><path d="M6.4,5L5,6.4 10.6,12 5,17.6 6.4,19 12,13.4 17.6,19 19,17.6 13.4,12 19,6.4 17.6,5 12,10.6z"/></svg>';
    tap(x, 'Remove ' + f.name, async (e) => {
      e.stopPropagation();
      await fontStore.remove(f.id).catch(() => {});
      userFonts = userFonts.filter((g) => g !== f);
      if (prefs.getStr('font') === f.id) prefs.put({ font: '' });
      toast(f.name + ' removed');
      switchTheme();
    });
    c.appendChild(x);
    chips.appendChild(c);
  }
  chips.appendChild(tap(el('chip add', [text('+ Import font', 14, { bold: true })]), 'Import a font', importFont));
  box.appendChild(chips);
  return box;
}

/** A .ttf, .otf or .woff file from the phone becomes a font for the whole app. */
function importFont() {
  const input = document.createElement('input');
  input.type = 'file';
  input.accept = '.ttf,.otf,.woff,.woff2,font/ttf,font/otf,font/woff,font/woff2';
  input.onchange = async () => {
    const file = input.files && input.files[0];
    if (!file) return;
    const f = { id: Date.now().toString(36), name: file.name.replace(/\.[^.]+$/, '').replace(/[-_]+/g, ' ').trim().slice(0, 40) || 'Font', at: Date.now() };
    try {
      f.data = await file.arrayBuffer();
      await registerFont(f);
    } catch (e) { toast('That file isn’t a font this browser can use'); return; }
    try { await fontStore.put(f); } catch (e) { toast('Couldn’t keep that font'); return; }
    userFonts.push(f);
    prefs.put({ font: f.id });
    toast(f.name + ' imported');
    switchTheme();
  };
  input.click();
}

/** The theme's bubbles: their colour, speed and number (and on Custom, the background's colour first). */
function bubbleControls() {
  const night = isNight(), s = bgStyle();
  const restyle = () => background.restyle();
  const rows = [
    colorRow('Bubbles', bubbleKey('bubble_color', s), DEF_BUBBLE, restyle),
    sliderRow('Bubble speed', bubbleKey('bubble_speed', s), 0, 300, 10, 100, (v) => (v ? v / 100 + '×' : 'Still'), restyle),
    sliderRow('Bubble amount', bubbleKey('bubble_amount', s), 0, 40, 1, 14, (v) => (v ? String(v) : 'None'), restyle),
  ];
  if (s === CUSTOM) rows.unshift(colorRow('Background', 'custom_bg', DEF_BG, restyle, () => { if (isNight() !== night) switchTheme(); }));
  return el('custom', rows);
}

function segmented(labels, values, prefKey, def, onPick, size) {
  const hl = diagonal(el('seg-hl')), row = el('seg-row'), seg = el('seg', [hl, row]);
  let sel = Math.max(0, values.indexOf(prefs.get(prefKey, def)));
  const opts = labels.map((l, i) => {
    const t = text(l, size || 14, { bold: true });
    const o = tap(el('opt', [t], size ? { padding: '10px 1px' } : null), l, () => {
      bump(o);
      if (i === sel) return;
      const from = opts[sel];
      sel = i;
      opts.forEach((x, k) => x.setAttribute('aria-pressed', k === sel));
      prefs.put({ [prefKey]: values[i] });
      glide(hl, from, o);
      onPick(values[i]);
    });
    o.setAttribute('aria-pressed', i === sel);
    o.style.color = i === sel ? '#fff' : C.text;
    row.appendChild(o);
    return o;
  });
  seg.place = () => {
    const o = opts[sel];
    Object.assign(hl.style, { width: o.offsetWidth + 'px', height: o.offsetHeight + 'px', transform: `translateX(${o.offsetLeft}px)` });
  };
  return seg;
}

function glide(hl, from, to) {
  const x0 = from.offsetLeft, x1 = to.offsetLeft;
  const end = () => { hl.style.transform = `translateX(${x1}px)`; from.style.color = C.text; to.style.color = '#fff'; };
  if (!transitionsOn()) { end(); return; }
  const off = getComputedStyle(from).getPropertyValue('--text').trim();
  const c = [0, 1, 2].map((i) => parseInt(off.slice(1 + 2 * i, 3 + 2 * i), 16));
  const col = (t) => `rgb(${c.map((v) => Math.round(255 + (v - 255) * t)).join(',')})`;
  tween(260, glideEase, (t) => {
    hl.style.transform = `translateX(${x0 + (x1 - x0) * t}px) scaleX(${1 + .08 * Math.sin(Math.PI * t)})`;
    from.style.color = col(t);
    to.style.color = col(1 - t);
  }, end);
}

/** Loads the translation just picked, keeping settings open, then fades the screen to the new text. */
async function switchTranslation(target) {
  const gen = ++translationGen;
  if (translationStatus) {
    translationStatus.set('Loading ' + TITLES[target] + '…');
    translationStatus.style.opacity = .5;
  }
  let nb;
  try { nb = await loadBible(target); } catch (e) {
    if (gen !== translationGen) return;
    prefs.put({ translation: bible.translation });
    if (screen === SETTINGS) refreshScreen();
    toast('Couldn’t load that translation. Check your connection.');
    return;
  }
  if (gen !== translationGen) return;
  const old = bible, put = { read_part: 0, shuffle_part: 0 };
  const rp = prefs.get('read_pos', -1);
  if (old && rp >= 0 && rp < old.count) put.read_pos = nb.indexAtOrAfter(old.book[rp], old.chapter[rp], old.verse[rp]);
  prefs.put(put);
  bible = nb;
  shuffle = null;
  savedOrder = savedIndexes();
  topicOrder = topicTag >= 0 ? topicVerses(topicTag) : null;
  if (notedOrder) notedOrder = matchingNotes().map(([k]) => likes.indexIn(bible, k)).filter((i) => i >= 0);
  if (translationStatus) {
    const t = translationStatus;
    t.set(nb.title + '  ✓');
    t.style.opacity = 1;
    if (transitionsOn()) t.animate([{ opacity: .5 }, { opacity: 1 }], { duration: 200, easing: 'cubic-bezier(.3642,0,.6358,1)' });
  }
  navDir = 0;
  refreshScreen();
}

function refreshScreen() {
  finishSwipe();
  if (screen === FEED) showFeed(feedMode, -1);
  else if (screen === BOOKS || screen === VERSES) showBooks();
  else if (screen === SAVED) showSaved();
  else if (screen === STREAK) showStreak();
  else if (screen === STATS) showStats();
  else if (screen === TESTAMENT) showTestament(testament);
  else if (screen === NOTES) showNotes();
  else if (screen === TOPICS) showTopics();
  else if (screen === SETTINGS) showSettings(settingsPage);
  else if (screen === CHAPTERS) { if (browseBook >= 0) showChapters(browseBook); else showBooks(); }
  else { pendingHomeScroll = homeScroll ? homeScroll.scrollTop : 0; showHome(); }
}

/** The old look blurs out and fades while the rebuilt screen underneath sharpens into focus. */
function switchTheme() {
  removeCover();
  const c = transitionsOn() ? makeCover() : null;
  if (c) { covers.appendChild(c.el); cover = c; c.after(); }
  applyTheme();
  navDir = NAV_NONE;
  refreshScreen();
  if (!c) return;
  // Run by the compositor, so the blur never waits for the page to repaint.
  const run = (e, frame) => animate(e, frame, 420, decel(1.4));
  c.anims = [
    run(c.el, (t) => ({ opacity: 1 - t })),
    run(c.snap, (t) => ({ filter: `blur(${sigma(.2 + 28 * Math.min(1, t * 1.6))}px)` })),
    run(root, (t) => ({ filter: `blur(${t >= 1 ? 0 : sigma(28 * .6 * (1 - t))}px)` })),
  ];
  c.anims[0].onfinish = () => { if (cover === c) removeCover(); };
}

const sigma = (r) => .57735 * r + .19; // Android blur radius -> Gaussian sigma (dp)

/**
 * A copy of what's on screen. Only the content (snap) gets blurred; behind it sits a sharp copy of the
 * old backdrop, which is soft anyway, so the blur's faded edges never show the new look through.
 */
function makeCover() {
  const snap = el('snap'), pos = [];
  const bg = document.createElement('canvas'), src = $('bg');
  bg.width = src.width; bg.height = src.height;
  bg.getContext('2d').drawImage(src, 0, 0);
  Object.assign(bg.style, { position: 'absolute', inset: '0', width: '100%', height: '100%' });
  for (const part of [root, navEl, panels]) {
    const k = part.cloneNode(true), from = part.querySelectorAll('.scroll'), to = k.querySelectorAll('.scroll');
    from.forEach((s, i) => pos.push([to[i], s.scrollTop]));
    k.removeAttribute('id');
    if (part === navEl) {
      k.className = 'navcopy';
      const ind = k.querySelector('.nav-ind');
      if (ind) ind.style.transform = nav.ind.style.transform;
    } else k.style.cssText += ';position:absolute;inset:0;overflow:hidden';
    k.inert = true;
    snap.appendChild(k);
  }
  // Keep the old theme's colours inside the copy.
  const cs = getComputedStyle(document.documentElement);
  for (const v of ['--bg', '--surface', '--sheet', '--track', '--scrim', '--scrim0', '--stroke', '--text', '--sub', '--navbg', '--navglass', '--navline']) {
    snap.style.setProperty(v, cs.getPropertyValue(v));
  }
  snap.style.color = 'var(--text)';
  const box = el('fill cover', [bg, snap]);
  box.setAttribute('aria-hidden', 'true');
  return { el: box, snap, anims: [], after: () => pos.forEach(([s, y]) => { s.scrollTop = y; }) };
}

function removeCover() {
  if (!cover) return;
  for (const a of cover.anims) { a.onfinish = null; a.cancel(); }
  cover.el.remove();
  cover = null;
}

function applyTheme() {
  applyText();
  document.documentElement.classList.toggle('light', !isNight());
  background.setStyle(bgStyle());
}

// ---------------------------------------------------------------- back button

function handleBack() {
  finishSwipe();
  if (!bible) return;
  if (filterSheet) { closeFilter(); return; }
  if (compare) { closeCompare(); return; }
  if (spot) { closeSpot(true); return; }
  if (noteEditor) { closeNoteEditor(false); return; }
  if (tutorial) { closeTutorial(); return; }
  if (openNotes && feed && feed.current() === openNotes) { closeNotes(openNotes, true); return; }
  navDir = -1;
  stepBack();
}

/** One step back from the screen (its overlays already closed): to the page it came from. */
function stepBack() {
  if (screen === FEED) {
    if (feedMode === LINKED) leaveLinked();
    else if (feedMode === DAILY) leaveDaily(true);
    else if (LIST_FEEDS.includes(feedMode)) showListPage(feedMode);
    else showHome();
  } else if (screen === TESTAMENT) showStats();
  else if (screen === SETTINGS && settingsPage) showSettings('');
  else if (homePage()) showHome();
  else if (screen === BOOKS) { if (browseReturn === FEED) showFeed(feedMode, -1); else showHome(); }
  else if (screen === CHAPTERS) showBooks();
  else if (screen === VERSES) { if (bible.chapterCount(browseBook) === 1) showBooks(); else showChapters(browseBook); }
}

// The phone's back button/gesture: while there is somewhere to go back to inside the app, one spare
// history entry catches it.
let spare = false, popping = false;
const deep = () => bible && (filterSheet || spot || compare || noteEditor || tutorial || screen !== HOME);
function syncHistory() {
  if (popping || spare || !deep()) return;
  try { history.pushState({ vf: 1 }, ''); spare = true; } catch (e) { /* not allowed here */ }
}
addEventListener('popstate', () => {
  if (!spare) return;
  spare = false;
  if (!deep()) { history.back(); return; } // on Home: leave the site, like Back leaves the app
  popping = true;
  handleBack();
  popping = false;
  syncHistory();
});
addEventListener('keydown', (e) => { if (e.key === 'Escape' && deep()) handleBack(); });

// Like onSaveInstanceState: a reload (or a tab the phone dropped) comes back to the same screen.
function saveScreen() {
  if (!bible) return;
  try { sessionStorage.setItem('versefeed', JSON.stringify({ screen, feedMode, linkedFrom, browseBook, browseReturn, testament, notesQuery, settingsPage })); } catch (e) { /* fine */ }
  syncHistory();
}

function restore() {
  let s = null;
  try { s = JSON.parse(sessionStorage.getItem('versefeed')); } catch (e) { /* fine */ }
  if (!s || typeof s.screen !== 'number') { showHome(); return; }
  feedMode = [READ, SHUFFLE, DAILY, LINKED, TOPIC].includes(s.feedMode) ? s.feedMode : READ;
  linkedFrom = [READ, SHUFFLE, DAILY, MY_SAVED, TOPIC, NOTED].includes(s.linkedFrom) ? s.linkedFrom : READ;
  testament = s.testament === 1 ? 1 : 0;
  notesQuery = typeof s.notesQuery === 'string' ? s.notesQuery : '';
  browseBook = NAMES[s.browseBook] ? s.browseBook : -1;
  browseReturn = s.browseReturn === FEED ? FEED : HOME;
  const vb = prefs.get('browse_verses_book', -1), vc = prefs.get('browse_verses_chapter', -1);
  if (s.screen === SAVED || (s.screen === FEED && s.feedMode === MY_SAVED)) showSaved();
  else if (s.screen === NOTES || (s.screen === FEED && s.feedMode === NOTED)) showNotes();
  else if (s.screen === TOPICS) showTopics();
  else if (s.screen === FEED) showFeed(feedMode, -1);
  else if (s.screen === STREAK) showStreak();
  else if (s.screen === STATS) showStats();
  else if (s.screen === TESTAMENT) showTestament(testament);
  else if (s.screen === BOOKS) showBooks();
  else if (s.screen === SETTINGS) showSettings(PAGES[s.settingsPage] ? s.settingsPage : '');
  else if (s.screen === CHAPTERS && browseBook >= 0) showChapters(browseBook);
  else if (s.screen === VERSES && vb >= 0 && vc > 0) showVerses(vb, vc);
  else showHome();
}

// ---------------------------------------------------------------- start

/** Hides the bottom bar while the on-screen keyboard is up. */
function watchKeyboard() {
  const vv = window.visualViewport;
  if (!vv) return;
  const check = () => {
    const kb = Math.round(innerHeight - vv.height - vv.offsetTop), up = kb > 120 && vv.scale < 1.05;
    navEl.hidden = up;
    document.documentElement.style.setProperty('--insb', up ? kb + 'px' : 'calc(var(--navh) + var(--ib))');
  };
  vv.addEventListener('resize', check);
  vv.addEventListener('scroll', check);
}

function watchSize() {
  new ResizeObserver(() => {
    background.resize();
    finishSwipe();
    if (screen === FEED && bible && root.clientWidth > 0 && Math.abs(root.getBoundingClientRect().width - feedWidth) > .01) {
      navDir = NAV_NONE;
      showFeed(feedMode, -1);
    }
  }).observe(app);
}

let userFontsReady = null;
async function load() {
  showLoading();
  const fonts = document.fonts ? Promise.race([
    Promise.all(['24px "VF Serif"', '400 14px Roboto', '700 14px Roboto'].map((f) => document.fonts.load(f, 'Verse 1'))),
    new Promise((r) => setTimeout(r, 4000)),
  ]).catch(() => {}) : null;
  try {
    let t = prefs.get('translation', 0);
    if (t !== 1) t = 0;
    const [b] = await Promise.all([loadBible(t), fonts, userFontsReady]);
    applyText();
    bible = b;
    restore();
    setTimeout(maybeTutorial, transitionsOn() ? 350 : 0); // the first time only
    // Read the verse notes once the app is up, so the first info tap opens them at once.
    setTimeout(() => { notes.of(bible, 0).catch(() => {}); }, 1500);
  } catch (e) {
    const p = el('failed');
    p.textContent = 'Couldn’t load the Bible text. Check your connection.';
    const b = document.createElement('button');
    b.type = 'button';
    b.textContent = 'Try again';
    b.onclick = load;
    p.appendChild(b);
    current.view.replaceChildren(p);
  }
}

/** Counts today for the streak; on Home, the number goes up as you look. */
function markDay() {
  if (!streak.mark()) return;
  refreshStats(true);
}

function boot() {
  markDay();
  if (document.visibilityState === 'visible') dayLog.enter();
  document.addEventListener('visibilitychange', () => {
    if (document.visibilityState === 'visible') { markDay(); dayLog.enter(); } else { dayLog.exit(); topicViews.flush(); }
  });
  addEventListener('pagehide', () => { dayLog.exit(); topicViews.flush(); });
  userFontsReady = loadUserFonts();
  buildNavBar();
  applyTheme();
  watchKeyboard();
  watchSize();
  watchSwipes();
  document.addEventListener('contextmenu', (e) => { if (e.target.tagName !== 'INPUT') e.preventDefault(); });
  document.addEventListener('gesturestart', (e) => e.preventDefault());
  load();
}

if (matchMedia('(hover: hover) and (pointer: fine)').matches && innerWidth > 700) {
  $('gate').hidden = false;
  app.hidden = true;
  $('gate-go').onclick = () => {
    $('gate').hidden = true;
    app.hidden = false;
    document.body.classList.add('framed');
    boot();
  };
} else boot();
})();

/* What Shuffle shows: a port of Tags.java, Algorithm.java and ShuffleFeed.java. */
'use strict';

const PER_VERSE = 9; // room for the most tags a verse can have: messages, speakers, one testament

/**
 * What each verse is about, from tags.txt. `names`: messages, then speakers, then the testaments;
 * `get(verse, k)`: its k-th tag or -1; `lists[tag]`: the verses that have it.
 */
async function Tags(body, B, oldTestamentBooks, breathe) {
  const of = new Int16Array(B.count * PER_VERSE).fill(-1), names = [];
  let messages = 0, book = -1, code = '', seen = 0;
  for (const line of body.split('\n')) {
    if (!line || line[0] === '#') continue;
    if (line.startsWith('M ')) { names.push(...line.slice(2).split('|')); messages = names.length; continue; }
    if (line.startsWith('S ')) { names.push(...line.slice(2).split('|')); continue; }
    if (!(++seen & 7)) await breathe();
    const part = line.split(' ');
    if (part[0] !== code) { code = part[0]; book++; }
    const c = +part[1];
    for (let i = B.chapterStart[book][c - 1], e = B.chapterEnd(book, c); i < e; i++) {
      const p = part[B.verse[i] + 1];
      if (!p || p === '-') continue;
      const [m, s] = p.split('/'); // "3.12/0" = messages 3 and 12, speaker 0
      let at = i * PER_VERSE;
      for (const x of m.split('.')) of[at++] = +x;
      for (const x of s.split('.')) of[at++] = +x + messages;
    }
  }
  const oldTestament = names.length;
  names.push('Old Testament', 'New Testament');
  await breathe();
  const lists = names.map(() => []);
  for (let i = 0; i < B.count; i++) {
    let at = i * PER_VERSE;
    while (of[at] >= 0) at++;
    of[at] = oldTestament + (B.book[i] < oldTestamentBooks ? 0 : 1);
    for (let k = i * PER_VERSE; k <= at; k++) lists[of[k]].push(i);
  }
  return { names, messages, oldTestament, lists, book: (i) => B.book[i], get: (i, k) => of[i * PER_VERSE + k] };
}

const ALGORITHM = {
  MIN_POINTS: 20, // below this many points Shuffle is completely random
  MAX_POINTS: 150,
  SPAN: 20, // a verse isn't shown again within this many verses
  RANDOM_EVERY: 5, // every fifth verse is random
  CLOSENESS: 9, // how strongly close matches are preferred over looser ones
  RARE: 60, // a tag on fewer verses than this leads less often
  RECENT: 100, // how many verses back the balance between tags is kept
  LEAD: 0.2, AIM: 0.3, SLACK: 0.3, // some chance for every tag and like, whatever the balance says
  SHOWN: 0.1, SAVED: 0.1, // how much less likely a verse gets each time it was shown, and when it's saved
  SAME_BOOK: 0.25, LAST_FEW: 4, // the same for verses from a book on screen within the last few verses
};

/**
 * Chooses the verses of Shuffle from what you like. Liking a verse gives one point to each of its
 * tags. With enough points, Shuffle leans towards the tags that have the most; every fifth verse
 * stays random, so a change of interest is noticed. Only the newest likes count, as many as fit in
 * MAX_POINTS: the ones marked longest ago drop out first.
 */
function Algorithm(tags, random) {
  const A = ALGORITHM, n = tags.names.length;
  const points = new Int32Array(n), balance = new Float64Array(n), behind = new Float64Array(n);
  let total = 0, counted = [];
  const size = (v) => { let k = 0; while (k < PER_VERSE && tags.get(v, k) >= 0) k++; return k; };
  /** 1, or less for a tag on only a few verses: those few would keep coming back. */
  const common = (t) => Math.min(1, tags.lists[t].length / A.RARE);
  const lag = (v) => { let s = 0; for (let k = 0, e = size(v) - 1; k < e; k++) s += behind[tags.get(v, k)]; return s; };

  /**
   * Compares how often each tag came up lately with how often its points ask for. Tags that are
   * ahead are held back, and tags that are behind are aimed at more.
   */
  function weigh(h) {
    balance.fill(0);
    let m = 0;
    for (; m < A.RECENT; m++) {
      const v = h.back(m);
      if (v < 0) break;
      for (let k = 0, e = size(v); k < e; k++) balance[tags.get(v, k)]++;
    }
    for (let t = 0; t < n; t++) {
      const due = points[t] * m * (1 - 1 / A.RANDOM_EVERY) / counted.length;
      const late = Math.max(0, due - balance[t]);
      behind[t] = late * late * common(t); // the further behind, the more it matters
      const b = Math.min(3, (due + A.SLACK) / (balance[t] + A.SLACK));
      balance[t] = b * b * b * b;
    }
  }

  /** One of `list`, each as likely as its weight. */
  function draw(list, weight) {
    let sum = 0;
    for (const x of list) sum += weight(x);
    let at = random() * sum;
    for (const x of list) { at -= weight(x); if (at < 0) return x; }
    return list[list.length - 1];
  }

  return {
    /** Recounts the points. likes: verse indices, most recently liked first. */
    setLikes(likes) {
      points.fill(0);
      total = 0;
      counted = [];
      for (const v of likes) {
        const s = size(v);
        if (total + s > A.MAX_POINTS) break; // this one and all older ones have dropped out
        for (let k = 0; k < s; k++) points[tags.get(v, k)]++;
        total += s;
        counted.push(v);
      }
    },
    total: () => total,
    points: (t) => points[t],
    /** True when the verse at this place in Shuffle (counted from 0) is chosen from your likes. */
    chooses: (place) => total >= A.MIN_POINTS && place % A.RANDOM_EVERY !== A.RANDOM_EVERY - 1,
    /**
     * A verse that fits. First one of the likes that still hold points is drawn, so each tag is
     * aimed at as often as it has points; then a verse, the likelier the closer its tags are to
     * that like's. So the tags with the most points show the most, and the closest matches come
     * up most, though not only the perfect ones. -1 if every match was shown just now.
     */
    choose(h) {
      weigh(h);
      const aim = draw(counted, (v) => A.AIM + lag(v)), wanted = [];
      for (let k = 0, e = size(aim); k < e; k++) wanted.push(tags.get(aim, k));
      // The tag it must have: one of the messages or speakers (the last tag is the testament).
      const lead = draw(wanted.slice(0, -1), (t) => A.LEAD * common(t) + behind[t]);
      const books = new Set();
      for (let k = 0; k < A.LAST_FEW && h.back(k) >= 0; k++) books.add(tags.book(h.back(k)));
      const list = tags.lists[lead], chance = new Float64Array(list.length);
      let run = 0;
      for (let x = 0; x < list.length; x++) {
        const i = list[x];
        let same = 0, k = 0, w = 1;
        for (; k < PER_VERSE; k++) {
          const t = tags.get(i, k);
          if (t < 0) break;
          w *= balance[t];
          if (wanted.includes(t)) same++;
        }
        if (!h.justShown(i)) {
          w *= Math.pow(same / (wanted.length + k - same), A.CLOSENESS); // 1 = the same tags
          for (let s = h.timesShown(i); s > 0; s--) w *= A.SHOWN;
          if (h.liked(i)) w *= A.SAVED;
          if (books.has(tags.book(i))) w *= A.SAME_BOOK;
          run += w;
        }
        chance[x] = run;
      }
      if (run <= 0) return -1;
      const pick = random() * run;
      let lo = 0, hi = list.length - 1; // the first verse whose running total passes the pick
      while (lo < hi) {
        const mid = (lo + hi) >>> 1;
        if (chance[mid] > pick) hi = mid; else lo = mid + 1;
      }
      return list[lo];
    },
  };
}

const REMEMBER = 300; // how many of the verses you have seen are remembered

/**
 * The endless list of verses in Shuffle. Verses you have seen keep their places, so swiping back
 * works; the ones ahead are made as you get to them, and made anew when your likes change.
 * order: every verse in a random order, for the random places; next: how much of it is used up;
 * kept: the verses seen so far, the first one at place `first`.
 */
function ShuffleFeed(algorithm, order, first, kept, next) {
  const verses = [], before = [], shown = new Map();
  let liked = new Set(), seen = Math.max(first, first + kept.length - 1);
  const count = (v, d) => { const c = (shown.get(v) || 0) + d; if (c > 0) shown.set(v, c); else shown.delete(v); };
  const h = {
    justShown: (v) => { for (let k = Math.max(0, verses.length - ALGORITHM.SPAN); k < verses.length; k++) if (verses[k] === v) return true; return false; },
    back: (k) => (k < verses.length ? verses[verses.length - 1 - k] : -1),
    timesShown: (v) => shown.get(v) || 0,
    liked: (v) => liked.has(v),
  };
  const add = (v, used) => {
    verses.push(v);
    before.push(used);
    count(v, 1);
    if (verses.length > REMEMBER) count(verses[verses.length - 1 - REMEMBER], -1); // long enough ago
  };
  const make = () => {
    const used = next;
    let v = algorithm.chooses(first + verses.length) ? algorithm.choose(h) : -1;
    while (v < 0) { const r = order[next++ % order.length]; if (!h.justShown(r)) v = r; }
    add(v, used);
  };
  const at = (place) => { while (place >= first + verses.length) make(); return verses[place - first]; };
  for (const v of kept) add(v, next);
  if (!verses.length) make();
  return {
    first, at,
    seen: () => seen,
    next: () => (seen + 1 < first + verses.length ? before[seen + 1 - first] : next),
    /** Call when a place comes on screen: from then on it stays as it is. */
    reached(place) { at(place); seen = Math.max(seen, place); },
    /** New likes (verse indices, newest first): the verses not seen yet are chosen again. */
    setLikes(likes) {
      algorithm.setLikes(likes);
      liked = new Set(likes);
      while (first + verses.length > seen + 1) {
        next = before.pop();
        const v = verses.pop();
        count(v, -1);
        if (verses.length >= REMEMBER) count(verses[verses.length - REMEMBER], 1);
      }
    },
  };
}

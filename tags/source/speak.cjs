// Attribution of each quote to a speaker.
const { V, Q } = require('./parse.cjs');
const VERB = 'said|says|say|replied|answered|asked|called out|called|cried out|cried|declares|declared|saying|told|commanded|shouted|responded|spoke|announced|added|continued|prayed|exclaimed|ordered|instructed|insisted|demanded|reported|thought|swore|vowed|questioned|inquired|proclaimed|warned|pleaded|begged|urged|testified|protested|explained|remarked|objected|wrote|stating|crying out|calling out|shouting|asking|chanting|blessed|sang|summoned|charged|appealed|implored|asserted|demanding|proclaiming|complained|grumbled|repeated|retorted|went on|began|mocked|jeered|taunted|read|promised|reasoned|wondered|concluded|stated|boasted|singing|announcing|crying|adding|thinking|warning|telling|declaring|prophesied|rebuked|persisted|confessed|pronounced|lamented|wept|advised|encouraged|questioning|praying|pleading|begging|muttered|whispered|interrupted|invited|sneered|scoffed|argued|contended|mocking|directed|uttered|wailed|quoted|assured|requested|ask|answer|reply|cry|shout|thanked|praised|praising|glorified|sent word|sent|worshiped|ridiculed|exhorted|challenged';
const ENT = []; // [regex source, canonical]
const add = (re, c) => ENT.push([re, c]);
add("[Tt]he [Aa]ngel of the (?:LORD|Lord)|[Tt]he [Aa]ngel of God|[Aa]n angel of (?:the Lord|the LORD|God)", "Angel of the LORD");
add("(?:another|the|an|a|one of the|the second|the third|the first|the mighty|mighty|the other|this) (?:mighty |holy |strong |seven |second )?angels?|[Tt]he angels?|seraphim|the holy one", "Angels");
add("[Tt]he king of Israel|king of Israel", "King of Israel");
add("[Pp]haraoh’s daughter", "Pharaoh’s Daughter");
add("Pharaoh’s (?:officials|servants)", "Servants and Officials");
add("Pharaoh(?: Neco| king of Egypt)?|[Tt]he king of Egypt", "Pharaoh");
add("[Tt]he king of Sodom", "King of Sodom");
add("[Tt]he kings? of \\w+", "@king");
add("[Tt]he LORD God|[Tt]he LORD of Hosts|[Tt]he Lord GOD|[Tt]he LORD|LORD", "The LORD");
add("[Tt]he Holy Spirit|[Tt]he Spirit of (?:the LORD|God|your Father)|[Tt]he Spirit", "The Holy Spirit");
add("Simon Peter|Simon son of John|Peter|Cephas", "Peter");
add("John the Baptist", "John the Baptist");
add("[Tt]he chief priests?(?: and (?:the )?(?:elders|scribes|Pharisees|officers|teachers of the law))?|[Tt]he Pharisees?|[Tt]he (?:scribes|teachers of the law|experts in the law|Sadducees|Jewish leaders|rulers|council|synagogue leader|elders of the people)|[Aa]n expert in the law|[Oo]ne of the (?:scribes|Pharisees|experts in the law|teachers of the law)|[Ss]ome (?:of the )?(?:Pharisees|scribes)|Caiaphas|(?:[Tt]he|that) high priest|high priest|scribes|Pharisees|Sadducees", "Religious Leaders");
add("[Tt]he Jews|[Ss]ome Jews", "Religious Leaders");
add("(?:[Tt]he|His|his|Jesus’|two of His|[Oo]ne of His|other|eleven|twelve)(?: (?:other|eleven|twelve|two|own))? disciples|[Tt]he (?:apostles|Twelve|Eleven)|[Oo]ne of the disciples|disciples|apostles", "The Disciples");
add("(?:[Tt]he|[Aa]ll the|[Ss]ome of the|[Mm]any of the|[Aa]ll of the|[Tt]he whole|[Tt]he other|[Tt]he entire|[Tt]he great) (?:whole |other )?(?:people of Israel|people|crowds?|congregation|multitude|assembly|community|Israelites|men of Israel|sons of Israel|bystanders|house of Israel|Gileadites|men of Judah|Ephraimites|men of Ephraim|men of \\w+)|[Pp]eople|Israelites|[Tt]he nations|[Aa]ll Israel|[Ss]ome|[Oo]thers|[Ss]ome people|[Mm]any(?: people)?|[Ee]veryone|a man of Israel", "The People");
add("(?:[Tt]he|his|Saul’s|David’s|Abner’s|some of the|all the|some of his|her|the king’s|Naaman’s|a|[Oo]ne of the|[Oo]ne of his|an Egyptian|all his)(?: (?:chief|young|own|king’s|three|household))? (?:servants?|officials?|attendants?|armor-bearer|officers?|cupbearer|steward|commanders?|advisers?|messengers?|young men)|[Mm]essengers?|servants|officials", "Servants and Officials");
add("(?:[Tt]he|a|this|that|some|another|one) (?:demons?|evil spirits?|unclean spirits?|impure spirits?)|[Dd]emons", "Demons");
add("[Ss]atan|[Tt]he devil|[Tt]he tempter|[Tt]he serpent", "Satan");
add("(?:[Tt]he|that|a|this|our) (?:Samaritan |Canaanite |sick )?woman|[Tt]he women|women", "A Woman");
add("(?:[Tt]he|that|a|A) (?:man of God|prophet)", "A Prophet");
add("(?:[Tt]he|his|our|some of the|all the) (?:elders|leaders|spies|men|two men|three men|sailors|captain|guards?|soldiers?|centurion|shepherds|magi|Magi|blind men|lepers|commander|Philistines|Gibeonites|Levites|priests|priest|crew)|(?:a|some|two) (?:soldiers?|shepherds)|[Tt]he (?:men of \\w+)", "@g");
add("(?:[Tt]he|that|[Aa]|this|one|another|[Aa] rich|[Aa]n old|[Tt]he old|[Tt]he young|[Tt]he blind|[Tt]he sick) (?:\\w+ )?man", "@man");
const names = "Adam|Eve|Cain|Abel|Lamech|Noah|Abram|Abraham|Sarai|Sarah|Hagar|Lot|Melchizedek|Abimelech|Eliezer|Laban|Rebekah|Isaac|Esau|Jacob|Rachel|Leah|Shechem|Hamor|Reuben|Simeon|Levi|Judah|Joseph|Benjamin|Tamar|Potiphar|Ephron|Moses|Aaron|Miriam|Jethro|Reuel|Zipporah|Korah|Balaam|Balak|Phinehas|Eleazar|Caleb|Joshua|Rahab|Achan|Othniel|Ehud|Deborah|Barak|Jael|Sisera|Gideon|Jotham|Gaal|Zebul|Jephthah|Manoah|Samson|Delilah|Micah|Naomi|Ruth|Boaz|Orpah|Elkanah|Hannah|Eli|Samuel|Saul|Jonathan|David|Goliath|Michal|Merab|Ahimelech|Doeg|Abigail|Nabal|Abishai|Achish|Abner|Ish-bosheth|Asahel|Joab|Nathan|Uriah|Bathsheba|Amnon|Jonadab|Absalom|Ahithophel|Hushai|Ittai|Zadok|Ziba|Mephibosheth|Shimei|Barzillai|Sheba|Amasa|Ahimaaz|Araunah|Ornan|Adonijah|Benaiah|Solomon|Hiram|Rehoboam|Jeroboam|Ahijah|Shemaiah|Elijah|Elisha|Ahab|Jezebel|Obadiah|Naboth|Ben-hadad|Micaiah|Zedekiah|Jehoshaphat|Ahaziah|Joram|Jehoram|Naaman|Gehazi|Hazael|Jehu|Jehonadab|Athaliah|Jehoiada|Joash|Jehoash|Amaziah|Ahaz|Hezekiah|Isaiah|Rabshakeh|Sennacherib|Manasseh|Josiah|Hilkiah|Shaphan|Huldah|Asa|Azariah|Hanani|Zechariah|Uzziah|Oded|Cyrus|Artaxerxes|Darius|Ezra|Nehemiah|Sanballat|Tobiah|Geshem|Esther|Mordecai|Haman|Zeresh|Memucan|Xerxes|Job|Eliphaz|Bildad|Zophar|Elihu|Jeremiah|Baruch|Hananiah|Pashhur|Jehoiakim|Gedaliah|Johanan|Ishmael|Ebed-melech|Ezekiel|Daniel|Nebuchadnezzar|Belshazzar|Arioch|Shadrach|Hosea|Amos|Jonah|Habakkuk|Haggai|Malachi|Zerubbabel|Gabriel|Michael|Jesus|Mary Magdalene|Mary|Martha|Elizabeth|Anna|Herod|Philip|Andrew|Nathanael|Thomas|Judas Iscariot|Judas|James|John|Matthew|Zacchaeus|Nicodemus|Lazarus|Pilate|Cleopas|Stephen|Ananias|Sapphira|Cornelius|Barnabas|Paul|Silas|Gamaliel|Simon|Agabus|Festus|Felix|Agrippa|Tertullus|Gallio|Demetrius|Lydia|Crispus|Apollos|Abiathar|Uzzah|Zimri|Hadad|Abijah|Eldad|Hobab|Asaph|Hanamel|Zephaniah|Joel|Bartimaeus|Og|Sihon|Ahikam|Pekah|Rezin|Acsah|Dathan|Abiram|Zebah|Nahash|Rizpah";
add("Israel(?= (?:said|told|asked|declared))","Jacob");add("[Tt]he Egyptians|[Tt]he Hittites|his brothers|Joseph’s brothers|the Philistines|the Gibeonites","The People");
for (const n of [...new Set(names.split('|'))].sort((a, b) => b.length - a.length)) add(n, n);
add("God", "God");
add("[Tt]he [Kk]ing|King", "@king");
add("[Tt]he [Qq]ueen", "@queen");
add("[Tt]he Lord", "@lord");
add("[Hh]e|[Ss]he|[Tt]hey|I|[Ww]e|[Yy]ou|it", "@pron");
add("[Aa] (?:\\w+ )?voice(?: from \\w+)?|[Tt]he voice|voices", "@voice");
const RE = new RegExp(ENT.map(([r], i) => `(?<![\\w’-])(?<e${i}>${r})(?![\\w-])`).join('|'), 'g');
function ents(s) {
  const out = []; let m; RE.lastIndex = 0;
  while ((m = RE.exec(s))) { let i = 0; for (const k in m.groups) if (m.groups[k] !== undefined) { i = +k.slice(1); break; } out.push({ c: ENT[i][1], w: m[0], at: m.index, poss: s[m.index + m[0].length] === '’' }); }
  return out;
}
const PREP = /\b(?:to|of|with|from|against|before|for|in|at|upon|on|about|concerning|son|by|after|through|told|asked|answered|commanded|blessed|summoned|called|rebuked|begged|urged|warned|ordered|instructed|saw|met|brought|took|questioned|charged|gave|over|near|daughter|wife|beside|as far as|that|when|When|behind|implored|thanked|praised|worshiped|mocked|sent|challenged|named|king|see|because|as|As|while|After|After the|If|if|until|where|because|whom|which|since)\s+$/;
function subj(frag) { // frag: narration right before a quote
  const vr = new RegExp(`\\b(${VERB})\\b`, 'g'); let last = null, m, allv = []; while ((m = vr.exec(frag))) { last = m; allv.push(m); }
  const e = ents(frag);
  if (!last) return { e: null, verb: null, all: e };
  if (/word of the LORD/i.test(frag) && /(saying|came to|spoke|asking|came through)/.test(frag) || /(?:This|this) is what the (?:LORD|Lord GOD)/.test(frag) || /declares the (?:LORD|Lord)/.test(frag.slice(-40))) return { e: { c: 'The LORD', w: 'word' }, verb: last[0], all: e };
  const COORD = /\b(?:to|told|asked|commanded|summoned|with|called|between|brought|sent|took|answered|instructed|from|of|for|son of)\s+(?:[A-Z][\w-]+,? ?){1,3}(?:and|and to)\s+$/;
  const before = e.filter(x => !x.poss && x.at < last.index && !PREP.test(frag.slice(0, x.at)) && !COORD.test(frag.slice(0, x.at)));
  const cut = Math.max(...['. ', '! ', '? ', '” ', '; '].map(p => frag.lastIndexOf(p, last.index)));
  const inS = before.filter(x => x.at > cut);
  let pick = inS.length ? inS[inS.length - 1] : null;
  return { e: pick, verb: last[0], all: e, first: inS[0], inS };
}
function postSubj(t, k) { // after the closing quote
  if (!/[,?!—]$/.test(t.slice(Math.max(0, k - 1), k))) return null;
  const r = t.slice(k + 1, k + 110);
  if (!/^[\s—]/.test(r)) return null;
  let m = r.match(new RegExp(`^\\s*(?:—\\s*)?(?:${VERB})\\b`));
  if (m) { const rest = r.slice(m[0].length).split(/[“.;]/)[0]; const e = ents(rest); if (e.length && e[0].at < 14) return { e: e[0], verb: m[0].trim() }; }
  const f = r.split(/[“.;]/)[0]; const e = ents(f);
  if (e.length && e[0].at < 8 && !/^\s*(So|Then|And|But|When|Now|After)\b/.test(r)) {
    const after = f.slice(e[0].at + e[0].w.length); const v = after.match(new RegExp(`^(?:,? (?!and\\b|who\\b)[\\w-]+){0,3}? ?\\b(${VERB})\\b`));
    if (v) return { e: e[0], verb: v[1] };
  }
  return null;
}
for (const q of Q) {
  const v = V[q.i]; const s = v.t.slice(0, q.k); const lc = s.lastIndexOf('”'); let frag = lc >= 0 ? s.slice(lc + 1) : s; q.prevInVerse = lc >= 0;
  if (frag.trim().length < 3 && !q.prevInVerse && q.i > 0 && V[q.i - 1].b === v.b) { const p = V[q.i - 1].t; if (/[:,—]$/.test(p) || !/”$/.test(p)) { const lc2 = p.lastIndexOf('”'); frag = (lc2 >= 0 ? p.slice(lc2 + 1) : p); q.fromPrev = true; } }
  if (!q.prevInVerse && !q.fromPrev && /^[a-z]/.test(frag) && q.i > 0 && V[q.i - 1].b === v.b) { const p = V[q.i - 1].t; const tail = p.slice(Math.max(p.lastIndexOf('”') + 1, p.lastIndexOf('. ') + 1, 0)); frag = tail.trim() + ' ' + frag; }
  q.frag = frag;
  q.pre = frag.trim() ? subj(frag) : null;
  const ev = q.end ? V[q.end[0]] : null;
  q.post = ev ? postSubj(ev.t, q.end[1]) : null;
}
module.exports = { V, Q, ents, subj };
if (require.main === module) {
  let st = {}; for (const q of Q) { const e = (q.post && q.post.e) || (q.pre && q.pre.e); const k = e ? (e.c[0] === '@' ? e.c : 'named') : 'none'; st[k] = (st[k] || 0) + 1; } console.log(st);
  for (const q of Q.filter((q, i) => i % 130 === 3)) console.log(q.ref, '| PRE', q.pre && q.pre.e && q.pre.e.c + '(' + q.pre.e.w + ')', '| POST', q.post && q.post.e.c, '|', q.frag.slice(-70), '“', V[q.i].t.slice(q.k + 1, q.k + 30));
}

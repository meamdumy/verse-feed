// Combines the hand-written passage outline with the words of each verse into 1-2 message tags.
const fs = require('fs'); const D = __dirname + '/';
const { V } = require('./speakers.cjs');
const NAMES = { CRE: 'Creation', POW: 'God’s Power', PRE: 'God’s Presence', LOV: 'God’s Love and Mercy', PRM: 'God’s Promises', SAL: 'Salvation and Grace', DEL: 'Protection and Deliverance', PRO: 'God’s Provision', GUI: 'Guidance and Calling', WRD: 'God’s Word', LAW: 'Laws and Commands', OBE: 'Obedience', HOL: 'Holiness and Purity', SAC: 'Sacrifice and Offerings', TEM: 'Temple and Priesthood', PRS: 'Praise and Thanksgiving', WOR: 'Worship and Reverence', PRY: 'Prayer', FAI: 'Faith and Trust', HOP: 'Hope and Comfort', JOY: 'Joy and Celebration', PEA: 'Peace and Rest', LNE: 'Loving Others', KIN: 'Kindness and Generosity', FOR: 'Forgiveness', REP: 'Repentance', SIN: 'Sin and Temptation', IDO: 'Idolatry', REB: 'Rebellion and Unbelief', JDG: 'God’s Judgment', RES: 'Restoration', JUS: 'Justice', RIG: 'The Righteous and the Wicked', WIS: 'Wisdom and Folly', TON: 'Words and the Tongue', MON: 'Money and Possessions', WRK: 'Work and Diligence', HUM: 'Pride and Humility', CON: 'Conflict and Enemies', DEC: 'Lies and Betrayal', VIO: 'Violence and Murder', WAR: 'War and Battle', KNG: 'Kings and Leadership', FAM: 'Family and Children', MAR: 'Marriage and Romance', GEN: 'Names and Genealogies', LAN: 'Land and Inheritance', JOU: 'Journeys', MIR: 'Miracles and Healing', PRP: 'Prophecy and Visions', MES: 'The Messiah', JES: 'Who Jesus Is', CRO: 'The Cross', RSR: 'Resurrection and Eternal Life', SPI: 'The Holy Spirit', CHU: 'Church and Fellowship', DIS: 'Following Jesus', GOS: 'Sharing the Gospel', KGD: 'The Kingdom of God', END: 'The End Times', ANG: 'Angels and Demons', SUF: 'Suffering and Endurance', LAM: 'Grief and Lament', DEA: 'Death and Mortality', COU: 'Courage and Strength', FAL: 'False Teaching', FES: 'Feasts and Sabbath', EXI: 'Exile and Captivity', BLE: 'Blessings and Greetings' };
// ---- outline
const OUT = {}; // book -> [{c,a,b,t}]
for (const f of fs.readdirSync(D).filter(f => /^out\d+\.txt$/.test(f)).sort()) {
  let b = null;
  for (const l of fs.readFileSync(D + f, 'utf8').split(/\r?\n/)) {
    if (!l.trim()) continue;
    if (/^[A-Z0-9]{3}$/.test(l.trim())) { b = l.trim(); OUT[b] = OUT[b] || []; continue; }
    const m = l.match(/^(\d+): (.+)$/); if (!m) throw new Error('bad ' + l);
    for (const p of m[2].split(',')) {
      const x = p.trim().match(/^(\d+)(?:-(\d+))? (.+)$/); if (!x) throw new Error(b + ' ' + l + ' :: ' + p);
      const t = x[3].trim().split(/\s+/).map(s => s === 'ANGR' ? 'CON' : s); for (const c of t) if (!NAMES[c]) throw new Error('code ' + c + ' in ' + b + ' ' + m[1]);
      OUT[b].push({ c: +m[1], a: +x[1], b: +(x[2] || x[1]), t });
    }
  }
}
// ---- words: [topic, weight, regex]
const W = (t, w, r) => LEX.push([t, w, r]); const LEX = [];
W('CRE', 2, /\b(created|Creator|creation|foundations? of the (earth|world)|made the heavens|formed (me|you|man|the)|firmament|heavens and (the )?earth)\b/);
W('POW', 1.6, /\b(Almighty|Most High|majesty|mighty (hand|acts|deeds|works|power)|awesome|thunders?|reigns|LORD of Hosts is His name|nothing is (too difficult|impossible)|exalted|glorious|His power|Your power|great power)\b/);
W('PRE', 2, /\b(I (am|will be) with you|with you always|presence|glory of the LORD|face to face|dwell (among|in their midst|with)|Immanuel|draws? near|is near|My dwelling)\b/);
W('LOV', 2.6, /\b(loving devotion|compassionate?|mercy|mercies|merciful|gracious|steadfast love|everlasting love|God (so )?loved|God’s love|love of (God|Christ|the Father)|loved us|loves you|abounding in)\b/);
W('PRM', 2, /\b(covenant|promised?|promises|swore (to|on oath)|sworn|oath)\b/);
W('SAL', 2.4, /\b(salvation|Savior|saved|redeem(ed|er|s)?|redemption|grace|justified|reconcil\w+|born again|ransom)\b/);
W('DEL', 2, /\b(deliver(ed|s|er|ance)?(?! .{0,40}\binto (the |your |his |my |our |their )?hands?)|rescued?|refuge|fortress|stronghold|shield|protect(s|ed|ion)?|shelter|safety|delivers|brought you out of)\b/);
W('PRO', 1.6, /\b(manna|bread from heaven|provides?|provided|satisf(y|ied|ies)|rain in its season|new wine|abundance|fed|feeds|hungry|thirsty|springs of water)\b/);
W('GUI', 1.6, /\b(guides?|guidance|lead me|leads me|teach me Your|show me Your|path(s)?|called (me|you|him)|sent me|I am sending you|chosen|appointed|way to go|Here I am)\b/);
W('WRD', 2.2, /\b(word of (the LORD|God|the Lord|Christ|truth|life)|Your word|His word|My words?|Your (precepts|statutes|testimonies|commandments|decrees|law|promise|judgments)|Scriptures?|Book of the Law|it is written|testimonies)\b/);
W('LAW', 1.6, /\b(must (not|be put)|shall not|statutes?|ordinances?|commandments?|the law|Law of Moses|regulations?|lawful|unlawful|permanent statute)\b/);
W('OBE', 1.8, /\b(obey(ed|s|ing)?|obedien(ce|t)|keep(s|ing)? (My|His|the|all His|all My) (command\w+|statutes|charge|covenant|word)|do (all )?that the LORD|carefully (follow|observe|obey)|as the LORD (had )?commanded|followed the LORD)\b/);
W('HOL', 1.8, /\b(holy|holiness|consecrate[sd]?|unclean|clean|purif\w+|pure|sanctif\w+|undefiled|defiled?|blameless)\b/);
W('SAC', 2.2, /\b(burnt offerings?|grain offerings?|sin offerings?|guilt offerings?|peace offerings?|drink offerings?|sacrifices?d?|altar|firstfruits|offerings?|unblemished|atonement|tithes?)\b/);
W('TEM', 1.8, /\b(temple|tabernacle|Tent of Meeting|priests?|high priest|Levites|house of (the LORD|God)|ark of the covenant|sanctuary|lampstand|ephod|courtyard|incense|gatekeepers|veil)\b/);
W('PRS', 2.4, /\b(praise[sd]?|Hallelujah|give thanks|thanksgiving|sing to|sing praises?|thanks be|Bless the LORD|Blessed be the LORD|glorif(y|ied)|extol|thank(s|ed)?|make music|hymns?)\b/);
W('WOR', 2, /\b(worship(ed|s|ing)?|bow(ed)? down|fear (of )?(the LORD|God|Him|Me)|feared (the LORD|God)|fears the LORD|reveren(ce|t)|fell facedown)\b/);
W('PRY', 2.4, /\b(pray(ed|s|ing|er|ers)?|hear my|call(ed)? (upon|on) (You|Him|the name|the LORD)|cry out to|cried out to|petitions?|supplication|I cry|answer me|listen to my|incline Your ear|pleads? with (God|the LORD))\b/);
W('FAI', 2.2, /\b(faith|trust(s|ed|ing)?|believ(e|ed|es|ing|er|ers)|confidence|rely|relied)\b/);
W('HOP', 2, /\b(hope[sd]?|hoping|comfort(s|ed|er)?|wait(s|ed)? for the LORD|encourage[sd]?|encouragement|consol\w+|do not be dismayed|downcast)\b/);
W('JOY', 2.2, /\b(joy(ful|fully|ous)?|rejoic\w+|glad(ness)?|shouted? for joy|celebrat\w+|delight(s|ed)?|merry|feast(ed|ing)|laughter)\b/);
W('PEA', 2, /\b(peace(ful)?(?! offering)|rest (from|for|on every)|(find|found|give|gave|given) (you |them |him )?rest|My rest|quiet waters|Sabbath rest|at rest)\b/);
W('LNE', 2.2, /\b(love (one another|your (neighbor|enemies|brother)|each other|his brother|the brothers|them)|brotherly love|neighbor as yourself|loves his (brother|neighbor)|friends?(hip)?|(?<!to |asked )one another)\b/);
W('KIN', 2, /\b(kind(ness|ly)?|generous(ly)?|generosity|gave to the poor|the needy|help(ed|s)? the|serve one another|hospitality|alms|gives? freely|share[sd]?|lend|welcomed?|gifts?|stranger|foreign resident|fatherless|widows?)\b/);
W('FOR', 2.8, /\b(forgiv(e|en|es|eness|ing)|pardon(s|ed)?|blot(ted)? out (your|my|their|our) (sin|transgression|iniquit)\w*|not count|wash(ed)? away (your|my|our|their) \w+|remember(ed)? (no more|their sins no))\b/);
W('REP', 2.6, /\b(repent(ed|ance|s)?|return to (Me|the LORD)|turn (back|from (your|their|his)|away from)|humbled (himself|themselves)|confess(ed|es|ing)?|sackcloth|fasted|fasting|a fast)\b/);
W('SIN', 1.6, /\b(sin(s|ned|ful|ners?|ning)?|iniquit(y|ies)|transgress\w+|adulter\w+|immorality|lust|evil|tempt(ed|ation|s)|wickedness|guilt(y)?|prostitut\w+|promiscu\w+)\b/);
W('IDO', 2.6, /\b(idols?|idolat\w+|other gods|foreign gods|Baals?|Asherah|high places?|carved images?|molten|graven|Ashtoreths?|Molech|Chemosh|Dagon|sorcer\w+|divination|mediums|calf)\b/);
W('REB', 2, /\b(rebel\w*|stiff-necked|refused|grumbl\w+|stubborn\w*|hardened|would not listen|did not listen|unbelie\w+|forsak(e|en)|forsook|abandoned|despised|rejected|disobe\w+|unfaithful)\b/);
W('JDG', 1.8, /\b(judg(e|ed|ment|ments)|wrath|punish(ed|ment)?|vengeance|destroy(ed)?|destruction|fury|anger of the LORD|calamity|plagues?|cut off|Woe|consumed?|desolat\w+|curse[ds]?|perish(ed)?|sword, famine|devastat\w+|disaster)\b/);
W('RES', 2, /\b(restor(e|ed|es|ation)|rebuil[dt]|gather(ed)? (you|them|My people|the)|remnant|bring (you|them) back|captives? (back|from)|revive|renew(ed)?|from captivity)\b/);
W('JUS', 2.2, /\b(justice|oppress(ed|ion|or|ors)?|the poor|orphan|fatherless|widow|bribes?|righteous judgment|fairly|honest scales|partiality|plead the case|the afflicted)\b/);
W('RIG', 1.8, /\b(the righteous|righteous(ness)?|the wicked|upright|evildoers|the ungodly|integrity|the godly|blameless)\b/);
W('WIS', 2.2, /\b(wis(e|dom)|fool(s|ish|ishness|ishly)?|folly|understanding|knowledge|discern\w+|prudent|discretion|insight|instruction|counsel|discipline|scoffers?)\b/);
W('TON', 2.2, /\b(tongues?|slander\w*|gossip\w*|vows?|flatter\w+)\b/); W('TON', 1.2, /\b(lips|mouth|words of|speech|boast of)\b/);
W('MON', 2, /\b(money|rich(es)?|wealth(y)?|treasures?|gold|silver|shekels|possessions|debts?|greed(y)?|denarii|talents|poverty|taxes|plunder|inherit(ed)? great)\b/);
W('WRK', 1.8, /\b(work(s|ed|ers|man|manship)?|labor(s|ed)?|slacker|lazy|diligent|craftsm[ae]n|harvest|sow(s|n)?|reap(s|ed)?|plow\w*|toil|servants? of the|overseers?|building the|built)\b/);
W('HUM', 2.2, /\b(pride|proud(ly)?|arrogan\w+|humbl(e|ed|es|y)|humility|haughty|boast(s|ed|ing|ful)?|lowly|meek|exalts? himself|conceit\w*)\b/);
W('CON', 1.8, /\b(enem(y|ies)|foes?|adversar(y|ies)|hat(e|ed|red|es)|quarrel\w*|strife|anger|angry|contend|disput\w+|jealous\w*|accus\w+|plot(ted)?|persecutors|oppose[ds]?)\b/);
W('DEC', 2.2, /\b(lie[sd]?\b(?! (down|with|in|at|on|there))|lying (tongue|lips|spirit|witness|words|prophets)|liars?|deceiv\w+|deceit(ful)?|deception|betray\w*|false(ly)?|treacher\w+|conspir\w+|schem\w+|disguise\w*)\b/);
W('VIO', 1.8, /\b(murder\w*|bloodshed|violence|violent|kill(ed|ing)?|shed (innocent )?blood|slaughter(ed)?|stabbed|stoned|put to death|slain)\b/);
W('WAR', 2, /\b(battle|war(s|riors?)?|army|armies|chariots?|besieged?|siege|sword(s)?|troops|spears?|fought|fight|attacked?|camped against|struck down|captured|soldiers)\b/);
W('KNG', 1.6, /\b(king(s)?|reigned|throne|kingdom of (Judah|Israel)|ruler(s)?|anointed (him )?king|royal|governor|officials?|reign|princes?|elders)\b/);
W('FAM', 1.6, /\b(sons?|daughters?|children|child|mother|father(s)?|bore|birth|conceived|pregnant|barren|brothers?|sisters?|firstborn|infants?|parents)\b/);
W('MAR', 2.2, /\b(marr(y|ied|iage|ies)|wife|wives|husbands?|bride(groom)?|betrothed|virgin|divorce[ds]?|darling|adulter\w+)\b/);
W('GEN', 2, /\b(genealog\w+|descendants of|became the father of|the sons of|clans?|son of \w+, (the )?son of|numbered|registered|families of)\b/);
W('LAN', 2, /\b(inheritance|boundary|border(s)?|land (of|that|which|I|flowing)|territory|possess(ion)?|allot\w+|pasturelands|lots?\b|inherit|the land)\b/);
W('JOU', 1.8, /\b(set out|journey(ed|s)?|traveled|camped at|sailed|crossed over|departed|went down to|arrived|on the way|went up from|boarded|left (there|that place))\b/);
W('MIR', 2.2, /\b(heal(ed|ing|s)?|miracles?|signs and wonders|cured|leper|leprosy|blind|lame|paralyzed|paralytic|raised (him|her) |made well|signs|wonders)\b/);
W('PRP', 2, /\b(visions?|dream(s|ed)?|prophes\w+|prophets?|oracle|in the last days|Son of man|interpretation|seer|this is what will happen|burden against)\b/);
W('MES', 2.2, /\b(Messiah|Christ, the|Anointed One|Branch|Son of David|root of Jesse|the Christ|Star will come|King of the Jews|My Servant)\b/);
W('JES', 2, /\b(Son of God|I am the (bread|light|gate|good|true|way|resurrection|vine|Alpha)|Jesus Christ|Son of Man|only begotten|beloved Son|I and the Father|Lord of lords|image of the invisible|the Lamb|Lord Jesus)\b/);
W('CRO', 2.6, /\b(cross|crucif\w+|His blood|blood of (Christ|Jesus|the Lamb)|died for|death of (Christ|His Son)|handed Him over|be delivered into|Golgotha|thorns|pierced|laid down His life|body, (which )?is)\b/);
W('RSR', 2.6, /\b(resurrection|raised (Him |Jesus |Christ )?from the dead|eternal life|risen|rise again|raise (him|them) up at|rose again|raised to life|imperishable|live forever|has been raised|is not here)\b/);
W('SPI', 2.8, /\b(Holy Spirit|Spirit of (God|the LORD|truth|Christ|the Lord)|the Spirit|My Spirit|His Spirit|by the Spirit|Advocate|spiritual gifts?)\b/);
W('CHU', 2, /\b(church(es)?|body of Christ|brothers and sisters|fellowship|the saints|one body|members of|believers|apostles|elders of the church|household of)\b/);
W('DIS', 2, /\b(follow(ed|s|ing)? (Me|Him)|disciples?|deny himself|take up his cross|Follow Me)\b/);
W('GOS', 2.4, /\b(gospel|good news|preach(ed|ing|es)?|proclaim(ed|ing|s)?|testif(y|ied)|witness(es)?|make disciples|bear witness)\b/);
W('KGD', 2.8, /\b(kingdom of (God|heaven)|everlasting kingdom|Your kingdom|His kingdom|kingdom of (His|our|the) \w+)\b/);
W('END', 2, /\b(last days?|end of the age|coming of (the Lord|our Lord|the Son)|day of the LORD|day of the Lord|great tribulation|new heaven|Babylon the great|thousand years)\b/);
W('ANG', 2.6, /\b(angels?|demons?|Satan|devil|evil spirits?|unclean spirits?|seraphim|demon-possessed|archangel|Beelzebul|serpent)\b/);
W('SUF', 2, /\b(suffer(s|ed|ing|ings)?|afflict(ed|ion|ions)|endur(e|ed|ance|ing)|persecut\w+|trials?|tribulations?|distress|hardships?|persever\w+|prison|chains|anguish|troubles?|imprison\w+|flogged|slaves)\b/);
W('LAM', 2.2, /\b(wept|weep(ing|s)?|mourn(ed|ing|s)?|lament(ation|ed|s)?|tears|grief|griev(ed|e|ing)|sorrow(s|ful)?|wail(ing)?|groan(s|ing)?|tore his (clothes|robes)|Alas)\b/);
W('DEA', 1.8, /\b(died|death|dead|buried|grave|Sheol|tomb|dust|perish|die|rested with his fathers|burial|vapor|futil(e|ity)|fleeting)\b/);
W('COU', 2.2, /\b(strong and courageous|courage(ous)?|[Dd]o not (be )?(fear|afraid)|[Bb]e strong|strength(en|ens|ened)?|fear not|bold(ly|ness)?|stand firm|take heart|not be afraid)\b/);
W('FAL', 2.4, /\b(false (prophets?|teachers?|apostles|doctrine|christs)|antichrist|deceivers?|different gospel|myths|leaven of|destructive heresies|prophesying lies|deluded)\b/);
W('FES', 2.4, /\b(Sabbaths?|Passover|Feast of|Unleavened Bread|Purim|New Moons?|festivals?|Jubilee|sacred assembly|feasts|Booths)\b/);
W('EXI', 2.2, /\b(exiles?|exiled|captiv(e|es|ity)|carried (away|into)|Babylon(ian)?s?|deported|banished|scatter(ed)? (you|them|among))\b/);
W('BLE', 2, /\b(bless(ed|ing|ings)?|Grace (and peace )?(to|be with) you|greet(s|ings)?|may the LORD|be with you all|peace to you)\b/);
const NT = new Set('MAT MAR LUK JOH ACT ROM 1CO 2CO GAL EPH PHI COL 1TH 2TH 1TI 2TI TIT PHM HEB JAM 1PE 2PE 1JO 2JO 3JO JUD REV'.split(' '));
const ONLYNT = new Set(['JES', 'CRO', 'CHU', 'DIS', 'GOS']); // topics that only make sense in the New Testament from words alone
// words in a list of names or a war report say little about the message of these passages
const SOFT = new Set(['KNG', 'FAM', 'LAN', 'JOU', 'DEA', 'WRK', 'WAR', 'GEN', 'SIN', 'LAW', 'TEM', 'MON', 'CON', 'PRO', 'JDG', 'VIO', 'HOL']);
function prior(v) { let r = null; for (const o of OUT[v.b]) if (o.c === v.c && v.v >= o.a && v.v <= o.b) r = o; return r; }
const MAN = {}; try { for (const l of fs.readFileSync(D + 'manual.txt', 'utf8').split(/\r?\n/)) { const m = l.match(/^(\S{3}) (\d+):(\d+)(?:-(\d+))? (.+)$/); if (m) for (let i = +m[3]; i <= +(m[4] || m[3]); i++) MAN[m[1] + ' ' + m[2] + ':' + i] = m[5].trim().split(/\s+/); } } catch (e) { }
const noPrior = [];
for (const v of V) {
  const o = prior(v); const s = {};
  if (!o) noPrior.push(v);
  const t = v.t;
  if (o) { s[o.t[0]] = 3; if (o.t[1]) s[o.t[1]] = /^(PSA|PRO|ECC|JOB|ROM|1CO|2CO|GAL|EPH|PHI|COL|1TH|2TH|1TI|2TI|TIT|HEB|JAM|1PE|2PE|1JO|MAT|LUK|JOH|ACT)$/.test(v.b) ? 1.75 : 1.9; }
  for (const [c, w, r] of LEX) {
    const n = (t.match(new RegExp(r.source, 'g')) || []).length; if (!n) continue;
    if (ONLYNT.has(c) && !NT.has(v.b) && !(o && o.t.includes(c))) continue;
    if (c === 'PRE' && /^(EST|1KI)$/.test(v.b)) continue;
    const inP = o && o.t.includes(c);
    let pts = w * (SOFT.has(c) && !inP ? 0.6 : 1) * (n > 1 ? 1.35 : 1);
    s[c] = (s[c] || 0) + (inP ? Math.min(pts, 2.2) : pts * 0.9);
  }
  // a passage's own first message stays first unless the words of the verse point clearly elsewhere
  let L = Object.entries(s).sort((a, b) => b[1] - a[1]);
  let out;
  if (MAN[v.b + ' ' + v.c + ':' + v.v]) out = MAN[v.b + ' ' + v.c + ':' + v.v];
  else if (!L.length) out = ["WIS"]; else { out = [L[0][0]]; const LEN = /^(PSA|PRO|ECC|JOB|ROM|1CO|2CO|GAL|EPH|PHI|COL|1TH|2TH|1TI|2TI|TIT|HEB|JAM|1PE|2PE|1JO|MAT|LUK|JOH)$/.test(v.b); const second = L.slice(1).find(x => (o && o.t.includes(x[0])) ? x[1] >= 1.7 : x[1] >= (LEN ? 1.8 : 2.3)); if (second) out.push(second[0]); }
  v.msg = out; v.prior = o; v.score = s;
}
module.exports = { V, NAMES, OUT, NT };
if (require.main === module) {
  console.log('verses without outline', noPrior.length, noPrior.slice(0, 40).map(v => v.b + ' ' + v.c + ':' + v.v).join(', '));
  const c = {}; let two = 0; for (const v of V) { for (const m of v.msg) c[m] = (c[m] || 0) + 1; if (v.msg.length > 1) two++; }
  console.log('two', two); console.log(Object.entries(c).sort((a, b) => b[1] - a[1]).map(x => x.join(':')).join(' '));
  for (const k in NAMES) if (!c[k]) console.log('unused', k);
}

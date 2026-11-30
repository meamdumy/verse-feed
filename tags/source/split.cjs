// Splits every "A and B" tag into two tags. A verse gets the half its words point to; when they point
// to both, or to neither, it gets both. For the pairs whose halves differ a lot (far: true), a verse
// whose own words don't tell follows the rest of its passage.
const P = (a, b, ra, rb, far) => ({ a, b, ra, rb, far: !!far });
const PAIRS = {
  'God’s Love and Mercy': P('God’s Love', 'God’s Mercy', /\b(loved?|loves|loving|beloved|kindness)\b/i, /\b(merc\w+|compassion\w*|gracious|pity|spared?|relent\w*|slow to anger|forgiv\w+)\b/i),
  'Salvation and Grace': P('Salvation', 'Grace', /\b(sav(e|ed|es|ing|ior)|salvation|redee\w+|redemption|ransom|rescued?)\b/i, /\b(grace|gracious\w*|gift|justified|freely)\b/i),
  'Protection and Deliverance': P('Protection', 'Deliverance', /\b(protect\w*|refuge|shield|fortress|stronghold|shelter|guards?|keeps?|safe\w*|rock|hiding|preserve\w*|watch(es)? over)\b/i, /\b(deliver\w*|rescue\w*|brought (you|them|us|me|out)|set free|escape\w*|saved?|out of Egypt|redeem\w*|freed)\b/i),
  'Guidance and Calling': P('Guidance', 'Calling', /\b(guid\w+|lead|leads|led|path\w*|way|teach|show me|direct\w*|steps|cloud|inquired?|lot)\b/i, /\b(call(ed|s|ing)?|chos\w+|choose|appoint\w*|sen[dt]|sending|anoint\w*|set apart|go to)\b/i),
  'Laws and Commands': P('Laws', 'Commands', /\b(laws?|statutes?|ordinances?|regulations?|decrees?|lawful|unlawful|whoever|if a man|anyone who)\b/i, /\b(command\w*|must|shall|do not|you are to)\b/i),
  'Holiness and Purity': P('Holiness', 'Purity', /\b(hol(y|iness)|consecrat\w*|sanctif\w*|set apart|saints|blameless|righteous\w*)\b/i, /\b(pur(e|ity|if\w+)|clean\w*|unclean\w*|wash\w*|defil\w*|infect\w*|skin|discharge|impur\w+|immoral\w*)\b/i),
  'Sacrifice and Offerings': P('Sacrifice', 'Offerings', /\b(sacrific\w*|altar|blood|slaughter\w*|lambs?|bulls?|rams?|goats?|atone\w*|burn\w*)\b/i, /\b(offering\w*|tithes?|firstfruits|gifts?|grain|contribution|presented?)\b/i),
  'Temple and Priesthood': P('The Temple', 'The Priesthood', /\b(temple|tabernacle|tent|house of|court(yard)?|sanctuary|curtains?|ark|table|lampstand|frames?|cubits?|gates?|pillars?|chambers?|gold|bronze|walls?)\b/i, /\b(priests?|priesthood|Levites?|Aaron|Eleazar|ephod|garments?|gatekeepers?|musicians|singers|breastpiece|Kohath\w*|Merari\w*|Gershon\w*|minister\w*)\b/i, true),
  'Praise and Thanksgiving': P('Praise', 'Thanksgiving', /\b(prais\w+|sing\w*|song|sang|bless\w*|exalt\w*|extol|hallelujah|glor\w+|music|magnif\w+)\b/i, /\b(thank\w*|grateful|gratitude|give thanks)\b/i),
  'Worship and Reverence': P('Worship', 'Reverence', /\b(worship\w*|bow\w*|serve|altar|knelt|kneel|fell facedown|come before)\b/i, /\b(fear\w*|rever\w+|awe|tremble\w*|holy ground|silence)\b/i),
  'Faith and Trust': P('Faith', 'Trust', /\b(faith\w*|believ\w+|belief)\b/i, /\b(trust\w*|rely|relies|relied|confiden\w+|refuge|hope\w*|wait\w*|lean|commit)\b/i),
  'Hope and Comfort': P('Hope', 'Comfort', /\b(hop(e|es|ed|ing)|wait\w*|future|look(ing)? forward|eager\w*|expect\w*|promise\w*)\b/i, /\b(comfort\w*|consol\w*|encourag\w*|heal\w*|refresh\w*|bind up|brokenhearted|wipe|tender\w*)\b/i),
  'Joy and Celebration': P('Joy', 'Celebration', /\b(joy\w*|rejoic\w*|glad\w*|delight\w*|happy|cheerful|laugh\w*)\b/i, /\b(celebrat\w*|feast\w*|banquet|wedding|danc\w+|shout\w*|trumpets?|festival|music)\b/i),
  'Peace and Rest': P('Peace', 'Rest', /\b(peace\w*|quarrel\w*|reconcil\w*|harmony|covenant)\b/i, /\b(rest\w*|sleep|lie down|quiet\w*|still|weary|calm)\b/i),
  'Kindness and Generosity': P('Kindness', 'Generosity', /\b(kind\w*|merc\w+|compassion|help\w*|favor|welcom\w*|care\w*|wash\w*|serv\w+|gentle\w*)\b/i, /\b(gener\w+|giv(e|es|ing|en)|gave|gifts?|lend\w*|shar\w+|poor|needy|contribut\w*|collection|offering|coins)\b/i),
  'Sin and Temptation': P('Sin', 'Temptation', /\b(sin\w*|iniquit\w*|transgress\w*|evil|wicked\w*|guilt\w*|adulter\w*|abomination\w*|immoral\w*)\b/i, /\b(tempt\w*|entic\w*|seduc\w*|desir\w+|lust\w*|lure\w*|snare|bait|craving\w*)\b/i),
  'Rebellion and Unbelief': P('Rebellion', 'Unbelief', /\b(rebel\w*|refus\w*|stubborn\w*|disobe\w*|turned away|forsak\w*|forsook|abandon\w*|grumbl\w*|reject\w*|stiff-necked|complain\w*|against)\b/i, /\b(unbelie\w*|did not believe|not believe|doubt\w*|hardened|hard\w* (of )?hearts?|faithless|sign)\b/i),
  'The Righteous and the Wicked': P('The Righteous', 'The Wicked', /\b(righteous\w*|upright\w*|godly|blameless|integrity|just|innocent|good man)\b/i, /\b(wicked\w*|evil\w*|ungodly|sinners?|fools?|violent|deceitful|unjust|crooked)\b/i, true),
  'Wisdom and Folly': P('Wisdom', 'Folly', /\b(wis(e|dom|er|ely)|understand\w*|knowledge|discern\w*|prudent|insight|instruction|counsel|discipline|learn\w*)\b/i, /\b(fool\w*|folly|simple|scoff\w*|mock\w*|senseless|stupid\w*|naive)\b/i, true),
  'Words and the Tongue': P('Words', 'The Tongue', /\b(words?|speak\w*|speech|spoke|say|vow\w*|oath|answer\w*|talk\w*|message)\b/i, /\b(tongues?|lips?|mouths?|slander\w*|gossip\w*|flatter\w*|whisper\w*)\b/i),
  'Money and Possessions': P('Money', 'Possessions', /\b(money|silver|gold|shekels?|talents?|denari\w+|coins?|pay\w*|paid|price|debts?|tax\w*|wages|rich\w*|poor|poverty|wealth\w*|bought|sold)\b/i, /\b(possess\w*|goods|property|treasur\w*|flocks?|herds?|livestock|cattle|donkeys|camels|plunder|barns?|belong\w*|spoils?)\b/i),
  'Work and Diligence': P('Work', 'Diligence', /\b(work\w*|labor\w*|buil[dt]\w*|toil\w*|harvest\w*|plow\w*|craftsm[ae]n|servants?|fields?|sow\w*)\b/i, /\b(diligen\w*|slack\w*|lazy|idle\w*|slumber|sluggard|steadfast|zeal\w*|eager\w*|persever\w*|skill\w*)\b/i),
  'Pride and Humility': P('Pride', 'Humility', /\b(prid\w*|proud\w*|arrogan\w*|haught\w*|boast\w*|exalt(s|ed)? (him|your|them|my)sel\w*|lofty|conceit\w*|scoff\w*)\b/i, /\b(humbl\w*|humility|lowly|meek\w*|gentle|least|servants?|child\w*|dust|unworthy)\b/i, true),
  'Conflict and Enemies': P('Conflict', 'Enemies', /\b(quarrel\w*|strife|disput\w*|contend\w*|argu\w*|anger|angry|conflict|divid\w*|division|fight\w*|accus\w*)\b/i, /\b(enem\w+|foes?|advers\w+|hate\w*|pursu\w*|plot\w*|oppress\w*|persecut\w*|seek my life|kill)\b/i),
  'Lies and Betrayal': P('Lies', 'Betrayal', /\b(lie[sd]?|lying|liars?|deceiv\w*|deceit\w*|false\w*|decept\w*|disguis\w*|trick\w*)\b/i, /\b(betray\w*|treacher\w*|conspir\w*|hand(ed)? (him|Him) over|denied|deny|disown\w*|unfaithful|sold)\b/i),
  'Violence and Murder': P('Violence', 'Murder', /\b(violen\w*|struck|beat\w*|blood\w*|attack\w*|seiz\w*|raped?|sword|stoned?)\b/i, /\b(murder\w*|kill\w*|slew|slain|put to death|slaughter\w*|assassin\w*|manslayer)\b/i),
  'War and Battle': P('War', 'Battle', /\b(wars?|warriors?|army|armies|conquer\w*|siege|besieg\w*|captur\w*|camp\w*|chariots?|troops|soldiers)\b/i, /\b(battle\w*|fought|fight\w*|struck|sword|ambush|attack\w*|pursu\w*|defeat\w*|fell)\b/i),
  'Kings and Leadership': P('Kings', 'Leadership', /\b(kings?|reign\w*|throne|royal|crown|queen|palace|Pharaoh|kingdom)\b/i, /\b(lead\w*|rulers?|elders?|judges?|officials?|commanders?|governor|princes?|shepherds?|chiefs?|overse\w*)\b/i),
  'Family and Children': P('Family', 'Children', /\b(famil\w*|father\w*|mother\w*|brothers?|sisters?|wife|husband|household|relatives|parents|ancestors)\b/i, /\b(child\w*|sons?|daughters?|infants?|born|birth|bore|conceiv\w*|pregnant|babes?|boys?|barren|womb|firstborn)\b/i),
  'Marriage and Romance': P('Marriage', 'Romance', /\b(marr\w+|wife|wives|husbands?|brides?|bridegroom|betroth\w*|divorc\w*|virgin|concubine\w*|widow)\b/i, /\b(beloved|darling|lov(e|ed|ely|es)|kiss\w*|beaut\w*|embrac\w*|adulter\w*|desir\w*|lilies|fragran\w*|handsome)\b/i, true),
  'Names and Genealogies': P('Names', 'Genealogies', /\b(names?|named|these (are|were) the)\b/i, /\b(sons? of|father of|descend\w*|clans?|generations?|genealog\w*|born to|families|tribes?)\b/i),
  'Land and Inheritance': P('Land', 'Inheritance', /\b(lands?|borders?|boundar\w*|territor\w*|cit(y|ies)|hill country|valley|Jordan|sea|fields?|settle\w*)\b/i, /\b(inherit\w*|heirs?|allot\w*|lots?|portion|possession|given to)\b/i),
  'Miracles and Healing': P('Miracles', 'Healing', /\b(miracl\w*|signs?|wonders?|loaves|fish|water|sea|wind|staff|walk(ing|ed) on|fire|raised|dead|oil|wine)\b/i, /\b(heal\w*|cur(e|ed|ing)|sick\w*|blind|lame|lepr\w*|leper|paraly\w*|deaf|mute|fever|bleeding|well|touch\w*|disease\w*|withered|demon\w*)\b/i, true),
  'Prophecy and Visions': P('Prophecy', 'Visions', /\b(prophe\w+|oracle|word of the LORD|declares|says|foretold|fulfill\w*|will (come|be|happen))\b/i, /\b(visions?|dream\w*|I saw|I looked|appeared|beast|wheels?|likeness|interpretation)\b/i, true),
  'Resurrection and Eternal Life': P('Resurrection', 'Eternal Life', /\b(resurrect\w*|rais(e|ed|es|ing)|ris(e|en|es|ing)|rose|tomb|dead|stone|third day|appeared)\b/i, /\b(eternal|everlasting|forever|live|life|imperishable|immortal\w*|never die)\b/i, true),
  'Church and Fellowship': P('The Church', 'Fellowship', /\b(church\w*|body|members?|saints|elders?|overseers?|deacons?|gifts?|apostles|prophets|temple|building)\b/i, /\b(fellowship|together|one another|brothers|united?|unity|share\w*|partner\w*|bread|greet\w*|love)\b/i),
  'Angels and Demons': P('Angels', 'Demons', /\b(angels?|archangel|seraphim|cherubim|Gabriel|Michael|heavenly|trumpet|bowl)\b/i, /\b(demon\w*|Satan|devil|unclean spirits?|evil spirits?|impure spirits?|Beelzebul|serpent|dragon|Legion|rulers|powers)\b/i, true),
  'Suffering and Endurance': P('Suffering', 'Endurance', /\b(suffer\w*|afflict\w*|pain\w*|distress\w*|anguish|troubl\w*|persecut\w*|beat\w*|prison\w*|chains?|oppress\w*|wounds?|groan\w*)\b/i, /\b(endur\w*|persever\w*|patien\w*|stand firm|steadfast|overcome|hold on|press on|race|faithful)\b/i),
  'Grief and Lament': P('Grief', 'Lament', /\b(grie\w+|sorrow\w*|we(pt|ep|eping)|tears?|mourn\w*|broken|bitter\w*|tore)\b/i, /\b(lament\w*|wail\w*|how long|why|cry|cried|alas|woe|dirge|groan\w*)\b/i),
  'Death and Mortality': P('Death', 'Mortality', /\b(death|die[sd]?|dead|buried|grave|tomb|Sheol|burial|killed)\b/i, /\b(mortal\w*|dust|grass|breath|vapor|fleeting|futil\w*|days|shadow|withers?|fade\w*|perish\w*)\b/i),
  'Courage and Strength': P('Courage', 'Strength', /(couragew*|afraid|fearw*|boldw*|bravew*|dismayw*|take heart|stand firm|valiant)/i, /(strongw*|strengthw*|mighty|powerw*|upholds?|armor|renew)/i),
  'Feasts and Sabbath': P('Feasts', 'The Sabbath', /\b(feasts?|Passover|Unleavened|Weeks|Booths|festivals?|appointed|Purim|Pentecost|Jubilee|New Moons?|assembly)\b/i, /\b(Sabbaths?|seventh|rest)\b/i, true),
  'Exile and Captivity': P('Exile', 'Captivity', /\b(exile\w*|scatter\w*|banish\w*|foreign|driven|deport\w*|remnant|nations)\b/i, /\b(captiv\w*|captur\w*|slaves?|prison\w*|chains|shackles|bound|carried (away|off)|took|taken)\b/i),
  'Blessings and Greetings': P('Blessings', 'Greetings', /\b(bless\w*|grace|peace|favor|prosper\w*|fruitful|multiply)\b/i, /\b(greet\w*|to the (church|saints)|apostle|servant of|beloved|Tychicus|I, Paul|kiss|regards|write|send)\b/i, true),
};
const SPEAKERS = {
  'Servants and Officials': P('Servants', 'Officials', /\b(servants?|attendants?|armor-bearer|messengers?|young m[ae]n|steward|maid\w*|your servant)\b/, /\b(officials?|officers?|commanders?|governor|captain|nobles?|princes?|advisers?|cupbearer|magicians|astrologers|treasurer|watchman|foremen)\b/i),
  'Elders and Leaders': P('Elders', 'Leaders', /\belders\b/i, /\b(leaders?|princes?|chiefs?|heads|officials|nobles|spies)\b/i),
};
// every tag of these verses, whatever the words say
const FIX = { 'JOH 3:16': ['God’s Love', 'Eternal Life'], 'PSA 23:1': ['God’s Provision', 'Guidance'], '1CO 13:13': ['Loving Others', 'Faith', 'Hope'] };
module.exports = function split(V, NAMES) {
  const all = { ...PAIRS, ...SPEAKERS };
  const left = Object.values(NAMES).filter(n => / and /.test(n) && !PAIRS[n]); if (left.length) throw new Error('not split: ' + left);
  const seg = new Map(); // passage -> tag -> [hits of a, hits of b]
  const half = (p, t) => [p.ra.test(t), p.rb.test(t)];
  for (const v of V) { const k = v.prior || v.b; if (!seg.has(k)) seg.set(k, {}); const m = seg.get(k); for (const c of v.msg) { const p = PAIRS[NAMES[c]]; if (!p) continue; const [a, b] = half(p, v.t), x = m[c] = m[c] || [0, 0]; if (a) x[0]++; if (b) x[1]++; } }
  const stat = { one: 0, both: 0 };
  for (const v of V) {
    const out = [];
    for (const c of v.msg) {
      const p = PAIRS[NAMES[c]]; if (!p) { out.push(NAMES[c]); continue; }
      let [a, b] = half(p, v.t);
      if (!a && !b && p.far) { const x = seg.get(v.prior || v.b)[c]; a = x[0] > 2 * x[1]; b = x[1] > 2 * x[0]; }
      if (a === b) { a = b = true; stat.both++; } else stat.one++;
      if (a) out.push(p.a); if (b) out.push(p.b);
    }
    v.messages = FIX[v.b + ' ' + v.c + ':' + v.v] || [...new Set(out)];
    v.speakersOut = [...new Set(v.sp.flatMap(s => { const p = SPEAKERS[s]; if (!p) return [s]; let [a, b] = half(p, v.t.replace(/“[^”]*”/g, '') || v.t); if (a === b) return [p.a, p.b]; return [a ? p.a : p.b]; }))];
  }
  // Names in their old order, each pair side by side.
  const M = Object.values(NAMES).flatMap(n => PAIRS[n] ? [PAIRS[n].a, PAIRS[n].b] : [n]);
  return { M, stat };
};

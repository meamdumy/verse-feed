const {V,Q,ents}=require('./speak.cjs');
const FEM=new Set('Eve Sarai Sarah Hagar Rebekah Rachel Leah Tamar Miriam Zipporah Rahab Deborah Jael Delilah Naomi Ruth Orpah Hannah Michal Merab Abigail Bathsheba Jezebel Athaliah Huldah Esther Zeresh Mary Martha Elizabeth Anna Sapphira Lydia Rizpah Acsah'.split(' ').concat(['Mary Magdalene','A Woman','@queen','Pharaoh’s Daughter']));
const PL=new Set(['The People','Servants and Officials','The Disciples','Religious Leaders','Angels','Demons','@g']);
const GOS=new Set(['MAT','MAR','LUK','JOH']);
const PROPH=new Set(['ISA','JER','EZE','HOS','JOE','AMO','OBA','MIC','NAH','HAB','ZEP','HAG','ZEC','MAL','LAM']);
const IAM={ISA:'Isaiah',JER:'Jeremiah',EZE:'Ezekiel',HOS:'Hosea',AMO:'Amos',ZEC:'Zechariah',HAB:'Habakkuk',NEH:'Nehemiah',DAN:'Daniel',REV:'John',ACT:'Luke',EZR:'Ezra',PSA:'Psalmist',ECC:'Solomon',DEU:'Moses',LAM:'Jeremiah'};
const gen=c=>FEM.has(c)?'f':PL.has(c)?'p':'m';
const DIV=b=>GOS.has(b)?'Jesus':'The LORD';
let hist=[],lastBk='',lastCh=0;
function nearbyEnts(i,k,n){ // narration entities in preceding verses (outside quotes), nearest last
 let out=[];for(let j=Math.max(0,i-n);j<=i;j++){const v=V[j];if(v.b!==V[i].b)continue;let t=j===i?v.t.slice(0,k):v.t;let a=[...t];for(const s of v.segs)for(let x=s.s;x<=s.e&&x<a.length;x++)a[x]=' ';for(const e of ents(a.join('')))if(e.c[0]!=='@')out.push({...e,j});}
 return out;}
for(const q of Q){
 const v=V[q.i];if(v.b!==lastBk){hist=[];lastBk=v.b;}
 hist=hist.filter(h=>q.i-h.endi<=6);
 let src=q.post&&q.post.e?q.post:(q.pre&&q.pre.e?q.pre:null);
 let w=src?src.e.w:null,c=src?src.e.c:null,how=q.post&&q.post.e?'post':'pre',verb=src?src.verb:null;
 const prev=hist[hist.length-1];
 const rep=/repl|answer|respon|object|protest|insist|retort/.test(verb||'');
 if(c&&c[0]!=='@'){if(c==='God'||c==='The LORD')c=c;}
 else if(c==='@lord'){c=GOS.has(v.b)||v.b==='ACT'?'Jesus':'The LORD';how+='-lord';}
 else if(c==='@pron'){
  const p=w.toLowerCase();const g=p==='she'?'f':p==='they'?'p':'m';
  how='pron';
  if(p==='i'||p==='we'){c=IAM[v.b]||'?';}
  else if(p==='you'){c='?';}
  else{
   let frag=q.post&&q.post.e?'':q.frag;
   const midCap=w==='He'&&(()=>{const s=(q.post&&q.post.e)?V[q.end[0]].t.slice(q.end[1]):q.frag;const at=s.indexOf('He');const pr=s.slice(0,at).trimEnd();return pr&&!/[.!?]$/.test(pr);})();
   let ne=nearbyEnts(q.i,q.k,4).filter(e=>gen(e.c)===g);
   // subject in same narration fragment
   let sameFrag=frag?ents(frag).filter(e=>e.c[0]!=='@'&&!e.poss&&gen(e.c)===g):[];
   if(midCap){c=DIV(v.b);how='cap';}
   else if((q.post&&q.post.e||!sameFrag.length||rep)&&prev&&q.i-prev.endi<=1){
     // conversation: the other party
     const other=[...hist].reverse().find(h=>h.c!==prev.c&&gen(h.c)===g);
     const addr=prev.addr&&gen(prev.addr)===g?prev.addr:null;
     const contFrag=q.prevInVerse&&!(q.post&&q.post.e)&&src===q.pre&&prev.postUsed===q.frag; // same attribution
     if(contFrag)c=prev.c; else if(addr&&addr!==prev.c)c=addr; else if(other)c=other.c; else {const n2=ne.filter(e=>e.c!==prev.c);c=n2.length?n2[n2.length-1].c:(gen(prev.c)===g?prev.c:'?');}
     how='alt';
     // Gospels: "He" at the start, speaker before was not Jesus
     if(GOS.has(v.b)&&w==='He'&&prev.c!=='Jesus')c='Jesus';
   }
   else if(sameFrag.length){c=sameFrag[0].c;how='frag';}
   else if(ne.length){c=ne[ne.length-1].c;how='near';}
   else c='?';
  }
 }
 else if(c==='@king'){const ks=nearbyEnts(q.i,q.k,12).map(e=>e.c).filter(n=>/^(Saul|David|Solomon|Rehoboam|Jeroboam|Ahab|Jehoshaphat|Joram|Ahaziah|Joash|Hezekiah|Josiah|Zedekiah|Jehoiakim|Xerxes|Artaxerxes|Darius|Nebuchadnezzar|Belshazzar|Herod|Pharaoh|Balak|Abimelech|King of Israel|Ben-hadad|Achish|Agrippa)$/.test(n));c=ks.length?ks[ks.length-1]:'?';how='king';}
 else if(c){c='?'+w;how='misc';}
 else { // nothing: no frag or no verb
  how='none';
  if(PROPH.has(v.b))c='The LORD';
  else if(prev&&q.i-prev.endi<=1&&!q.frag.trim())c=prev.c+'~';
  else c='?';
 }
 q.sp=c;q.how=how;
 const addrM=(q.frag.match(/(?:\bto|told|asked|answered|commanded|questioned|replied to|urged|begged|instructed|ordered|rebuked)\s+(.{2,40})/)||[])[1];let ad=null;if(addrM){const e=ents(addrM);if(e.length&&e[0].at<4&&e[0].c[0]!=='@')ad=e[0].c;}
 hist.push({c:String(c).replace('~',''),addr:ad,endi:q.end?q.end[0]:q.i,postUsed:q.post&&q.post.e?V[q.end[0]].t.slice(q.end[1]+1).split('“')[0]:null});
}
// same attribution between two halves
for(let n=1;n<Q.length;n++){const a=Q[n-1],b=Q[n];if(a.end&&a.post&&a.post.e&&b.pre&&!(b.post&&b.post.e)&&a.end[0]===b.i&&b.frag===V[b.i].t.slice(a.end[1]+1,b.k)){b.sp=a.sp;b.how='cont';}}
let last=-1,n=0;for(const q of Q){if(q.i!==last){last=q.i;n=0;}q.key=V[q.i].c+":"+V[q.i].v+" bcdefghij"[n++].trim();}

const fs=require('fs');const OV={};for(const f of fs.readdirSync(__dirname).filter(f=>/^ov\d+\.txt$/.test(f)).sort())for(const l of fs.readFileSync(__dirname+'/'+f,'utf8').split(/\r?\n/)){if(!l.trim())continue;const b=l.slice(0,3);for(const p of l.slice(4).split(';')){const m=p.trim().match(/^(\d+:\d+[a-z]?)\s+(.+)$/);if(m)OV[b+' '+m[1]]=m[2];else if(p.trim())console.error('bad',b,p);}}
const MISC={'the priest':'A Priest','The priest':'A Priest'};
let used=new Set();
for(let n=0;n<Q.length;n++){const q=Q[n],k=V[q.i].b+' '+q.key;if(OV[k]){q.sp=OV[k];q.ov=1;used.add(k);}
 else if(q.how==='cont'&&Q[n-1].i===q.i)q.sp=Q[n-1].sp; else if(q.how==='cont')q.sp=Q[n-1].sp;}
for(const k in OV)if(!used.has(k))console.error('unused override',k);
module.exports={V,Q};
if(require.main===module){
 const st={};for(const q of Q)st[q.how]=(st[q.how]||0)+1;console.log(st);
 const from=process.argv[2],books=process.argv[2].split(',');
 for(const b of books){let out=[],ch=0;for(const q of Q){const v=V[q.i];if(q.ov||v.b!==b||q.how==='cont'||((q.how==='pre'||q.how==='post')&&q.sp!=='?'))continue;
  let s=(q.post&&q.post.e?'/'+V[q.end[0]].t.slice(q.end[1]+1,q.end[1]+26).trim():q.frag.trim().slice(-34));
  out.push(`${q.key} ${q.sp}|${s}|${v.t.slice(q.k+1,q.k+18)}`);}
  console.log('== '+b+' '+out.length+'\n'+out.join('\n'));}
}

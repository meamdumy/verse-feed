// Quote parser: finds every top-level spoken segment of the BSB and where it starts and ends.
const fs=require('fs');
const L=fs.readFileSync(__dirname+'/../../assets/bsb.txt','utf8').replace(/^﻿/,'').split(/\r?\n/).filter(Boolean);
const V=[];for(const l of L){const m=l.match(/^(\S+) (\d+):(\d+)\s*(.*)$/);if(!m||!m[4])continue;V.push({b:m[1],c:+m[2],v:+m[3],t:m[4],segs:[]});}
// segs: {q, text, start, end, opens, closes}
let Q=[];
function run(){
 let open=null,book='';let warn=[];
 for(let i=0;i<V.length;i++){const v=V[i];
  if(v.b!==book){if(open){warn.push('unclosed at end of '+book+' from '+open.ref);open=null;}book=v.b;}
  let pos=0,t=v.t,segStart=open?0:-1;
  for(let k=0;k<t.length;k++){const ch=t[k];
   if(ch==='“'){ if(open){ // re-open: a new paragraph of the same speech, or a missing close
       if(k===0){/*paragraph continuation*/ open.re=(open.re||0)+1;}
       else open.nest=(open.nest||0)+1;
     } else {open={id:Q.length,ref:v.b+' '+v.c+':'+v.v,i,k};Q.push(open);segStart=k;} }
   else if(ch==='”'){ if(open&&open.nest){open.nest--;}else if(open){open.end=[i,k];v.segs.push({q:open,s:segStart,e:k});open=null;segStart=-1;} else warn.push('stray close '+v.b+' '+v.c+':'+v.v); }
  }
  if(open)v.segs.push({q:open,s:segStart,e:t.length});
  if(open&&i-open.i>120)(open.long=1);
 }
 return warn;
}
const warn=run();
module.exports={V,Q,warn};
if(require.main===module){console.log(V.length,Q.length,warn.length);console.log(warn.join('\n'));
 const long=Q.filter(q=>q.end&&q.end[0]-q.i>60).map(q=>q.ref+'..'+V[q.end[0]].c+':'+V[q.end[0]].v+' '+(q.end[0]-q.i));console.log('LONG\n'+long.join('\n'));}

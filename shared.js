const SB=supabase.createClient(CONFIG.url,CONFIG.key);
let S={};
function h(t,a,...k){const e=document.createElement(t);for(const[n,v]of Object.entries(a||{})){if(n==='class')e.className=v;else if(n.startsWith('on'))e[n]=v;else if(v!==false&&v!=null)e.setAttribute(n,v)}k.flat(9).forEach(c=>{if(c==null||c===false)return;e.append(c.nodeType?c:document.createTextNode(String(c)))});return e}
const money=n=>(S.cur||'')+Number(n||0).toLocaleString();
const today=()=>new Date().toISOString().slice(0,10);
const days=(a,b)=>Math.max(0,Math.round(((b?new Date(b):new Date())-new Date(a))/864e5));
const img=u=>u&&/^https:/.test(u)?u:null;
let msg='';function toast(m,r){msg=m;r();setTimeout(()=>{msg='';r()},3500)}

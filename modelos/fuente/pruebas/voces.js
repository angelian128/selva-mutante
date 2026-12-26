// voces en la versión de celular: cuánta memoria queda ocupada después de varias líneas y cuánto se detiene el juego al empezar cada una.
// Uso: node voces.js <dirección de jugar/>. Empieza partida nueva y escucha la presentación, que son cuatro líneas seguidas
const {chromium}=require('playwright');(async()=>{const b=await chromium.launch({args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist','--autoplay-policy=no-user-gesture-required','--js-flags=--expose-gc']});
const c=await b.newContext({viewport:{width:844,height:390},deviceScaleFactor:1,isMobile:true,hasTouch:true});const p=await c.newPage();const e=[];
p.on('console',m=>/ERROR|SCRIPT|WARN/.test(m.text())&&e.push(m.text().slice(0,200)));p.on('pageerror',x=>e.push('ERR '+x.message));
await p.addInitScript(()=>{const M=window.__v={l:[]};const cb=BaseAudioContext.prototype.createBuffer;BaseAudioContext.prototype.createBuffer=function(a,f,r){const t=performance.now(),x=cb.call(this,a,f,r);M.l.push({t,mb:a*f*4/1e6,seg:f/r,ref:new WeakRef(x),cuadro:null});return x};
let antes=performance.now();const k=()=>{const n=performance.now();for(const q of M.l)if(q.cuadro===null&&q.t<=n)q.cuadro=n-antes;antes=n;requestAnimationFrame(k)};requestAnimationFrame(k)});
await p.goto(process.argv[2]);await p.waitForFunction(()=>document.querySelector('#carga').style.display==='none',null,{timeout:60000});
const s=await c.newCDPSession(p),W=t=>p.waitForTimeout(t);await W(2500);await s.send('Input.dispatchTouchEvent',{type:'touchStart',touchPoints:[{x:170,y:287,id:1}]});await W(150);await s.send('Input.dispatchTouchEvent',{type:'touchEnd',touchPoints:[]});
await W(+(process.argv[3]||60)*1000);
console.log(await p.evaluate(async()=>{for(let i=0;i<4;i++){gc();await new Promise(r=>setTimeout(r,300))}const l=window.__v.l,mb=q=>q.reduce((a,x)=>a+x.mb,0).toFixed(1),v=l.filter(x=>x.ref.deref());
return `creados ${l.length}: ${mb(l)} MB; siguen en memoria ${v.length}: ${mb(v)} MB\núltimos: `+l.slice(-7).map(x=>`${(x.t/1000).toFixed(1)}s dura ${x.seg.toFixed(1)}s ${x.mb.toFixed(1)}MB cuadro ${x.cuadro&&x.cuadro.toFixed(0)}ms ${x.ref.deref()?'sigue':'libre'}`).join('\n')}));
await p.screenshot({path:(process.env.S||'/tmp')+'/voces.png'});console.log([...new Set(e)].join('\n'),'fin');await b.close()})()

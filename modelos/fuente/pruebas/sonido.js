// sonido en la versión de celular: cuánta memoria ocupa ya descomprimido, cuánto tarda en cargar y si de verdad sale algo.
// Uso: node sonido.js <dirección de jugar/>
const {chromium}=require('playwright');(async()=>{const b=await chromium.launch({args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist','--autoplay-policy=no-user-gesture-required']});
const c=await b.newContext({viewport:{width:844,height:390},deviceScaleFactor:1,isMobile:true,hasTouch:true});const p=await c.newPage();const e=[];
p.on('console',m=>/ERROR|SCRIPT|WARN/.test(m.text())&&e.push(m.text().slice(0,200)));p.on('pageerror',x=>e.push('ERR '+x.message));
await p.addInitScript(()=>{const M=window.__son={mb:0,n:0,oido:null};const cb=BaseAudioContext.prototype.createBuffer;BaseAudioContext.prototype.createBuffer=function(a,f,r){M.mb+=a*f*4/1e6;M.n++;return cb.call(this,a,f,r)};
const co=AudioNode.prototype.connect;AudioNode.prototype.connect=function(d,...x){if(d instanceof AudioDestinationNode&&!(this instanceof AnalyserNode)){if(!M.oido){M.oido=new AnalyserNode(d.context,{fftSize:32768});co.call(M.oido,d)}return co.call(this,M.oido,...x)}return co.call(this,d,...x)}});
const oir=()=>p.evaluate(()=>{const o=window.__son.oido;if(!o)return null;const a=new Float32Array(o.fftSize);o.getFloatTimeDomainData(a);let s=0,m=0;for(const v of a){s+=v*v;m=Math.max(m,Math.abs(v))}return Math.round(10*Math.log10(s/a.length+1e-12))+' dB, pico '+m.toFixed(2)});
const t0=Date.now();await p.goto(process.argv[2]);await p.waitForFunction(()=>document.querySelector('#carga').style.display==='none',null,{timeout:60000});console.log('menú a los',((Date.now()-t0)/1000).toFixed(1),'s');
const s=await c.newCDPSession(p);const W=t=>p.waitForTimeout(t),tt=(t,l)=>s.send('Input.dispatchTouchEvent',{type:t,touchPoints:l}),tocar=async(x,y)=>{await tt('touchStart',[{x,y,id:1}]);await W(150);await tt('touchEnd',[])};
await W(2500);console.log('menú:',await oir());await tocar(170,287);
let antes=-1,igual=0;for(let i=0;i<60&&igual<6;i++){await W(1000);const n=await p.evaluate(()=>window.__son.n);igual=n===antes&&n>20?igual+1:0;antes=n}
for(let i=0;i<4;i++){await W(700);console.log('en el juego:',await oir())}
console.log(await p.evaluate(()=>`${window.__son.n} sonidos listos, ${window.__son.mb.toFixed(0)} MB en memoria`));await p.screenshot({path:(process.env.S||'/tmp')+'/sonido.png'});
console.log([...new Set(e)].join('\n'),'fin');await b.close()})()

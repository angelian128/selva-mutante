// El menú avisa cuando se publica otra versión, y "Continuar" abre el respaldo si la partida quedó dañada. Uso: node version.js <carpeta del juego>
const {chromium}=require('playwright'),http=require('http'),fs=require('fs'),path=require('path');
const R=process.argv[2],T={'.html':'text/html','.js':'text/javascript','.wasm':'application/wasm'};let otra='';const pidio=[];
const s=(q,r)=>{let u=decodeURI(q.url.split('?')[0]);if(u.endsWith('/'))u+='index.html';pidio.push(q.url);if(otra&&u.endsWith('version.txt'))return r.end(otra);const f=path.join(R,u);if(!fs.existsSync(f)){r.writeHead(404);return r.end()}r.writeHead(200,{'Content-Type':T[path.extname(f)]||'application/octet-stream'});fs.createReadStream(f).pipe(r)};
const ok=(c,t)=>console.log((c?'BIEN  ':'FALLA ')+t);
(async()=>{const a=http.createServer(s).listen(8141);
const b=await chromium.launch({args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist']});const c=await b.newContext({viewport:{width:844,height:390},isMobile:true,hasTouch:true});const p=await c.newPage();const cdp=await c.newCDPSession(p),toca=async(x,y)=>{await cdp.send('Input.dispatchTouchEvent',{type:'touchStart',touchPoints:[{x,y,id:1}]});await p.waitForTimeout(140);await cdp.send('Input.dispatchTouchEvent',{type:'touchEnd',touchPoints:[]})};
const lista=()=>p.waitForFunction(()=>document.querySelector('#carga').style.display==='none',null,{timeout:60000}).then(()=>p.waitForTimeout(2500)),foto=n=>p.screenshot({path:process.env.S+'/ver_'+n+'.png'});
const v=fs.readFileSync(path.join(R,'jugar/version.txt'),'utf8').trim();
await p.goto('http://127.0.0.1:8141/jugar/');await lista();await foto('1_normal');
ok(pidio.some(x=>x.endsWith('index.pck?v='+v)),'pide el juego de su versión, '+v);ok(await p.evaluate(()=>window.hayNueva)===false,'sin versión nueva no avisa');
// se publica otra mientras la página sigue abierta
otra='99.0\n';await p.evaluate(()=>document.dispatchEvent(new Event('visibilitychange')));await p.waitForTimeout(2500);await foto('2_aviso');ok(await p.evaluate(()=>window.hayNueva)===true,'al publicarse otra, avisa');
// con el dedo sobre el primer renglón del menú; al recargar vuelve a pedir la página
otra='';const n=pidio.filter(x=>x==='/jugar/').length;await p.evaluate(()=>window.vieja=1);await toca(170,238);
await p.waitForFunction(()=>!window.vieja,null,{timeout:15000}).catch(()=>{});await lista();await foto('3_despues');ok(pidio.filter(x=>x==='/jugar/').length>n,'al tocarlo carga la página otra vez');
// una partida cortada a la mitad y su respaldo sano
await p.evaluate(()=>new Promise(r=>{const q=indexedDB.open('/userfs');q.onsuccess=()=>{const t=q.result.transaction('FILE_DATA','readwrite'),s=t.objectStore('FILE_DATA'),k=s.getAllKeys();k.onsuccess=()=>{const d=k.result.find(x=>x.endsWith('Selva Mutante'))||'/userfs/godot/app_userdata/Selva Mutante',pon=(n,x)=>s.put({timestamp:new Date(),mode:33206,contents:new TextEncoder().encode(x)},d+'/'+n);
 if(!k.result.includes(d))for(const x of['/userfs/godot','/userfs/godot/app_userdata',d])s.put({timestamp:new Date(),mode:16895},x);
 pon('partida.json','{"version":4,"paso":3,"niv');pon('partida_anterior.json',JSON.stringify({version:4,paso:3,nivel:2,guia:["caminar","mirar","leer","rombo","correr","juntar"]}))};t.oncomplete=()=>{q.result.close();r()}}}));
await p.goto('about:blank');await p.goto('http://127.0.0.1:8141/jugar/');await lista();await foto('4_continuar');await toca(170,238);
for(let i=0;i<14;i++){await p.waitForTimeout(1000);await foto('5_juego_'+String(i).padStart(2,'0'))}
await b.close();process.exit()})()

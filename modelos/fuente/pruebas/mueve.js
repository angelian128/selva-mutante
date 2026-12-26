// Saca la partida con un archivo en un navegador y la trae en otro, tocando los botones de verdad. Uso: node mueve.js <carpeta del juego>
const {chromium}=require('playwright'),http=require('http'),fs=require('fs'),path=require('path');
const R=process.argv[2],S=process.env.S,T={'.html':'text/html','.js':'text/javascript','.wasm':'application/wasm'};
const s=(q,r)=>{let u=decodeURI(q.url.split('?')[0]);if(u.endsWith('/'))u+='index.html';const f=path.join(R,u);if(!fs.existsSync(f)){r.writeHead(404);return r.end()}r.writeHead(200,{'Content-Type':T[path.extname(f)]||'application/octet-stream'});fs.createReadStream(f).pipe(r)};
const ok=(c,t)=>console.log((c?'BIEN  ':'FALLA ')+t),D='/userfs/godot/app_userdata/Selva Mutante';
const PARTIDA={version:4,paso:3,nivel:4,xp:20,vida:51,pos:[],hora:0.4,guia:['caminar','mirar','leer','rombo','correr','juntar'],inv:{fibra:9,flechas:5}};
(async()=>{http.createServer(s).listen(8151);const b=await chromium.launch({args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist']});
const aparato=async n=>{const c=await b.newContext({viewport:{width:844,height:390},isMobile:true,hasTouch:true,acceptDownloads:true}),p=await c.newPage(),cdp=await c.newCDPSession(p);
 p.toca=async(x,y)=>{await cdp.send('Input.dispatchTouchEvent',{type:'touchStart',touchPoints:[{x,y,id:1}]});await p.waitForTimeout(140);await cdp.send('Input.dispatchTouchEvent',{type:'touchEnd',touchPoints:[]});await p.waitForTimeout(900)};
 p.abre=async()=>{await p.goto('about:blank');await p.goto('http://127.0.0.1:8151/jugar/');await p.waitForFunction(()=>document.querySelector('#carga').style.display==='none',null,{timeout:60000});await p.waitForTimeout(2000)};
 p.foto=m=>p.screenshot({path:S+'/mueve_'+n+'_'+m+'.png'});
 p.pon=t=>p.evaluate(([D,t])=>new Promise(r=>{const q=indexedDB.open('/userfs');q.onsuccess=()=>{const x=q.result.transaction('FILE_DATA','readwrite'),s=x.objectStore('FILE_DATA');for(const d of['/userfs/godot','/userfs/godot/app_userdata',D])s.put({timestamp:new Date(),mode:16895},d);s.put({timestamp:new Date(),mode:33206,contents:new TextEncoder().encode(t)},D+'/partida.json');x.oncomplete=()=>{q.result.close();r()}}}),[D,t]);
 p.lee=()=>p.evaluate(D=>new Promise(r=>{const q=indexedDB.open('/userfs');q.onsuccess=()=>{const g=q.result.transaction('FILE_DATA').objectStore('FILE_DATA').get(D+'/partida.json');g.onsuccess=()=>{q.result.close();r(g.result?new TextDecoder().decode(g.result.contents):'')}}}),D);
 p.dice=()=>p.textContent('#archivo p');await p.abre();return p};
const [A,B]=await Promise.all([aparato('A'),aparato('B')]);
await A.pon(JSON.stringify(PARTIDA));await A.abre();
// Configuración, General. Las posiciones salen de las fotos
const general=async(p,y)=>{await p.toca(170,y);await p.toca(40,28);await p.foto('general')};
await Promise.all([general(A,337),general(B,337)]);
const X=670;await B.toca(X,232);await B.foto('nada');ok((await B.dice()).includes('Todavía no tienes'),'sin partida, lo dice');await B.click('#cierra');
await A.toca(X,232);await A.foto('sacar');const [d]=await Promise.all([A.waitForEvent('download',{timeout:8000}),A.tap('#guarda')]);const f=S+'/partida-selva.json';await d.saveAs(f);
ok(d.suggestedFilename()==='partida-selva.json'&&fs.readFileSync(f,'utf8')===JSON.stringify(PARTIDA),'el archivo trae la partida completa');
await B.toca(X,278);await B.foto('traer');fs.writeFileSync(S+'/otra.json','{"foto":1}');await B.setInputFiles('#elige input',S+'/otra.json');await B.waitForTimeout(500);ok((await B.dice()).includes('No se cambió nada'),'un archivo que no es partida se rechaza');
await B.setInputFiles('#elige input',f);await B.waitForTimeout(500);await B.foto('confirma');ok((await B.dice()).includes('nivel 4'),'antes de cambiar nada, pregunta');
await B.tap('#pone');await B.waitForTimeout(3500);await B.foto('listo');ok((await B.dice()).includes('Listo'),'la acepta');await B.tap('#cierra');await B.waitForTimeout(1500);await B.foto('menu');
ok(await B.lee()===JSON.stringify(PARTIDA),'en el otro navegador queda la misma partida, letra por letra');
await A.context().close();await B.toca(170,238);let g={};for(let i=0;i<12&&!g.visto;i++){await B.waitForTimeout(1000);g=JSON.parse(await B.lee()||'{}')}
await B.foto('juego');await b.close();process.exit()})().catch(e=>{console.log('FALLA '+e);process.exit(1)})

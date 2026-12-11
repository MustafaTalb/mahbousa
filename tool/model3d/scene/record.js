// node record.js <root> <page> <outdir> <fps | comma list of seconds>
// Serves <root>, drives window.renderAt(t) in Chromium (SwiftShader WebGL) and saves one PNG per frame.
const {chromium}=require('playwright');const http=require('http');const fs=require('fs');const path=require('path');
const [root,page_,out,spec]=process.argv.slice(2);fs.mkdirSync(out,{recursive:true});
const types={'.html':'text/html','.js':'text/javascript','.glb':'model/gltf-binary','.webp':'image/webp'};
const srv=http.createServer((q,s)=>{const f=path.join(root,decodeURIComponent(q.url.split('?')[0]));fs.readFile(f,(e,d)=>{if(e){s.writeHead(404);s.end();return;}s.writeHead(200,{'Content-Type':types[path.extname(f)]||'application/octet-stream'});s.end(d);});}).listen(8766,async()=>{
const b=await chromium.launch({args:['--use-angle=swiftshader','--enable-unsafe-swiftshader']});const p=await b.newPage({viewport:{width:1280,height:720}});
p.on('pageerror',e=>console.log('err:',e.message));p.on('console',m=>{if(m.type()==='error')console.log('console:',m.text())});
await p.goto('http://localhost:8766/'+page_);await p.waitForFunction('window.DONE',null,{timeout:180000});
let times;if(spec.includes(',')||spec.includes('.'))times=spec.split(',').map(Number);else{const fps=+spec;const d=await p.evaluate('window.DURATION');times=[...Array(Math.round(d*fps)).keys()].map(i=>i/fps);}
for(let i=0;i<times.length;i++){await p.evaluate(t=>window.renderAt(t),times[i]);await p.screenshot({path:path.join(out,String(i).padStart(4,'0')+'.png')});if(i%60==0)console.log('frame',i,'/',times.length);}
await b.close();srv.close();});

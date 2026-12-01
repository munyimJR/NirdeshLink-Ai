import {spawn} from "node:child_process";
import {existsSync} from "node:fs";
import {resolve} from "node:path";
import {fileURLToPath} from "node:url";
import express from "express";

const root=fileURLToPath(new URL("../",import.meta.url));
const python=process.env.PYTHON_EXECUTABLE||resolve(root,process.platform==="win32"?".venv/Scripts/python.exe":".venv/bin/python");
const paths=["services/api/dist/start.js","apps/admin/dist/index.html","build/web/index.html"];
for(const file of paths)if(!existsSync(resolve(root,file)))throw Error("Missing build output: "+file+". See README.md.");
if(!existsSync(python))throw Error("Install the Python service dependencies first.");
const children=[],servers=[];
let stopping=false;
function stop(code=0){
 if(stopping)return;stopping=true;
 for(const s of servers)s.close();
 for(const p of children)p.kill();
 process.exitCode=code;
}
function start(exe,args,cwd=root){
 const p=spawn(exe,args,{cwd,windowsHide:true,stdio:"inherit",env:{...process.env,PYTHONUTF8:"1"}});
 children.push(p);
 p.on("exit",code=>{if(!stopping)stop(code??1);});p.on("error",()=>stop(1));
}
function site(port,path){
 const app=express();app.disable("x-powered-by");app.use(express.static(resolve(root,path)));
 const s=app.listen(port,"127.0.0.1");servers.push(s);s.on("error",e=>{console.error(e.message);stop(1);});
}
if(process.env.LLM_MODEL==="nirdesh-local"&&process.env.PROVIDER_BASE_URL==="http://127.0.0.1:8085/v1"){
 const exe=process.env.LLAMA_SERVER||resolve(root,"build/local-model/runtime/llama-server.exe");
 const model=process.env.LLAMA_MODEL||resolve(root,"build/local-model/qwen2.5-1.5b-instruct-q4_k_m.gguf");
 if(!existsSync(exe)||!existsSync(model))throw Error("Set LLAMA_SERVER and LLAMA_MODEL to the local runner and GGUF file.");
 start(exe,["--model",model,"--alias","nirdesh-local","--host","127.0.0.1","--port","8085","--threads","4","--ctx-size","4096","--parallel","1","--log-disable"]);
}
// Prefer the larger speech model when it has been downloaded.
const better=resolve(root,"build/whisper-small");
if(process.env.WHISPER_MODEL_DIR&&existsSync(resolve(better,"model.bin")))process.env.WHISPER_MODEL_DIR=better;
start(python,["-m","uvicorn","nirdesh.app:app","--host","127.0.0.1","--port","8000","--no-access-log"],resolve(root,"services/ai"));
start(process.execPath,["services/api/dist/start.js"]);
site(8181,"build/web");site(5173,"apps/admin/dist");
console.log("Guest app: http://localhost:8181   Editorial console: http://127.0.0.1:5173");
for(const signal of ["SIGINT","SIGTERM"])process.on(signal,()=>stop());

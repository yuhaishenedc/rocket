import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import {encode} from './codec.mjs';
const dir=process.env.DATA_DIR||'data';
fs.mkdirSync(dir,{recursive:true});
const file=path.join(dir,'project.yaml');
const names=['规划','跟踪','惯性导航','组合导航','综合'];
let state=fs.existsSync(file)?JSON.parse(fs.readFileSync(file,'utf8')):{version:1,revision:0,endian:'little',pages:names.map(name=>({name,revision:0,fields:[]}))};
function persist(next){
  fs.writeFileSync(file+'.tmp',JSON.stringify(next,null,2)+'\n');
  fs.renameSync(file+'.tmp',file);
  state=next;
}
if(!fs.existsSync(file)) persist(state);
const assets={'/':['index.html','text/html'],'/app.mjs':['app.mjs','text/javascript'],'/codec.mjs':['codec.mjs','text/javascript'],'/style.css':['style.css','text/css']};
http.createServer(async(req,res)=>{
  const send=(status,body,type='application/json')=>{res.writeHead(status,{'Content-Type':type+'; charset=utf-8','Cache-Control':'no-store'});res.end(body);};
  try{
    if(req.method==='GET' && Object.hasOwn(assets,req.url)){
      const [name,type]=assets[req.url];return send(200,fs.readFileSync(name),type);
    }
    if(req.method==='GET' && req.url==='/api/project') return send(200,JSON.stringify(state));
    if(req.method!=='POST'||req.url!=='/api/save') return send(404,'{}');
    let chunks=[],length=0;
    for await(const chunk of req){length+=chunk.length;if(length>64*1024*1024)throw Error('提交超过 64 MiB');chunks.push(chunk);}
    const b=JSON.parse(Buffer.concat(chunks)),next=structuredClone(state);
    const by=b.by?.trim(),at=new Date().toISOString();
    if(!by)throw Error('请填写更改人');
    const conflict=()=>send(409,JSON.stringify({error:'已有其他人保存修改。请保留本地内容并刷新核对。'}));
    if(b.settings){
      if(b.revision!==state.revision)return conflict();
      if(b.order.length!==5||names.some(n=>!b.order.includes(n)))throw Error('页面顺序无效');
      next.pages=b.order.map(n=>next.pages.find(p=>p.name===n));next.endian=b.endian;
    }else{
      const p=next.pages.find(p=>p.name===b.page);
      if(!p||p.revision!==b.revision)return conflict();
      const ids=new Set();
      for(const [index,f] of b.fields.entries()){
        if(typeof f.id!=='string'||ids.has(f.id))throw Error('字段标识无效');ids.add(f.id);
        const old=p.fields.find(x=>x.id===f.id);
        const {history,by:previousBy,at:previousAt,...previous}=old??{};
        delete f.by;delete f.at;delete f.history;
        const changed=!old||JSON.stringify(f)!==JSON.stringify(previous)||p.fields[index]?.id!==f.id;
        f.history=history??(previousBy?[{by:previousBy,at:previousAt}]:[]);
        if(changed)f.history.push({by,at});
        Object.assign(f,changed?{by,at}:{by:previousBy,at:previousAt});
      }
      Object.assign(p,{fields:b.fields,by,at,revision:p.revision+1});
    }
    encode(next);Object.assign(next,{by,at,revision:next.revision+1});persist(next);
    send(200,JSON.stringify(next));
  }catch(e){send(400,JSON.stringify({error:e.message}));}
}).listen(Number(process.env.PORT||8080),'0.0.0.0');

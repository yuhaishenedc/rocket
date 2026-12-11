import {encode,types,numberOf} from './codec.mjs';
const $=id=>document.getElementById(id);
function el(tag,content='',cls=''){
  const node=document.createElement(tag);node.className=cls;
  if(content instanceof Node)node.append(content);else node.textContent=content;
  return node;
}
function box(...children){const n=el('div');n.append(...children);return n;}
function details(title,...children){
  const n=el('details');n.append(el('summary',title),...children);return n;
}
function button(title,action,cls=''){
  const n=el('button',title,cls);n.onclick=()=>Promise.resolve().then(action).catch(e=>alert(e.message));return n;
}
function input(label,value,set){
  const n=el('input');n.value=value??'';n.oninput=()=>set(n.value);
  const l=el('label',label);l.append(n);return l;
}
function select(label,options,value,set){
  const n=el('select');for(const [k,v] of options)n.add(new Option(v,k));
  n.value=value;n.onchange=()=>set(n.value);const l=el('label',label);l.append(n);return l;
}
const typeOptions=Object.keys(types).map(t=>[t,t]);
const read=async()=>{const r=await fetch('/api/project');if(!r.ok)throw Error('项目读取失败');return r.json();};
let state=await read(),current=state.pages[0].name,draft,dirty=false;
const dialog=$('dialog'),close=()=>dialog.close();
function modal(title,...nodes){dialog.replaceChildren(el('h2',title),...nodes,button('关闭',close));if(!dialog.open)dialog.showModal();}
function mark(){dirty=true;$('save').disabled=false;$('save').textContent='保存更改';}
function reset(){draft=structuredClone(state.pages.find(p=>p.name===current));dirty=false;render();}
function stamp(v){return v.by?v.by+' · '+new Date(v.at).toLocaleString('zh-CN',{hour12:false}):'尚无保存记录';}
function clean(){if(dirty){alert('请先保存当前页，或使用「撤销本页更改」。');return false;}return true;}
function alter(fn){fn();mark();render();}
function bind(label,obj,key){return input(label,obj[key],v=>{obj[key]=v;mark();});}
function dtype(obj){return select('数值类型',typeOptions,obj.type,v=>{obj.type=v;mark();});}
function shift(list,i,d){if(i+d>=0&&i+d<list.length)[list[i],list[i+d]]=[list[i+d],list[i]];}
function add(kind){
 const f={id:Array.from(crypto.getRandomValues(new Uint32Array(4))).join('-'),kind,name:'',unit:'',note:''};
 if(kind==='scalar')Object.assign(f,{type:'uint8',value:'0'});
 else Object.assign(f,{order:'row',columns:[column()],rows:[]});
 alter(()=>draft.fields.push(f));
 $('fields').lastChild.querySelector('input')?.focus();
}
const column=()=>({name:'',type:'float',unit:'',note:''});
function table(head,rows){
 const t=el('table'),tr=el('tr');head.forEach(h=>tr.append(el('th',h)));t.append(tr);
 for(const row of rows){const r=el('tr');row.forEach(v=>r.append(el('td',v)));t.append(r);}
 return el('div',t,'scroll');
}
function renderArray(f,card){
 const appendColumn=()=>alter(()=>{f.columns.push(column());f.rows.forEach(r=>r.push('0'));});
 card.append(select('导出排列',[['row','行优先'],['column','列优先']],f.order,v=>{f.order=v;mark();}),button('＋ 列',appendColumn));
 f.columns.forEach((c,i)=>card.append(box(input('第 '+(i+1)+' 列名称',c.name,v=>{c.name=v;mark();draw();}),dtype(c),details('列详情',bind('单位',c,'unit'),bind('列注释',c,'note'),button('移除列',()=>{
   if(f.columns.length===1)throw Error('请保留至少一列');
   if(confirm('移除本列及其数据？'))alter(()=>{f.columns.splice(i,1);f.rows.forEach(r=>r.splice(i,1));});
 })))));
 const grid=el('div');let first=0;
 function draw(){
   first=Math.min(first,Math.max(0,Math.floor((f.rows.length-1)/50)*50));
   const rows=f.rows.slice(first,first+50).map((r,j)=>[String(first+j+1),...r.map((v,c)=>input('',v,x=>{r[c]=x;mark();})),button('移除行',()=>{f.rows.splice(first+j,1);mark();draw();})]);
   grid.replaceChildren(el('h3','数据 · '+f.rows.length+' 行'),table(['行',...f.columns.map((c,i)=>c.name||'第 '+(i+1)+' 列'),''],rows));
   if(first>0)grid.append(button('上一页',()=>{first-=50;draw();}));
   if(first+50<f.rows.length)grid.append(button('下一页',()=>{first+=50;draw();}));
 }
 draw();card.append(grid,button('＋ 行',()=>{f.rows.push(f.columns.map(()=>'0'));first=Math.floor((f.rows.length-1)/50)*50;mark();draw();}),button('粘贴表格',()=>paste(f)));
}
function render(){
 $('tabs').replaceChildren(...state.pages.map(p=>button(p.name,async()=>{
   if(p.name===current||!clean())return;state=await read();current=p.name;reset();
 },p.name===current?'active':'')));
 $('title').textContent=current;$('audit').replaceChildren(details('页面详情',el('span',stamp(draft)+'　·　'+(state.endian==='big'?'大端':'小端'))));
 $('save').disabled=!dirty;$('save').textContent=dirty?'保存更改':'已保存';
 $('fields').replaceChildren();
 if(!draft.fields.length)$('fields').append(el('p','本页暂无字段。添加标量或数组，开始定义二进制布局。','empty'));
 draft.fields.forEach((f,i)=>{
   const card=el('article'),bar=el('div','','line');
   const tools=box(button('↑',()=>alter(()=>shift(draft.fields,i,-1))),button('↓',()=>alter(()=>shift(draft.fields,i,1))),button('删除',()=>{if(confirm('删除字段？'))alter(()=>draft.fields.splice(i,1));}));
   const prefix=String(i+1).padStart(2,'0')+'　';
   const title=el('strong');
   const updateTitle=()=>{title.textContent=prefix+(f.name.trim()||(f.kind==='scalar'?'未命名标量':'未命名数组'));};
   updateTitle();
   bar.append(title,tools);
   card.append(bar,input('字段名称',f.name,v=>{f.name=v;updateTitle();mark();}));
   if(f.kind==='scalar')card.append(dtype(f),bind('数值',f,'value'));else renderArray(f,card);
   const records=f.history??(f.by?[f]:[]);
   const history=el('ul');
   for(const record of records.slice().reverse())history.append(el('li',stamp(record)));
   card.append(details('字段详情',bind('单位',f,'unit'),bind('字段注释',f,'note'),el('h3','更改记录'),records.length?history:el('small','尚无保存记录')));
   $('fields').append(card);
 });
}
function paste(f){
 const area=el('textarea');area.placeholder='在这里粘贴数据，每行一条记录';
 let sep='tab',mode='append',rows=[];
 const preview=el('div'),err=el('p','','error');
 const apply=button('应用数据',()=>{alter(()=>{f.rows=mode==='append'?f.rows.concat(rows):rows;});close();},'primary');
 function parse(){
   rows=[];err.textContent='';apply.disabled=true;
   const text=area.value.replace(/\r\n?/g,'\n').replace(/\n+$/,'');if(!text){preview.replaceChildren();return;}
   rows=text.split('\n').map(line=>sep==='space'?line.trim().split(/\s+/):line.split(sep==='tab'?'\t':',').map(s=>s.trim()));
   let issue='';
   for(const [i,r] of rows.entries()){
     if(r.length!==f.columns.length){issue='第 '+(i+1)+' 行有 '+r.length+' 列，应为 '+f.columns.length+' 列';break;}
     for(const [c,v] of r.entries()){try{numberOf(v,f.columns[c].type);}catch(e){issue='第 '+(i+1)+' 行第 '+(c+1)+' 列：'+e.message;break;}}
     if(issue)break;
   }
   preview.replaceChildren(el('strong','共 '+rows.length+' 行 · 预览前 '+Math.min(10,rows.length)+' 行'),table(f.columns.map(c=>c.name),rows.slice(0,10)));
   err.textContent=issue;apply.disabled=!!issue;
 }
 area.oninput=parse;parse();
 modal('粘贴数组数据',select('分隔符',[['tab','制表符（Word / Excel）'],['comma','逗号'],['space','连续空白']],sep,v=>{sep=v;parse();}),select('写入方式',[['append','追加行'],['replace','替换整表']],mode,v=>{mode=v;}),area,preview,err,apply);area.focus();
}
async function save(payload){
 const by=prompt('请输入本次更改人姓名');if(!by?.trim())return;
 const r=await fetch('/api/save',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({...payload,by})});
 const data=await r.json();if(!r.ok)throw Error(data.error);state=data;close();reset();
}
function settings(){
 if(!clean())return;
 let endian=state.endian;const order=state.pages.map(p=>p.name),list=el('div');
 function draw(){list.replaceChildren(...order.map((n,i)=>box(el('strong',n),button('↑',()=>{shift(order,i,-1);draw();}),button('↓',()=>{shift(order,i,1);draw();}))));}
 draw();modal('项目设置',select('全局字节序',[['little','小端'],['big','大端']],endian,v=>endian=v),el('h3','页面写入顺序'),list,button('保存设置',()=>save({settings:true,endian,order,revision:state.revision}),'primary'));
}
function download(name,parts){
 const a=el('a'),url=URL.createObjectURL(new Blob(parts));a.href=url;a.download=name;a.click();setTimeout(()=>URL.revokeObjectURL(url),2000);
}
async function exportsView(){
 if(!clean())return;const snapshot=await read();const {parts,layout}=encode(snapshot);
 modal('导出项目',el('p','版本 '+snapshot.revision+'　·　'+(snapshot.endian==='big'?'大端':'小端')+'　·　'+parts.reduce((s,v)=>s+v.length,0)+' 字节'),
 table(['页面','字段','偏移（字节）','长度（字节）'],layout.map(v=>[v.page,v.name,String(v.start),String(v.size)])),
 button('下载 data.bin',()=>download('data.bin',parts),'primary'),button('下载 project.yaml',()=>download('project.yaml',[JSON.stringify(snapshot,null,2)+'\n'])));
}
$('save').onclick=()=>save({page:current,revision:draft.revision,fields:draft.fields}).catch(e=>alert(e.message));
$('settings').onclick=settings;$('export').onclick=()=>exportsView().catch(e=>alert(e.message));
$('scalar').onclick=()=>add('scalar');$('array').onclick=()=>add('array');
$('page-actions').prepend(button('撤销更改',async()=>{if(!dirty||confirm('放弃本页未保存的更改？')){state=await read();reset();}}));
window.addEventListener('beforeunload',e=>{if(dirty){e.preventDefault();e.returnValue='';}});
reset();

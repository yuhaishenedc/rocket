export const types = {
  uint8: ['setUint8',1], int8: ['setInt8',1], uint16: ['setUint16',2], int16: ['setInt16',2],
  uint32: ['setUint32',4], int32: ['setInt32',4], float: ['setFloat32',4], double: ['setFloat64',8]
};
export function numberOf(value,type) {
  const s=String(value).trim();
  if (!Object.hasOwn(types,type)) throw Error('未知类型');
  const x=Number(s);
  if (!/^[+-]?(?:\d+\.?\d*|\.\d+)(?:e[+-]?\d+)?$/i.test(s)||!Number.isFinite(x)) throw Error('请输入有限数值');
  if (type==='float' && !Number.isFinite(Math.fround(x))) throw Error('超出 float 范围');
  if (type.includes('int')) {
    const bits=types[type][1]*8, signed=type.startsWith('int');
    const max=2**(bits-Number(signed));
    if (!/^[+-]?\d+$/.test(s)||x<(signed?-max:0)||x>=max) throw Error('需要 '+type+' 范围内的整数');
  }
  return x;
}
export function encode(project) {
  if (!['big','little'].includes(project.endian)) throw Error('字节序无效');
  const little=project.endian==='little', parts=[], layout=[];
  let offset=0;
  for (const page of project.pages) for (const f of page.fields) {
    const start=offset;
    const scalar=f.kind==='scalar';
    if (!f.name?.trim()) throw Error('请填写字段名称');
    if (!scalar && (f.kind!=='array'||!['row','column'].includes(f.order)||!f.columns.length||f.columns.some(c=>!c.name.trim()||!Object.hasOwn(types,c.type)))) throw Error(f.name+'：请检查列名、类型和排列方式');
    const width=t=>types[t][1];
    const size=scalar?width(f.type):4+f.rows.length*f.columns.reduce((n,c)=>n+width(c.type),0);
    const bytes=new Uint8Array(size), view=new DataView(bytes.buffer);
    let pos=0;
    function put(t,v,loc) {
      try { view[types[t][0]](pos,numberOf(v,t),little); pos+=width(t); }
      catch(e){throw Error(page.name+' / '+f.name+' '+loc+'：'+e.message);}
    }
    if (scalar) put(f.type,f.value,'');
    else {
      put('uint32',f.rows.length,'行数');
      f.rows.forEach((r,i)=>{if(r.length!==f.columns.length) throw Error(f.name+' 第 '+(i+1)+' 行列数不符');});
      const cell=(r,c)=>put(f.columns[c].type,f.rows[r][c],'第 '+(r+1)+' 行第 '+(c+1)+' 列');
      if(f.order==='row') f.rows.forEach((row,r)=>row.forEach((_,c)=>cell(r,c)));
      else f.columns.forEach((_,c)=>f.rows.forEach((_,r)=>cell(r,c)));
    }
    parts.push(bytes); offset+=size; layout.push({page:page.name,name:f.name,start,size});
  }
  return {parts,layout};
}

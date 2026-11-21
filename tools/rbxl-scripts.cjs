// rbxl-scripts.cjs — READ-ONLY extractor for binary Roblox place files (.rbxl): lists every script with
// SHA-256, and optionally writes sources to an output folder. Validated 2026-11-20 on ASCENSION's Sprint 5D
// backup (28/28 == snapshot). Usage: node tools/rbxl-scripts.cjs <file.rbxl> [outDir]
const fs=require("fs"),zlib=require("zlib"),crypto=require("crypto"),path=require("path");
const buf=fs.readFileSync(process.argv[2]);
if(buf.toString("latin1",0,8)!=="<roblox!")throw new Error("not a binary rbxl");
function lz4(src,outLen){const out=Buffer.alloc(outLen);let s=0,d=0;while(s<src.length){const tok=src[s++];let lit=tok>>4;if(lit===15){let b;do{b=src[s++];lit+=b}while(b===255)}src.copy(out,d,s,s+lit);s+=lit;d+=lit;if(s>=src.length)break;const off=src.readUInt16LE(s);s+=2;let ml=tok&15;if(ml===15){let b;do{b=src[s++];ml+=b}while(b===255)}ml+=4;for(let i=0;i<ml;i++){out[d]=out[d-off];d++}}return out}
function deint(b,o,n){const r=[];for(let i=0;i<n;i++){const x=((b[o+i]<<24)|(b[o+n+i]<<16)|(b[o+2*n+i]<<8)|b[o+3*n+i])>>>0;r.push((x>>>1)^-(x&1))}return r}
function refs(b,o,n){const r=deint(b,o,n);for(let i=1;i<n;i++)r[i]+=r[i-1];return r}
let p=32;const classes={},inst={},props={};let prnt=null;
while(p<buf.length){const name=buf.toString("latin1",p,p+4);const cl=buf.readUInt32LE(p+4),ul=buf.readUInt32LE(p+8);p+=16;let data;
 if(cl===0){data=buf.subarray(p,p+ul);p+=ul}else{const c=buf.subarray(p,p+cl);p+=cl;data=(c[0]===0x28&&c[1]===0xb5&&c[2]===0x2f&&c[3]===0xfd)?zlib.zstdDecompressSync(c):lz4(c,ul)}
 if(name==="INST"){const id=data.readUInt32LE(0),nl=data.readUInt32LE(4),cn=data.toString("utf8",8,8+nl);let q=8+nl+1;const n=data.readUInt32LE(q);q+=4;const rs=refs(data,q,n);classes[id]={cn,rs};for(const r of rs)inst[r]={cls:cn,props:{}}}
 else if(name==="PROP"){const id=data.readUInt32LE(0),nl=data.readUInt32LE(4),pn=data.toString("utf8",8,8+nl);let q=8+nl;const t=data[q++];const c=classes[id];
  if(t===1&&(pn==="Name"||pn==="Source")){for(const r of c.rs){const l=data.readUInt32LE(q);q+=4;inst[r].props[pn]=data.subarray(q,q+l);q+=l}}
  else if(t===2&&(pn==="Enabled"||pn==="Disabled")){c.rs.forEach((r,i)=>inst[r].props[pn]=!!data[q+i])}}
 else if(name==="PRNT"){const n=data.readUInt32LE(1);const ch=refs(data,5,n),pa=refs(data,5+4*n,n);prnt={};ch.forEach((c,i)=>prnt[c]=pa[i])}
 else if(name==="END\0")break}
const SC=new Set(["Script","LocalScript","ModuleScript"]);
function full(r){const parts=[];let x=r;while(x!==undefined&&x!==-1&&inst[x]){parts.unshift(inst[x].props.Name?inst[x].props.Name.toString("utf8"):"?");x=prnt[x]}return parts.join(".")}
const out=[];let tot=0;const counts={};for(const r in inst){counts[inst[r].cls]=(counts[inst[r].cls]||0)+1}
for(const r in inst){const it=inst[r];if(!SC.has(it.cls))continue;const src=it.props.Source||Buffer.alloc(0);tot+=src.length;
 const en=it.cls==="ModuleScript"?"":String(it.props.Enabled!==undefined?it.props.Enabled:!it.props.Disabled);
 out.push({path:full(+r),cls:it.cls,en,bytes:src.length,sha:crypto.createHash("sha256").update(src).digest("hex"),src})}
out.sort((a,b)=>a.path<b.path?-1:1);
const remotes=["RemoteEvent","RemoteFunction","UnreliableRemoteEvent"].reduce((s,k)=>s+(counts[k]||0),0);
console.log(`file sha256=${crypto.createHash("sha256").update(buf).digest("hex")} bytes=${buf.length} instances=${Object.keys(inst).length} scripts=${out.length} scriptBytes=${tot} remotes=${remotes}`);
for(const s of out)console.log(`${s.sha}  ${s.bytes}  ${s.cls}  ${s.en}  ${s.path}`);
if(process.argv[3]){for(const s of out){const f=path.join(process.argv[3],s.path.replace(/\./g,"/")+".luau");fs.mkdirSync(path.dirname(f),{recursive:true});fs.writeFileSync(f,s.src)}}

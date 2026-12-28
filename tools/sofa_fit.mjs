// Run from project root with node tools/sofa_fit.mjs <path/to/three> <path/to/ac92f6e.glb> [--check].
// CC BY 4.0 Modern Sofa by 3dimentionalben. See CREDITS.md. Objaverse archive
// glbs/000-033/ac92f6e97eaa43c4ad6cb8f7c65ac43f.glb (not shipped separately).
import {readFile,writeFile} from 'node:fs/promises';
import {pathToFileURL} from 'node:url';
import {resolve} from 'node:path';
import assert from 'node:assert/strict';
const pkg=pathToFileURL(resolve(process.argv[2])+'/');
const T=await import(new URL('build/three.module.js',pkg));
const {GLTFExporter}=await import(new URL('examples/jsm/exporters/GLTFExporter.js',pkg));
const {mergeGeometries}=await import(new URL('examples/jsm/utils/BufferGeometryUtils.js',pkg));
globalThis.FileReader=class { async readAsArrayBuffer(b){this.result=await b.arrayBuffer();this.onloadend();} };
const b=await readFile(process.argv[3]),h=20+b.readUInt32LE(12);
const g=JSON.parse(b.toString('utf8',20,h)),buf=b.subarray(h+8);
assert(g.asset.extras.source.endsWith('ac92f6e97eaa43c4ad6cb8f7c65ac43f'));
assert(g.asset.extras.license.startsWith('CC-BY-4.0'));
const scene=new T.Scene(),parts=[],names=['Pillows','Plinth','Arms','Shell','Frame','Seats'];
const out=new URL('../assets/upholstery/',import.meta.url);
const check=process.argv.includes('--check');
async function save(file,data){
 const path=new URL(file,out);
 if(check)assert((await readFile(path)).equals(data),'Generated asset changed: '+file);
 else await writeFile(path,data);
}
function attr(i){
 const a=g.accessors[i],v=g.bufferViews[a.bufferView];
 const C={5126:Float32Array,5125:Uint32Array,5123:Uint16Array}[a.componentType];
 const d={VEC2:2,VEC3:3,SCALAR:1}[a.type];
 assert(!v.byteStride||v.byteStride===d*C.BYTES_PER_ELEMENT);
 return new T.BufferAttribute(new C(buf.buffer,buf.byteOffset+(v.byteOffset||0)+(a.byteOffset||0),a.count*d),d);
}
function add(name,geo){
 const mesh=new T.Mesh(geo,new T.MeshStandardMaterial());
 mesh.name=name;scene.add(mesh);return geo;
}
// Separate the six cushions using their welded positions, keeping UV seams
// coincident. Lay the two end cushions back against the arms under gravity.
function settle(geo){
 const pos=geo.attributes.position,norm=geo.attributes.normal,index=geo.index.array;
 const shades=[];
 const parent=Array.from({length:pos.count},(_,i)=>i),vertices=new Map();
 function root(i){while(i!==parent[i]){parent[i]=parent[parent[i]];i=parent[i]}return i;}
 for(let k=0;k<index.length;k+=3){
   const a=root(index[k]);parent[root(index[k+1])]=a;parent[root(index[k+2])]=a;
 }
 for(let i=0;i<pos.count;i++){
   const key=pos.array.slice(3*i,3*i+3).join(',');
   if(vertices.has(key))parent[root(i)]=root(vertices.get(key));else vertices.set(key,i);
 }
 const limits=new Map();
 for(let i=0;i<pos.count;i++){
   const k=root(i);
   if(!limits.has(k))limits.set(k,new T.Box3());
   limits.get(k).expandByPoint(new T.Vector3().fromBufferAttribute(pos,i));
 }
 assert(limits.size===6,'Unexpected pillow layout');
 for(let i=0;i<pos.count;i++){
   const box=limits.get(root(i));
   const x=pos.getX(i),y=pos.getY(i),z=pos.getZ(i),side=Math.sign(x);
   if(box.max.z<.1){
     const slope=box.max.x<-.13?.135:.031;
     shades.push(...(box.max.x<-.13?[.84,.79,.72]:box.max.x<.075?[.53,.64,.70]:[.68,.70,.68]));
     pos.setXYZ(i,x,y-(box.max.x<-.13?.023:.011),z-(y-.56)*slope);
     norm.setY(i,norm.getY(i)+norm.getZ(i)*slope);
     continue;
   }
   shades.push(...(side===-1?[.37,.52,.54]:[.53,.42,.33]));
   const r=(side===-1?.30:.18)*side,cs=Math.cos(r),sn=Math.sin(r);
   const dx=(x-.52*side)*1.5,dy=(y-.545)*.94;
   pos.setXYZ(i,side*.506+cs*dx+sn*dy,.498+cs*dy-sn*dx,z);
   const nx=norm.getX(i)/1.5,ny=norm.getY(i)/.94;
   norm.setXYZ(i,cs*nx+sn*ny,cs*ny-sn*nx,norm.getZ(i));
 }
 geo.normalizeNormals();geo.setAttribute('color',new T.Float32BufferAttribute(shades,3));
}
for(const [i,m] of g.meshes.entries()){
 const p=m.primitives[0],a=p.attributes,geo=new T.BufferGeometry();
 geo.setIndex(attr(p.indices));geo.setAttribute('position',attr(a.POSITION));
 geo.setAttribute('normal',attr(a.NORMAL));geo.setAttribute('uv',attr(a.TEXCOORD_0));
 geo.scale(.784,1.244,.825);geo.translate(0,.375,0);
 if(i===0)settle(geo);
 parts.push(add(names[i],geo));
 // Preserve the UDIM occlusion atlas, discard emissive and decorative maps.
 const occ=g.materials[p.material].occlusionTexture.index;
 const image=g.images[g.textures[occ].source],v=g.bufferViews[image.bufferView];
 assert(image.mimeType==='image/png');
 await save(names[i]+'_occlusion.png',buf.subarray(v.byteOffset,v.byteOffset+v.byteLength));
}
const {sin,cos,exp,max,min,PI}=Math;
const W=92,H=192;
const profile=[];
for(let i=0;i<=W;i++){
 const u=i/W;
 const c=[];
 for(let j=0;j<=H;j++){
   const v=j/H;
   // Mantle centreline over the headrest and seat. The first 60 rows
   // hang down the rear of the couch, leaving the top seam exposed.
   const t=(j-60)/(H-60);
   const x=-.001+.368*u + .015*sin(4*v+u)+.026*v;
   const z=-.332 + max(t,0)*(.56+.051*(u-.5)+.016*sin(4*u))-.004*cos(u*12.2)*max(t,0)**3;
   c.push({x,z,h:0});
 }
 profile.push(c);
}
// Sample triangles via a small regular heightfield. Tension across adjacent
// samples carries the woven cloth across the deep gaps behind each cushion.
const N=235,mask=new Float32Array(N*N);
const ix=x=>(x+.05)*(N-1)/.54,iz=z=>(z+.35)*(N-1)/.6;
for(const geo of parts){
 const p=geo.attributes.position,k=geo.index.array;
 const point=j=>[ix(p.getX(j)),iz(p.getZ(j)),p.getY(j)];
 for(let i=0;i<k.length;i+=3){
  const [a,b,ah]=point(k[i]),[c,d,ch]=point(k[i+1]),[e,f,eh]=point(k[i+2]);
  const det=(a-e)*(d-f)-(b-f)*(c-e);if(Math.abs(det)<1e-7)continue;
  for(let z=max(0,Math.ceil(min(b,d,f)));z<=min(N-1,max(b,d,f));z++)
  for(let x=max(0,Math.ceil(min(a,c,e)));x<=min(N-1,max(a,c,e));x++){
   const u=((x-e)*(d-f)-(z-f)*(c-e))/det,v=((a-e)*(z-f)-(b-f)*(x-e))/det;
   if(u<0||v<0||u+v>1)continue;
   mask[z*N+x]=max(mask[z*N+x],ah*u+ch*v+eh*(1-u-v));
  }
 }
}
for(let i=0;i<=W;i++)for(let j=60;j<=H;j++){
 const p=profile[i][j],a=Math.round(ix(p.x)),b=Math.round(iz(p.z));
 let h=.403;
 for(let u=-1;u<=1;u++)for(let v=-1;v<=1;v++)h=max(h,mask[(b+v)*N+a+u]);
 p.h=p.lo=max(h,j<=65?.578:0);
}
for(let k=0;k<300;k++)for(let i=0;i<=W;i++)for(let j=61;j<H;j++){
 const p=profile[i][j],e=profile[max(i-1,0)][j],w=profile[min(i+1,W)][j];
 p.h=max(p.lo,.31*(profile[i][j-1].h+profile[i][j+1].h)+.19*(e.h+w.h)-.000016);
}
const verts=[],uv=[],tri=[],tufts=[];
for(let i=0;i<=W;i++){
 const u=i/W;
 let arc=0,last;
 for(let j=0;j<=H;j++){
  const {x,z,h}=profile[i][j],v=j/H,t=1-j/60;
  const phase=u+.021*sin(v*7+5*u)+.032*sin(3*u+7*v)+.028*sin(u*11+4*v);
  const fold=(.008*(1+sin(29*phase+1.3))+.006*(1+sin(51*phase+1+v*4))+.0026*(1+cos(109*phase-v*4)))*(.81+.17*sin(u*15-7*v));
  const lip=.0028*(exp(-u*125)+exp(-(1-u)*125)+exp(-v*130));
  let pt;
  if(j<60)pt=new T.Vector3(x,.578-t*(.32+.068*sin(u*3.6+.5)+.012*cos(u*13.8)),z-lip-fold*(.37+t)-.017*t*t);
  else pt=new T.Vector3(x,h+.0038+lip+fold*(.21+.39*sin(v*5.4-.68)**2)*(1-.73*v**8),z);
  if(j>=55 && j<64){
   const d=(j-55)/9;
   pt.y+=.007*sin(PI*d);
  }
  if(last)arc+=pt.distanceTo(last);last=pt;
  verts.push(...pt.toArray());uv.push(.41*u,arc);
  if(j===0&&i%2===0){
    const length=.028+.012*(1+sin(28*i));
    const mid=pt.clone().add(new T.Vector3(.001,-.009,-.002));
    for(let l=-1;l<=1;l++){
      const tip=pt.clone().add(new T.Vector3(.006*sin(i*.55)+.003*l,-length+.002*cos(l*4),.004*sin(i*9+l)));
      const curve=new T.CatmullRomCurve3([pt.clone().add(new T.Vector3(.0018*l,.003,0)),mid,tip]);
      tufts.push(new T.TubeGeometry(curve,5,.00095,4));
    }
  }
  const q=i*(H+1)+j;
  if(i&&j)tri.push(q-H-2,q-H-1,q,q-H-2,q,q-1);
 }
}
const geo=new T.BufferGeometry();
geo.setAttribute('position',new T.Float32BufferAttribute(verts,3));
geo.setAttribute('uv',new T.Float32BufferAttribute(uv,2));geo.setIndex(tri);geo.computeVertexNormals();
add('Throw',geo);add('Fringe',mergeGeometries(tufts));
scene.userData={...g.asset.extras,changes:'Adjusted scale, new fabric finishes, blanket and fringe'};
let triangles=0;
for(const m of scene.children){
 const geo=m.geometry;
 for(const a of Object.values(geo.attributes))assert(a.array.every(Number.isFinite),m.name+' has invalid vertices');
 assert(geo.index.array.every(i=>i<geo.attributes.position.count),m.name+' has invalid indices');
 triangles+=geo.index.count/3;
}
const extents=new T.Box3().setFromObject(scene);
assert(Math.abs(extents.min.y)<.002&&extents.max.y<.799);
assert(extents.min.x>-.786&&extents.max.x<.786&&extents.max.z<.33&&extents.min.z>-.42);
const data=await new GLTFExporter().parseAsync(scene,{binary:true});
await save('loveseat.glb',Buffer.from(data));
console.log(check?'Verified':'Generated',triangles,'triangles',extents);

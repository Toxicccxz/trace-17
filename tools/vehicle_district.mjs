// Original artist files and changes documented in CREDITS.md.
// Node 22 + three 0.180.0 + meshoptimizer 0.24.0. Run in project root:
// node tools/vehicle_district.mjs <three folder> <meshoptimizer folder> <source folder> [--check]
// Source GLBs (not game files) under https://huggingface.co/datasets/allenai/objaverse/resolve/main/glbs/
// crown.glb 000-004/219e25d6174745ae8d9c37f53aafea03.glb    8sianDude, CC BY 4.0
// test.glb  000-059/4310272e1561423788e7d569ae5a0fd8.glb    sheepfilms, CC BY 4.0
import {readFile,writeFile,mkdir} from 'node:fs/promises';
import {resolve} from 'node:path';
import {pathToFileURL} from 'node:url';
import {createRequire} from 'node:module';
import assert from 'node:assert/strict';
const pkg=pathToFileURL(resolve(process.argv[2])+'/');
const T=await import(new URL('build/three.module.js',pkg));
const addons=p=>import(new URL('examples/jsm/'+p+'.js',pkg));
const {GLTFExporter}=await addons('exporters/GLTFExporter');
const {FontLoader}=await addons('loaders/FontLoader');
const {TextGeometry}=await addons('geometries/TextGeometry');
const {RoundedBoxGeometry}=await addons('geometries/RoundedBoxGeometry');
const {mergeGeometries}=await addons('utils/BufferGeometryUtils');
const font=new FontLoader().parse(JSON.parse(await readFile(new URL('examples/fonts/helvetiker_regular.typeface.json',pkg))));
const {MeshoptSimplifier}=createRequire(import.meta.url)(resolve(process.argv[3]));
await MeshoptSimplifier.ready;
globalThis.FileReader=class{async readAsArrayBuffer(blob){this.result=await blob.arrayBuffer();this.onloadend();}};
const out=new URL('../assets/district_cars/',import.meta.url);
await mkdir(out,{recursive:true});
const checking=process.argv.includes('--check');
async function save(name,data) {
  const path=new URL(name,out);
  if(checking) assert((await readFile(path)).equals(Buffer.from(data)),name+' is different');
  else await writeFile(path,data);
}
function parse(raw){
 const h=raw.readUInt32LE(12)+20;
 return {g:JSON.parse(raw.toString('utf8',20,h)),bin:raw.subarray(h+8)};
}
async function load(name,id) {
 const {g,bin}=parse(await readFile(resolve(process.argv[4],name+'.glb')));
 assert(g.asset.extras.license.startsWith('CC-BY-4.0')&&g.asset.extras.source.endsWith(id));
 function attribute(index){
  const a=g.accessors[index],v=g.bufferViews[a.bufferView],size={SCALAR:1,VEC2:2,VEC3:3,VEC4:4}[a.type];
  const Type={5126:Float32Array,5125:Uint32Array,5123:Uint16Array}[a.componentType];
  assert(!v.byteStride||v.byteStride===size*Type.BYTES_PER_ELEMENT);
  return new T.BufferAttribute(new Type(bin.buffer,bin.byteOffset+(v.byteOffset||0)+(a.byteOffset||0),a.count*size),size);
 }
 const meshes=g.meshes.map(m=>{
   const geo=new T.BufferGeometry(),p=m.primitives[0],a=p.attributes;
   geo.setAttribute('position',attribute(a.POSITION)).setAttribute('normal',attribute(a.NORMAL))
      .setAttribute('uv',attribute(a.TEXCOORD_0)).setIndex(attribute(p.indices));
   if(a.TANGENT!==undefined)geo.setAttribute('tangent',attribute(a.TANGENT));
   return geo;
 });
 const images=g.images.map(img=>{const b=g.bufferViews[img.bufferView];return bin.subarray(b.byteOffset,b.byteOffset+b.byteLength);});
 return {meshes,images,source:g};
}
function add(scene,geo,key,color=0xffffff,roughness=.42,metalness=.05) {
 const part=new T.Mesh(geo,new T.MeshStandardMaterial({name:key,color,roughness,metalness}));
 part.name=key;scene.add(part);
}
function plate(scene,x,y,number,alternate=false){
 const frame=new RoundedBoxGeometry(.02,.177,.34,2,.008).translate(x,y,0);
 const face=new RoundedBoxGeometry(.009,.149,.305,2,.004).translate(x-.012,y,0);
 function letters(text,yy,height,width) {
   const g=new TextGeometry(text,{font,size:height,depth:.0016,bevelEnabled:false,curveSegments:3});
   g.center();g.computeBoundingBox();g.scale(width/(g.boundingBox.max.x-g.boundingBox.min.x),1,1);
   return g.rotateY(-Math.PI/2).translate(x-.0175,y+yy,0);
 }
 const studs=[-.112,.112].map(z=>new T.CylinderGeometry(.005,.005,.003,10).rotateZ(Math.PI/2).translate(x-.0175,y+.055,z).toNonIndexed());
 add(scene,mergeGeometries([frame,letters(number,-.012,.065,.247),letters('O H I O',.051,.015,.09),...studs]),alternate?'AlternatePlate':'BlueEnamel',0x1f2d39,.38,.17);
 if(alternate)return;
 add(scene,face,'PlateEnamel',0xd4d4c6,.35,.11);
}
async function publish(name,scene,source,images,map) {
 const bounds=new T.Box3().setFromObject(scene);
 console.log(name,bounds,scene.children.reduce((n,c)=>n+(c.geometry.index?.count??c.geometry.attributes.position.count)/3,0),'faces');
 assert(Math.abs(bounds.min.y)<.012 && bounds.max.y<2.3 && bounds.max.x<2.9 && bounds.min.x> -2.9 && bounds.max.z<1.14 && bounds.min.z> -1.14);
 const {g,bin}=parse(Buffer.from(await new GLTFExporter().parseAsync(scene,{binary:true})));
 g.asset.extras=source.asset.extras;
 g.buffers[0].uri=name+'.bin';g.textures=[];g.images=[];
 const indices=new Map();
 for(let i=0;i<g.materials.length;i++){
  const key=g.materials[i].name;
  if(!(key in map))continue;
  const mat=structuredClone(source.materials[map[key]]);
  mat.name=key;mat.doubleSided=true;
  const p=mat.pbrMetallicRoughness;
  for(const ref of [p.baseColorTexture,p.metallicRoughnessTexture,mat.normalTexture,mat.occlusionTexture]){
   if(!ref)continue;
   const ix=source.textures[ref.index].source;
   if(!indices.has(ix)){
    const file=name+'_'+ix+'.png';await save(file,images[ix]);
    const sourceIndex=g.images.push({uri:file})-1;
    indices.set(ix,g.textures.push({source:sourceIndex})-1);
   }
   ref.index=indices.get(ix);
  }
  g.materials[i]=mat;
 }
 await save(name+'.bin',bin);
 await save(name+'.gltf',JSON.stringify(g,null,2)+'\n');
}
async function sheriff(){
 const {meshes,images,source}=await load('crown','219e25d6174745ae8d9c37f53aafea03');
 const scene=new T.Group();
 const swap=new T.Matrix4().set(0,-1,0,-.30, 0,0,1,.901, -1,0,0,0, 0,0,0,1);
 const materials={CountyPaint:0,Upholstery:1,Lenses:3,Laminated:4,Underbody:5,RunningGear:6,Emergency:7};
 for (const [key,i] of Object.entries(materials)) {
   const geo=meshes[i].applyMatrix4(swap).scale(.83,.83,.83);
   add(scene,geo,key);
 }
 plate(scene,-2.605,.795,'M 1748');
 await publish('cruiser',scene,source,images,materials);
}
// Conduct fairing on the shared geometric surface, including across scan atlas
// seams. Preserve UVs, pin open edges softly, and bound displacement in metres.
function fair(geo) {
 const p=geo.attributes.position,ids=geo.index.array,n=geo.attributes.normal;
 const points=[],remap=[],first=[],lookup=new Map();
 for(let i=0;i<p.count;i++){
  const x=p.getX(i),y=p.getY(i),z=p.getZ(i);
  const key=Math.round(x*1e4)*1e10+Math.round(y*1e4)*1e5+Math.round(z*1e4);
  let k=lookup.get(key);
  if(k===undefined){k=first.length;lookup.set(key,k);points.push(x,y,z);first.push(i);}
  remap.push(k);
 }
 const adj=first.map(()=>new Set()),faces=[];
 for(let f=0;f<ids.length;f+=3){
  let a=remap[ids[f]],b=remap[ids[f+1]],c=remap[ids[f+2]];
  adj[a].add(b).add(c);adj[b].add(c).add(a);adj[c].add(a).add(b);faces.push(a,b,c);
 }
 const around=adj.map(s=>[...s]);
 function smooth(src,steps,amount,maxStep) {
  let a=Float32Array.from(src),b=a.slice();
  for(let run=0;run<steps;run++){
   for(let i=0;i<first.length;i++){
    const ring=around[i],k=i*3;
    if(!ring.length)continue;
    let X=0,Y=0,Z=0,weight=0;
    for(let j of ring){
     const h=j*3;
     const w=1/(.019+Math.hypot(points[h]-points[k],points[h+1]-points[k+1],points[h+2]-points[k+2]));
     X+=a[h]*w;Y+=a[h+1]*w;Z+=a[h+2]*w;weight+=w;
    }
    let x=(a[k]*(1-amount)+amount*X/weight)-src[k];
    let y=(a[k+1]*(1-amount)+amount*Y/weight)-src[k+1];
    let z=(a[k+2]*(1-amount)+amount*Z/weight)-src[k+2];
    const m=Math.min(1,maxStep/Math.max(1e-8,Math.hypot(x,y,z)));
    b[k]=src[k]+x*m;b[k+1]=src[k+1]+y*m;b[k+2]=src[k+2]+z*m;
   }
   [a,b]=[b,a];
  }
  return a;
 }
 const fitted=smooth(points,11,.47,.023);
 const body=new T.BufferGeometry();
 body.setAttribute('position',new T.BufferAttribute(fitted,3));body.setIndex(faces);body.computeVertexNormals();
 const normals=smooth(body.attributes.normal.array,11,.61,2);
 for(let i=0;i<p.count;i++){
  const j=remap[i]*3;
  p.setXYZ(i,fitted[j],Math.max(-.005,fitted[j+1]-.004),fitted[j+2]);
  if(Math.hypot(normals[j],normals[j+1],normals[j+2])>1e-4)n.setXYZ(i,normals[j],normals[j+1],normals[j+2]);
  else n.setXYZ(i,0,1,0);
 }
 // Keep the contact flat but remove the little asphalt skirts still
 // glued to the four scanned tires at the bottom of the capture.
 for(let i=0;i<p.count;i++){
   const x=p.getX(i),y=p.getY(i),z=p.getZ(i);
   if(y>.172)continue;
   const cx=x>0?1.393:-1.376;
   const dx=x-cx,dz=Math.abs(z)-.794;
   if(Math.abs(dx)>.47)continue;
   const half=Math.sqrt(Math.max(.014,.329*.329-(y-.307)**2));
   p.setX(i,cx+Math.sign(dx)*Math.min(Math.abs(dx),half));
   p.setZ(i,Math.sign(z)*(.794+Math.max(-.117,Math.min(.117,dz))));
 }
 geo.normalizeNormals();
}
// Original capture uses independent corners on all million triangles.
// Weld by position + atlas coordinate, keeping genuine texture seams.
// Discard reconstruction of the street around the tires, align axle line,
// and keep the original photographic color map and normals.
async function scan(){
 const {meshes,images,source}=await load('test','4310272e1561423788e7d569ae5a0fd8');
 const positions=[],normals=[],uv=[],idx=[],weld=new Map();
 for(const geo of meshes){
  const p=geo.attributes.position,n=geo.attributes.normal,t=geo.attributes.uv;
  for(let f=0;f<geo.index.count;f+=3){
   let keep=true;
   for(let j=0;j<3;++j) {
    const i=geo.index.getX(f+j);
    const y=p.getY(i),x=p.getX(i)-8.09+.032*(y-16),z=p.getZ(i);
    if(z<1.02 && (Math.abs(x)>6.1||Math.abs(x)<3.54||Math.min(Math.abs(y-6.73),Math.abs(y-25.4))>1.45+z*.61))keep=false;
    const key=Math.round(p.getX(i)*6000)+','+Math.round(y*6000)+','+Math.round(z*6000)+','+Math.round(t.getX(i)*30000)+','+Math.round(t.getY(i)*30000);
    let a=weld.get(key);
    if(a===undefined){
      a=positions.length/3;weld.set(key,a);
      positions.push((y-16.02)*.148,Math.max(-.005,(z-.24)*.148),x*.148);
      normals.push(n.getY(i),n.getZ(i),n.getX(i));
      uv.push(t.getX(i),t.getY(i));
    }
    idx.push(a);
   }
   if(!keep)idx.length-=3;
  }
 }
 weld.clear();
 const [indices,error]=MeshoptSimplifier.simplifyWithAttributes(Uint32Array.from(idx),Float32Array.from(positions),3,
  Float32Array.from(uv),2,[.018,.018],null,3*95000,.0046,['Prune']);
 const [remap,vertices]=MeshoptSimplifier.compactMesh(indices);
 const geo=new T.BufferGeometry();
 for(const [key,arr,k] of [['position',positions,3],['normal',normals,3],['uv',uv,2]]){
   const data=new Float32Array(vertices*k);
   for(let i=0;i<remap.length;i++)if(remap[i]<vertices)for(let j=0;j<k;j++)data[remap[i]*k+j]=arr[i*k+j];
   geo.setAttribute(key,new T.BufferAttribute(data,k));
 }
 geo.setIndex(new T.BufferAttribute(indices,1));
 fair(geo);
 console.log('A4 original faces after crop:',idx.length/3,'simplified:',indices.length/3,'error',error);
 const scene=new T.Group();
 add(scene,geo,'BodyCapture');
 // The photographic survey could not see over the middle of the roof.
 // Fit a recessed panel below the scanned roof line to close this gap.
 const cap=new T.PlaneGeometry(1.478,1.171,32,16).rotateX(-Math.PI/2);
 const v=cap.attributes.position;
 for(let i=0;i<v.count;i++){
   const x=v.getX(i),z=v.getZ(i);
   const shoulder=T.MathUtils.smoothstep(x,.483,.739);
   v.setY(i,1.388-.061*x*x-.133*z*z-.059*shoulder);
   v.setX(i,x-.418);
 }
 cap.computeVertexNormals();
 add(scene,cap,'RoofBacking',0x8e999c,.43,.17);
 // Dark backing just inside the glass returns: the reflective survey
 // has missing faces through the rear passenger compartment.
 const inner=[];
 for(const side of [-1,1]){
   const pane=new T.PlaneGeometry(.979,.403,8,4);
   const q=pane.attributes.position;
   for(let j=0;j<q.count;j++){
     const y=q.getY(j)+1.059, x=q.getX(j)*side-.512;
     q.setXYZ(j,x,y,side*(.678-.515*(y-1.)-.025*x*x));
   }
   pane.computeVertexNormals();
   inner.push(pane);
 }
 add(scene,mergeGeometries(inner),'InnerGlazing',0x2b363b,.32,.13);
 plate(scene,-2.296,.711,'GJZ 624');
 plate(scene,-2.296,.711,'JKS 319',true);
 add(scene,new RoundedBoxGeometry(.045,.165,.541,1,.009).translate(-2.264,.708,0),'PlateWell',0x343635,.46,.18);
 await publish('driveway',scene,source,images,{BodyCapture:0});
}
await sheriff();
await scan();

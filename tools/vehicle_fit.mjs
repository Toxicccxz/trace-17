// Converts the CC BY 4.0 author releases listed in CREDITS.md to local metres (+X forward).
// node tools/vehicle_fit.mjs path/to/node_modules/three path/to/sources [absolute/path/to/pngjs]
// Save each of the four sources below as <key>.glb, for example jaguar.glb.
// Append --check to verify the generated files without overwriting them.
// Sources are unchanged GLBs from https://huggingface.co/datasets/allenai/objaverse/resolve/main/glbs/
import {readFile, writeFile} from 'node:fs/promises';
import {pathToFileURL} from 'node:url';
import {resolve} from 'node:path';
import {createRequire} from 'node:module';
import assert from 'node:assert/strict';
const pkg=pathToFileURL(resolve(process.argv[2] || 'node_modules/three')+'/');
const addon=p=>import(new URL('examples/jsm/'+p+'.js',pkg));
const T=await import(new URL('build/three.module.js',pkg));
const {GLTFExporter}=await addon('exporters/GLTFExporter');
const {RoundedBoxGeometry}=await addon('geometries/RoundedBoxGeometry');
const {TextGeometry}=await addon('geometries/TextGeometry');
const {FontLoader}=await addon('loaders/FontLoader');
const {mergeGeometries,mergeVertices}=await addon('utils/BufferGeometryUtils');
const font=new FontLoader().parse(JSON.parse(await readFile(new URL('examples/fonts/helvetiker_regular.typeface.json',pkg),'utf8')));
const out=new URL('../assets/vehicles/',import.meta.url);
globalThis.FileReader=class { async readAsArrayBuffer(blob){this.result=await blob.arrayBuffer();this.onloadend();} };
const source={
  jaguar:'000-087/4b8ca4f05be24825a49fb8ac6c3af730',
  mk_police:'000-109/259fc16c23d548ba8d5802c563d8ebdc',
  mk_suv:'000-012/edc994ad28ed438cb365c0e0389ac177',
  tire:'000-039/d42a1b5b819a4065a9d9d71125f6a81a',
};
const V=(x,y,z)=>new T.Vector3(x,y,z);
const readGLB=b=>{
  const header=b.readUInt32LE(12)+20;
  return {g:JSON.parse(b.toString('utf8',20,header)),buf:b.subarray(header+8)};
};
async function open(name){
  const {g,buf}=readGLB(await readFile(resolve(process.argv[3],name+'.glb')));
  assert(g.asset.extras.license.startsWith('CC-BY-4.0'));
  assert(g.asset.extras.source.endsWith(source[name].split('/')[1]));
  function attribute(i) {
    const a=g.accessors[i],v=g.bufferViews[a.bufferView];
    const n={VEC2:2,VEC3:3,VEC4:4,SCALAR:1}[a.type];
    const Constructor={5126:Float32Array,5125:Uint32Array,5123:Uint16Array}[a.componentType];
    assert(!v.byteStride || v.byteStride===n*Constructor.BYTES_PER_ELEMENT);
    return new T.BufferAttribute(new Constructor(buf.buffer,buf.byteOffset+(v.byteOffset||0)+(a.byteOffset||0),a.count*n),n);
  }
  const objects=[];
  function walk(id,matrix){
    const node=g.nodes[id],m=matrix.clone();
    if(node.matrix)m.multiply(new T.Matrix4().fromArray(node.matrix));
    if(node.mesh!==undefined&&!node.name.startsWith('Shadow')){
      const p=g.meshes[node.mesh].primitives[0],a=p.attributes;
      if(p.mode!==4)return;
      const geo=new T.BufferGeometry();
      geo.setIndex(attribute(p.indices));
      geo.setAttribute('position',attribute(a.POSITION));
      geo.setAttribute('normal',attribute(a.NORMAL));
      geo.setAttribute('uv',attribute(a.TEXCOORD_0));
      if(a.TANGENT!==undefined)geo.setAttribute('tangent',attribute(a.TANGENT));
      geo.applyMatrix4(m);
      geo.computeBoundingBox();
      objects.push({name:node.name,geo,material:g.materials[p.material]});
    }
    for(const x of node.children||[])walk(x,m);
  }
  const matrix=new T.Matrix4().makeRotationY(name.startsWith('mk_')?Math.PI/2:0);
  for(const id of g.scenes[0].nodes)walk(id,matrix);
  const bounds=new T.Box3();
  for(const {geo} of objects)bounds.union(geo.boundingBox);
  const offset=bounds.getCenter(V()).negate();
  offset.y=-bounds.min.y-.003;
  if(name!=='tire')for(const obj of objects)obj.geo.translate(...offset.toArray());
  const images=g.images.map(({bufferView})=>{const a=g.bufferViews[bufferView];return buf.subarray(a.byteOffset,a.byteOffset+a.byteLength);});
  return {objects,images,credits:g.asset.extras};
}
// The tire was photographed lying on one side on gravel. Rebuild just the
// exterior in cylindrical coordinates. UV seams disappear when the capture
// colors are transferred to the lower resolution surface as vertex colors.
async function scannedTire() {
  const {PNG}=createRequire(import.meta.url)(process.argv[4] && process.argv[4]!=='--check'?process.argv[4]:'pngjs');
  const {objects,images,credits}=await open('tire');
  const atlases=images.map(b=>PNG.sync.read(b));
  const N=112,M=21;
  const bins=Array.from({length:N*M},()=>new Float64Array(6));
  const sample=(i,j)=>bins[((i+N)%N)*M+j];
  const tau=Math.PI*2;
  const {sin,cos,atan2,hypot,floor,exp}=Math;
  for(const {geo,material} of objects){
    // Tire scan is Z-up before its author's root rotation.
    const {position:p,uv}=geo.attributes;
    const {data,width,height}=atlases[material.pbrMetallicRoughness.baseColorTexture.index];
    for(let k=0;k<p.count;k++){
      const x=p.getX(k)+.004,y=-p.getZ(k),z=p.getY(k)-.14;
      const r=hypot(x,y);
      if(z<-.018||r<.257||r>.42||((r<.37)&&(z<.09)))continue;
      const a=atan2(y,x)*N/tau+N;
      const b=atan2(z,1.68*(r-.332))*(M-1)/2.39;
      const u=Math.max(0,Math.min(width-1,floor(uv.getX(k)*width)));
      const v=Math.max(0,Math.min(height-1,floor(uv.getY(k)*height)));
      const pos=4*(v*width+u);
      for(let i=Math.round(a)-1;i<=Math.round(a)+1;i++)for(let j=Math.max(0,Math.round(b)-1);j<=Math.min(M-1,Math.round(b)+1);j++){
        const w=exp(-4*((a-i)**2+(b-j)**2)),s=sample(i,j);
        s[0]+=r*w;s[1]+=z*w;s[2]+=w;
        for(let h=0;h<3;h++)s[3+h]+=w*data[pos+h];
      }
    }
  }
  const positions=[],colors=[],indices=[];
  let holes=0;
  for(let i=0;i<N;i++){
    for(let j=1-M;j<M;j++){
      const k=Math.abs(j);
      let s=sample(i,k);
      if(s[2]<.0001){
        holes++;
        s=new Float64Array(6);
        for(let m=1;m<N&&s[2]<.01;m++)for(const n of [-m,m])sample(i+n,k).forEach((v,h)=>s[h]+=v);
      }
      assert(s[2]>0);
      const a=tau*i/N;
      const radius=Math.min(.38,(s[0]/s[2])*.912);
      const width=j===0?0:Math.sign(j)*(s[1]/s[2]);
      const idx=positions.length/3, next=((i+1)%N)*(M*2-1)+j+M-1;
      positions.push(radius*cos(a),radius*sin(a),width);
      for(let h=0;h<3;h++){
        const value=Math.max(0.05,Math.min(s[h+3]/s[2]/255,.6));
        colors.push(value**2.2*.43);
      }
      if(j<M-1)indices.push(idx,next,idx+1,next,next+1,idx+1);
    }
  }
  const geo=new T.BufferGeometry();
  geo.setAttribute('position',new T.Float32BufferAttribute(positions,3));
  geo.setAttribute('color',new T.Float32BufferAttribute(colors,3));
  geo.setIndex(indices);geo.computeVertexNormals();
  console.log('Scanned tread:',indices.length/3,'faces,',holes,'infilled samples');
  return {geo,credits};
}
const tire=await scannedTire();
function fitWheels(scene,objects,police){
  const parts={};
  for(const {name,geo} of objects){
    if(!name.startsWith('Wheel_'))continue;
    const c=geo.boundingBox.getCenter(V()),s=Math.sign(c.z);
    const hub=(x,y,z)=>V(c.x+x,c.y+y,c.z+s*z);
    const add=(key,g,pos)=>{
      if(pos)g.translate(...pos.toArray());
      if(!g.index)g=mergeVertices(g);
      (parts[key]??=[]).push(g);
    };
    const tube=(key,r,d,z,n=48,x=0,y=0)=>add(key,new T.CylinderGeometry(r,r,d,n).rotateX(Math.PI/2),hub(x,y,z));
    const rim=(key,r,d,z)=>add(key,new T.TorusGeometry(r,d,6,48),hub(0,0,z));
    add('Tread',tire.geo.clone(),c);
    tube('Matte',.243,.21,.0);
    tube('Rotor',.181,.018,.105);
    rim('Matte',.237,.013,.112);
    rim('Rim',.235,.008,.122);
    rim('Rim',.215,.007,.116);
    tube('Rim',police?.15:.082,.028,.126);
    if(police){
      for(let i=0;i<14;i++){
        const a=i*2*Math.PI/14;
        add('Rim',new T.BoxGeometry(.079,.043,.014).rotateZ(a),hub(.181*Math.cos(a),.181*Math.sin(a),.124));
      }
    }else{
      for(let i=0;i<5;i++)for(const d of [-1,1]){
        const a=i*2*Math.PI/5;
        add('Rim',new RoundedBoxGeometry(.173,.024,.024,1,.005).rotateZ(a+d*.197),hub(.142*Math.cos(a+d*.126),.142*Math.sin(a+d*.126),.131));
      }
    }
    tube('Bright',.061,.055,.132,24);
    rim('Rotor',.043,.002,.16);
    for(let i=0;i<5;i++){
      const a=i*2*Math.PI/5;
      tube('Bright',.012,.019,.146,6,.076*Math.cos(a),.076*Math.sin(a));
    }
  }
  const palette={Tread:[0xffffff,0,.71],Matte:[0x101012,.08,.73],Rotor:[0x414142,.64,.43],Rim:[police?0x25262a:0xb2b4b6,.61,.31],Bright:[0xbfc0c0,.77,.21]};
  for(const [name,partsOfMesh] of Object.entries(parts)){
    const [color,metalness,roughness]=palette[name];
    const mesh=new T.Mesh(mergeGeometries(partsOfMesh),new T.MeshStandardMaterial({name,color,roughness,metalness,vertexColors:name==='Tread'}));
    mesh.name=name;
    scene.add(mesh);
  }
}
// The source saloon has a fully closed exterior but an empty cabin.
function fitSaloonInterior(scene) {
  const pieces={};
  function add(key,g,x,y,z){
    g.translate(x,y,z);
    g.deleteAttribute('uv');
    (pieces[key]??=[]).push(g.index?g:mergeVertices(g));
  }
  function seat(x,z){
    const pad=(w,d,y,offset)=>add('Leather',new RoundedBoxGeometry(d,.485,w,2,.058).rotateZ(.19),x,.76+y,z+offset);
    pad(.406,.127,0,0);
    for(const n of [-1,1]){
      pad(.089,.151,-.023,n*.204);
      add('Inox',new T.CylinderGeometry(.009,.009,.105,8),x-.046,1.02,z+n*.071);
    }
    add('Leather',new RoundedBoxGeometry(.148,.151,.274,2,.052).rotateZ(.122),x-.053,1.112,z);
  }
  for(const s of [-1,1]){
    seat(-.107,s*.425);
    seat(-1.093,s*.451);
    add('Dash',new RoundedBoxGeometry(2.37,.119,.078,1,.022),-.236,.852,s*.752);
  }
  add('Leather',new RoundedBoxGeometry(.176,.305,1.445,1,.043),-1.123,.786,0);
  add('Dash',new RoundedBoxGeometry(2.545,.074,1.53,1,.025),-.276,.786,0);
  add('Dash',new RoundedBoxGeometry(.525,.146,1.538,2,.061),.764,.841,0);
  add('Dash',new RoundedBoxGeometry(.52,.095,1.449,2,.023),-1.35,.894,0);
  add('Dash',new RoundedBoxGeometry(.252,.125,.406,2,.051),.589,.899,-.425);
  add('Dash',new T.TorusGeometry(.177,.017,8,48).rotateY(Math.PI/2).rotateZ(-.4),.416,.911,-.425);
  add('Dash',new T.CylinderGeometry(.062,.078,.225,18).rotateZ(Math.PI/2-.4),.509,.873,-.425);
  add('Dash',new RoundedBoxGeometry(.042,.054,.322,1,.022),.413,.911,-.425);
  add('Dash',new RoundedBoxGeometry(.049,.072,.223,2,.021),.389,1.22,0);
  add('Dash',new T.CylinderGeometry(.012,.012,.113,8),.389,1.274,0);
  const colors={Leather:0x544336,Dash:0x241f1d,Inox:0x817e78};
  for(const [name,geometries] of Object.entries(pieces)){
    const item=new T.Mesh(mergeGeometries(geometries),new T.MeshStandardMaterial({name,color:colors[name],roughness:.68}));
    item.name=name;
    scene.add(item);
  }
}
function fitPlate(scene,sedan,police) {
  const parts={};
  function add(mat,g,p,r=0){
    g.rotateY(r);g.translate(...p);g.deleteAttribute('uv');
    if(!g.index)g=mergeVertices(g);
    (parts[mat]??=[]).push(g);
  }
  function box(mat,p,d,b=.005){add(mat,new RoundedBoxGeometry(...d,1,b),p);}
  for(const s of [-1,1]){
    const x=sedan?(s>0?2.585:-2.5):(s>0?2.38:-2.278);
    const y=sedan?(s>0?.442:.695):(s>0?.47:.96);
    function label(mat,t,h,w,xx,yy,z=0,curve=0){
      const g=new TextGeometry(t,{font,size:h,depth:.001,bevelEnabled:false,curveSegments:3});
      g.center();g.computeBoundingBox();g.scale(w/(g.boundingBox.max.x-g.boundingBox.min.x),1,1);
      const pos=g.attributes.position;
      if(curve)for(let i=0;i<pos.count;i++)pos.setZ(i,pos.getZ(i)-curve*pos.getX(i)**2);
      add(mat,g,[xx,yy,z],s*Math.PI/2);
    }
    box('black',[x-.013*s,y,0],[.036,.164,.548]);
    box('white',[x+.009*s,y,0],[.012,.15,.304]);
    box('blue',[x+.016*s,y+.058,0],[.004,.026,.294]);
    label('blue',police?'M 1748':sedan?'LDC 280':'GVA 439',.065,.244,x+.018*s,y-.01);
    label('white',police?'MUNICIPAL':'O H I O',.013,.15,x+.019*s,y+.058);
    if(police&&s<0) {
      label('white','POLICE',.111,.833,-2.31,.807,0,.118);
      label('white','1748',.055,.195,-2.263,.904,-.389,.1);
      for(const side of [-1,1]){
        box('black',[-.259,1.752,side*.32],[.221,.018,.563]);
        box('black',[-1.158,1.602,side*.397],[.11,.045,.1]);
        add('black',new T.CylinderGeometry(.003,.006,.321,8),[-1.158,1.776,side*.397]);
        box('black',[2.45,.575,side*.389],[.107,.653,.049]);
        box('black',[2.37,.55,side*.389],[.145,.076,.043]);
      }
      for(const yy of [.375,.67,.845])box('black',[2.435,yy,0],[.054,.042,.778]);
    }
  }
  for(const [name,g] of Object.entries(parts)){
    const mesh=new T.Mesh(mergeGeometries(g),new T.MeshStandardMaterial({name,color:{white:0xecebdc,black:0x1f2021,blue:0x15284b}[name]}));
    mesh.name='Trim_'+name;
    scene.add(mesh);
  }
}
function pack(g,buf) {
  let header=Buffer.from(JSON.stringify(g));
  header=Buffer.concat([header,Buffer.alloc((4-header.length%4)%4,32)]);
  const ints=(...a)=>Buffer.from(new Uint32Array(a).buffer);
  return Buffer.concat([ints(0x46546c67,2,28+header.length+buf.length,header.length,0x4e4f534a),header,ints(buf.length,0x004e4942),buf]);
}
async function save(name,sourceName){
  const {images,objects,credits}=await open(sourceName);
  const scene=new T.Group(),materials=new Map();
  const sedan=name==='sedan',police=name==='patrol';
  for(const {name:key,geo,material} of objects){
    if(key.startsWith('Wheel_'))continue;
    const id=material.name;
    if(!materials.has(id)){
      const mat=new T.MeshStandardMaterial({name:id});
      materials.set(id,{mat,material});
    }
    const mesh=new T.Mesh(geo,materials.get(id).mat);
    mesh.name=({Body_Body_0:'Body',Body_Paint_0:'Body',Body_Glass_0:'Tint',Glass_Glass_0:'Tint',Body_Police_Glass_Red_0:'StrobeRed',Body_Police_Glass_Blue_0:'StrobeBlue'})[key]||key;
    scene.add(mesh);
  }
  if(sedan)fitSaloonInterior(scene);
  else fitWheels(scene,objects,police);
  fitPlate(scene,sedan,police);
  const bounds=new T.Box3().setFromObject(scene);
  assert(Math.abs(bounds.min.y)<.005 && bounds.max.y<2.2,name+' ground clearance or height');
  assert(bounds.max.x<2.7 && bounds.min.x> -2.7 && bounds.max.z<1.12 && bounds.min.z> -1.12,name+' footprint');
  for(const key of ['Body','Tint',...(sedan?['Dash']:['Tread']),...(police?['StrobeBlue','StrobeRed']:[])]){
    assert(scene.getObjectByName(key)?.isMesh,name+' missing runtime mesh '+key);
  }
  for(const part of scene.children)for(const a of Object.values(part.geometry.attributes)){
    assert(a.array.every(Number.isFinite),part.name+' contains invalid vertices');
  }
  const {g,buf}=readGLB(Buffer.from(await new GLTFExporter().parseAsync(scene,{binary:true})));
  g.asset.extras=credits;
  if(!sedan)g.asset.extras.tire=tire.credits;
  g.images=[];g.textures=[];
  const buffers=[buf],indexMap=new Map();
  function embed(i) {
    if(indexMap.has(i))return indexMap.get(i);
    const data=images[i],size=g.buffers[0].byteLength;
    const padding=Buffer.alloc((4-data.length%4)%4);
    buffers.push(data,padding);
    g.buffers[0].byteLength+=data.length+padding.length;
    const bufferView=g.bufferViews.push({buffer:0,byteOffset:size,byteLength:data.length})-1;
    const source=g.images.push({bufferView,name:name+'_'+i,mimeType:'image/png'})-1;
    indexMap.set(i,source);
    return g.textures.push({source})-1;
  }
  for(const mat of g.materials){
    if(!materials.has(mat.name))continue;
    const src=materials.get(mat.name).material;
    const p=structuredClone(src.pbrMetallicRoughness);
    mat.pbrMetallicRoughness=p;
    mat.doubleSided=true;
    if(src.normalTexture)mat.normalTexture={index:embed(src.normalTexture.index)};
    for(const slot of ['baseColorTexture','metallicRoughnessTexture'])if(p[slot])p[slot].index=embed(p[slot].index);
    if(mat.name==='Texture'){p.roughnessFactor=.48;p.metallicFactor=.62;}
    if(mat.name==='Body'){p.roughnessFactor=.28;p.metallicFactor=.42;}
    if(mat.name==='Glass'){p.roughnessFactor=.09;p.metallicFactor=.32;}
    if(mat.name==='Lights'){p.roughnessFactor=.35;p.metallicFactor=.61;}
  }
  const final=pack(g,Buffer.concat(buffers));
  const dest=new URL(name+'.glb',out);
  if(process.argv.includes('--check'))assert(final.equals(await readFile(dest)),name+' differs from generated output');
  else await writeFile(dest,final);
  console.log(name,final.length,g.images.length,'maps');
}
await save('sedan','jaguar');
await save('patrol','mk_police');
await save('crossover','mk_suv');

// Run at project root after npm install --prefix build/tree_vendor meshoptimizer@0.24.0.
// Input: Poly Haven 1k glTF + .bin in assets/models/<id>/ or build/ph/ (fir).
// All foliage sheets keep their original UV islands and alpha masks. Materials
// are assigned by texture stem at runtime, so the GLBs share their 2k maps.
import fs from 'node:fs';
import { MeshoptSimplifier as opt } from '../build/tree_vendor/node_modules/meshoptimizer/meshopt_simplifier.module.js';
await opt.ready;
const u32 = n => {let b=Buffer.alloc(4);b.writeUInt32LE(n);return b};
function output(name,parts) {
  const g={asset:{version:'2.0',generator:'Trace 17 | Poly Haven botanical LOD'},scene:0,scenes:[{nodes:[]}],nodes:[],meshes:[],accessors:[],bufferViews:[],buffers:[]};
  const buffers=[];
  let bytes=0;
  function pack(data,count,stride) {
    const a={bufferView:g.bufferViews.length,componentType:stride===1?5125:5126,count,type:['','SCALAR','VEC2','VEC3'][stride]};
    if(stride===3) {
      const min=[Infinity,Infinity,Infinity],max=[-Infinity,-Infinity,-Infinity];
      for(let j=0;j<data.length;++j){const k=j%3;min[k]=Math.min(min[k],data[j]);max[k]=Math.max(max[k],data[j])}
      a.min=min;a.max=max;
    }
    g.bufferViews.push({buffer:0,byteOffset:bytes,byteLength:data.byteLength});
    buffers.push(Buffer.from(data.buffer,data.byteOffset,data.byteLength));
    bytes+=data.byteLength;
    return g.accessors.push(a)-1;
  }
  for(const {pos,norm,uv,indices,id} of parts){
    const [remap,n]=opt.compactMesh(indices);
    function attr(v,d) {
      let data=new Float32Array(n*d);
      for(let j=0;j<remap.length;j++)if(remap[j]<n)for(let k=0;k<d;k++)data[remap[j]*d+k]=v[j*d+k];
      return pack(data,n,d);
    }
    const attributes={POSITION:attr(pos,3),NORMAL:attr(norm,3),TEXCOORD_0:attr(uv,2)};
    g.scenes[0].nodes.push(g.nodes.length);
    g.nodes.push({name:id,mesh:g.meshes.length});
    g.meshes.push({name:id,primitives:[{attributes,indices:pack(indices,indices.length,1)}]});
  }
  g.buffers=[{byteLength:bytes}];
  let json=JSON.stringify(g);
  json+=' '.repeat((-json.length)&3);
  const blob=Buffer.concat([Buffer.from('glTF'),u32(2),u32(28+bytes+json.length),u32(json.length),Buffer.from('JSON'+json),u32(bytes),Buffer.from('BIN\0'),...buffers]);
  fs.writeFileSync('assets/field_trees/'+name+'.glb',blob);
  console.log(name,parts.map(p=>p.indices.length/3), (blob.length/1048576).toFixed(1)+' MB');
}
// Select connected UV islands instead of deleting random triangles in a leaf.
function sample(indices,n,cover) {
  const parent=new Uint32Array(n);
  for(let i=0;i<n;i++)parent[i]=i;
  function root(i){while(parent[i]!==i){parent[i]=parent[parent[i]];i=parent[i]}return i}
  for(let i=0;i<indices.length;i+=3){
    const a=root(indices[i]);
    parent[root(indices[i+1])]=a;
    parent[root(indices[i+2])]=a;
  }
  const chosen=new Uint32Array(indices.length);
  let j=0;
  for(let i=0;i<indices.length;i+=3){
    let h=Math.imul(root(indices[i])+2707,0x45d9f3b);
    h=Math.imul(h^(h>>>16),0x45d9f3b)>>>0;
    if(h<cover*4294967296){chosen[j++]=indices[i];chosen[j++]=indices[i+1];chosen[j++]=indices[i+2]}
  }
  return chosen.slice(0,j);
}
function convert(name,mesh,alias,coverage,leafTarget,branchTarget,trunkTarget) {
  const dir=name==='fir_tree_01'?'build/ph/':'assets/models/'+name+'/';
  const g=JSON.parse(fs.readFileSync(dir+name+'_1k.gltf'));
  const b=fs.readFileSync(dir+g.buffers[0].uri);
  function accessor(k) {
    const a=g.accessors[k],v=g.bufferViews[a.bufferView];
    const A={5126:Float32Array,5123:Uint16Array,5125:Uint32Array}[a.componentType];
    if(v.byteStride)throw Error('interleaved buffers');
    return new A(b.buffer,b.byteOffset+(v.byteOffset??0)+(a.byteOffset??0),a.count*({VEC3:3,VEC2:2,SCALAR:1}[a.type]));
  }
  const parts=[];
  for(const p of g.meshes[mesh].primitives){
    const t=g.materials[p.material].pbrMetallicRoughness.baseColorTexture;
    const id=g.images[g.textures[t.index].source].uri.split('/').pop().replace('_diff_1k.jpg','');
    const pos=accessor(p.attributes.POSITION),norm=accessor(p.attributes.NORMAL),uv=accessor(p.attributes['TEXCOORD_'+(t.texCoord??0)]);
    const xf=t.extensions?.KHR_texture_transform;
    if(xf)for(let i=0;i<uv.length;i++)uv[i]=uv[i]*xf.scale[i%2]+xf.offset[i%2];
    const leaves=/_leaves$|_twig$/.test(id);
    let indices=Uint32Array.from(accessor(p.indices));
    if(leaves)indices=sample(indices,pos.length/3,coverage);
    const target=leaves?leafTarget:(/branch|_bark/.test(id)?branchTarget:trunkTarget);
    const w=leaves?0.003:0.0004;
    if(id==='jacaranda_tree_trunk'){
      // The glTF contains two identical co-located copies of the trunk.
      const half=indices.length/2;
      if(!indices.subarray(0,half).every((v,i)=>indices[i+half]===v+pos.length/6))throw Error('source topology changed');
      [indices]=opt.simplify(indices.slice(0,half),pos.subarray(0,pos.length/2),3,target*3,0.004);
    }
    else if(indices.length>target*3) [indices]=opt.simplifyWithAttributes(indices,pos,3,uv,2,[w,w],null,target*3,leaves?0.0017:(id.includes('branch')?.00048:.002),leaves?['Sparse']:[]);
    parts.push({pos,norm,uv,indices,id:parts.some(x=>x.id===id)?id+'_dry':id});
  }
  output(alias,parts);
}
for(const spec of [
  ['island_tree_02',0,'island',.82,160000,42000,17000],
  ['tree_small_02',0,'small',.74,290000,50000,19000],
  ['jacaranda_tree',0,'wide',.72,330000,114000,60000],
  ['fir_tree_01',1,'fir',.77,390000,21000,28000],
  ['fir_tree_01',0,'spruce',.64,370000,12000,15000],
  ['jacaranda_tree',0,'avenue',.54,196000,43000,14000],
  ['island_tree_02',0,'sapling',.58,90000,17000,7400]
]) if(process.argv.length<3||process.argv.includes(spec[2]))convert(...spec);

// Both shrub assets store multiple plants side by side in one glTF surface.
// Segment each connected island by the stem at its base and arrange a clump.
// Do not split leaves at the x midpoint between adjacent stems.
function nursery(id,roots,name,spacing) {
  const dir='assets/models/'+id+'/';
  const g=JSON.parse(fs.readFileSync(dir+id+'_1k.gltf'));
  const b=fs.readFileSync(dir+g.buffers[0].uri);
  const p=g.meshes[0].primitives[0];
  function read(k,d){
    const a=g.accessors[k],v=g.bufferViews[a.bufferView],A={5123:Uint16Array,5125:Uint32Array,5126:Float32Array}[a.componentType];
    return new A(b.buffer,b.byteOffset+(v.byteOffset??0)+(a.byteOffset??0),a.count*d);
  }
  const pos=read(p.attributes.POSITION,3),norm=read(p.attributes.NORMAL,3),uv=read(p.attributes.TEXCOORD_0,2);
  const indices=Uint32Array.from(read(p.indices,1));
  const n=pos.length/3,parent=Uint32Array.from({length:n},(_,i)=>i);
  function root(i){while(i!==parent[i]){parent[i]=parent[parent[i]];i=parent[i]}return i}
  for(let i=0;i<indices.length;i+=3){
    let a=root(indices[i]);parent[root(indices[i+1])]=parent[root(indices[i+2])]=a;
  }
  const low=new Uint32Array(n).fill(0xffffffff);
  for(let i=0;i<n;i++){
    let j=root(i);
    if(low[j]===0xffffffff || pos[3*low[j]+1]>pos[3*i+1])low[j]=i;
  }
  let cluster=new Uint16Array(n);
  for(let i=0;i<n;i++){
    let x=pos[3*low[root(i)]],best=Infinity;
    for(let k=0;k<roots.length;k++){
      if(Math.abs(x-roots[k])<best){best=Math.abs(x-roots[k]);cluster[i]=k}
    }
  }
  for(let i=0;i<n;i++){
    const j=cluster[i],a=j*2.4,r=spacing*Math.sqrt(j),c=Math.cos(a),s=Math.sin(a);
    const x=pos[3*i]-roots[j],z=pos[3*i+2],dx=norm[3*i],dz=norm[3*i+2];
    pos[3*i]=c*(x+r)-s*z;pos[3*i+2]=s*(x+r)+c*z;
    norm[3*i]=c*dx-s*dz;norm[3*i+2]=s*dx+c*dz;
  }
  output(name,[{pos,norm,uv,indices,id}]);
}
if(process.argv.length<3||process.argv.includes('nursery')){
  nursery('shrub_01',[0,-.30,-.60,-.87,-1.08,-1.30,-1.59,-2.00,-2.38],'border',.045);
  nursery('shrub_04',[0,-.17,-.34,-.51],'privet',.044);
}


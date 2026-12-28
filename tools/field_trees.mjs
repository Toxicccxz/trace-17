// Run at project root after npm install --prefix build/tree_vendor meshoptimizer@0.24.0.
// Input: Poly Haven 1k glTF + .bin in assets/models/<id>/ or build/ph/ (fir).
// The new island trees, pine roots & shrub_03 use 2k glTF + .bin in build/botany/.
// node tools/field_trees.mjs --fetch-botany  (download only these 4 sources)
// node tools/field_trees.mjs forked leaning root_a root_b spike_a spike_b spike_c spike_d
// All foliage sheets keep their original UV islands and alpha masks. Materials
// are assigned by texture stem at runtime, so the GLBs share their 2k maps.
import fs from 'node:fs';
import { MeshoptSimplifier as opt } from '../build/tree_vendor/node_modules/meshoptimizer/meshopt_simplifier.module.js';
import {createHash} from 'node:crypto';
await opt.ready;
if(process.argv.includes('--fetch-botany')) {
  // Optional, offline runtime does not access the network. Preserve any existing
  // source if it differs, so locally edited files are never overwritten.
  const dir='build/botany/';
  const headers={'User-Agent':'Trace17 vegetation asset rebuild/1.0'};
  const md5=data=>createHash('md5').update(data).digest('hex');
  fs.mkdirSync(dir,{recursive:true});
  for(const id of ['island_tree_01','island_tree_03','pine_roots','shrub_03']) {
    const file=dir+id+'.json';
    if(!fs.existsSync(file)) {
      const res=await fetch('https://api.polyhaven.com/files/'+id,{headers});
      if(!res.ok)throw Error('Poly Haven metadata '+res.status+' '+id);
      fs.writeFileSync(file,JSON.stringify(await res.json()),{flag:'wx'});
    }
    const gltf=JSON.parse(fs.readFileSync(file)).gltf['2k'].gltf;
    for(const [entry,name] of [[gltf,id+'_2k.gltf'],[gltf.include[id+'.bin'],id+'.bin']]){
      if(!entry.url.startsWith('https://dl.polyhaven.org/file/ph-assets/Models/')||!entry.url.endsWith('/'+name))throw Error('Unexpected URL for '+name);
      const f=dir+name;
      if(fs.existsSync(f)){
        if(md5(fs.readFileSync(f))!==entry.md5)throw Error('Local file differs: '+f);
        console.log('Verified '+f);
        continue;
      }
      const response=await fetch(entry.url,{headers});
      if(!response.ok)throw Error(response.status+' '+name);
      const bytes=Buffer.from(await response.arrayBuffer());
      if(md5(bytes)!==entry.md5)throw Error('Download integrity failure: '+name);
      fs.writeFileSync(f,bytes,{flag:'wx'});
      console.log('Downloaded '+f);
    }
  }
  process.exit(0);
}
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
  for(const {pos,norm,uv,indices,id,shade} of parts){
    const [remap,n]=opt.compactMesh(indices);
    function attr(v,d) {
      let data=new Float32Array(n*d);
      for(let j=0;j<remap.length;j++)if(remap[j]<n)for(let k=0;k<d;k++)data[remap[j]*d+k]=v[j*d+k];
      return pack(data,n,d);
    }
    const attributes={POSITION:attr(pos,3),NORMAL:attr(norm,3),TEXCOORD_0:attr(uv,2)};
    if(shade)attributes.COLOR_0=attr(shade,3);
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
// Integrate the density of the original unthinned leaf mesh over a hemisphere.
// Results survive LOD decimation as a per-vertex skylight visibility term.
function crownAO(pos,indices) {
  const N=64, G=N*N*N, grid=new Float32Array(G), blur=new Float32Array(G);
  const lo=[Infinity,Infinity,Infinity], hi=lo.map(()=>-Infinity);
  for(let j=0;j<pos.length;j++){let k=j%3;lo[k]=Math.min(lo[k],pos[j]);hi[k]=Math.max(hi[k],pos[j])}
  const scale=(N-6)/Math.max(...lo.map((a,k)=>hi[k]-a));
  const map=new Uint32Array(pos.length/3);
  for(let i=0;i<map.length;i++){
    const x=3+Math.floor((pos[3*i]-lo[0])*scale),y=3+Math.floor((pos[3*i+1]-lo[1])*scale),z=3+Math.floor((pos[3*i+2]-lo[2])*scale);
    const q=x+N*(z+N*y);
    map[i]=q;
    grid[q]+=1;
  }
  let sum=0,count=0;
  for(let q=0;q<G;q++)if(grid[q]>0){sum+=grid[q];count++}
  for(let q=0;q<G;q++)grid[q]=Math.min(1.5,grid[q]*count/sum);
  for(const step of [1,N,N*N]){
    for(let q=2*step;q<G-2*step;q++)blur[q]=(grid[q]*6+(grid[q+step]+grid[q-step])*4+grid[q+step*2]+grid[q-step*2])*.0625;
    grid.set(blur);
  }
  const rays=[];
  for(let k=0;k<16;k++){
    const dy=(k+.5)/16,hr=Math.sqrt(1-dy*dy);
    rays.push(Array.from({length:12},(_,i)=>{
      const reach=1+2*i;
      return [Math.round(reach*Math.cos(k*2.4)*hr),Math.round(reach*dy),Math.round(reach*Math.sin(k*2.4)*hr)];
    }));
  }
  const cache=new Float32Array(G), out=new Float32Array(pos.length);
  for(const i of indices){
    const q=map[i];
    if(!cache[q]){
      const x=q%N,z=(q>>6)%N,y=q>>12;
      let acc=0;
      for(const ray of rays){
        let t=0;
        for(const [dx,dy,dz] of ray){
          if(x+dx<0||x+dx>=N||z+dz<0||z+dz>=N||y+dy>=N)break;
          t+=grid[q+dx+N*(dz+N*dy)];
        }
        acc+=Math.exp(-.83*t);
      }
      cache[q]=Math.min(1,.28+.78*acc/rays.length);
    }
    out[3*i]=out[3*i+1]=out[3*i+2]=cache[q];
  }
  return out;
}
function convert(name,mesh,alias,coverage,leafTarget,branchTarget,trunkTarget) {
  const field=['island_tree_01','island_tree_03','pine_roots','shrub_03'].includes(name);
  const dir=field?'build/botany/':name==='fir_tree_01'?'build/ph/':'assets/models/'+name+'/';
  const g=JSON.parse(fs.readFileSync(dir+name+(field?'_2k.gltf':'_1k.gltf')));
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
    // The branch and leaf atlases are byte-identical across all three island trees.
    const id=g.images[g.textures[t.index].source].uri.split('/').pop().replace(/_diff_[12]k.jpg$/,'').replace(/^island_tree_0[13]_/,'island_tree_02_');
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
    const shade=field&&leaves ? crownAO(pos,indices) : null;
    parts.push({pos,norm,uv,indices,shade,id:parts.some(x=>x.id===id)?id+'_dry':id});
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
  ['island_tree_02',0,'sapling',.58,90000,17000,7400],
  ['island_tree_01',0,'forked',.92,315000,96000,36000],
  ['island_tree_03',0,'leaning',.76,191000,63000,22000],
  ['pine_roots',0,'root_a',1,0,0,21500],
  ['pine_roots',1,'root_b',1,0,0,21500],
  ...['a','b','c','d'].map((letter,i)=>['shrub_03',i,'spike_'+letter,1,0,0,3000])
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
// Retain whole leaf cards at medium distance, with a larger canopy footprint
// per card to preserve crown coverage. No cross-planes inside the block.
function district(name) {
  const src=fs.readFileSync('assets/field_trees/'+name+'.glb');
  const end=20+src.readUInt32LE(12);
  const g=JSON.parse(src.toString('utf8',20,end));
  function get(k,stride){
    const a=g.accessors[k], v=g.bufferViews[a.bufferView];
    const ctor=a.componentType===5125?Uint32Array:Float32Array;
    return new ctor(src.buffer,src.byteOffset+end+8+v.byteOffset,a.count*stride);
  }
  const parts=g.meshes.map(mesh=>{
    const p=mesh.primitives[0],id=mesh.name;
    const pos=get(p.attributes.POSITION,3),norm=get(p.attributes.NORMAL,3),uv=get(p.attributes.TEXCOORD_0,2);
    let indices=get(p.indices,1);
    const leaf=/_leaves$|_twig$/.test(id);
    if(id.startsWith("shrub_")){
      [indices]=opt.simplifyWithAttributes(indices,pos,3,uv,2,[.002,.002],null,(name==="border"?16400:6200)*3,.010,["Prune"]);
    } else if(leaf){
      const n=pos.length/3, coverage=Math.min(.48,45000/(indices.length/3));
      indices=sample(indices,n,coverage);
      const parent=Uint32Array.from({length:n},(_,i)=>i);
      function root(i){while(i!==parent[i]){parent[i]=parent[parent[i]];i=parent[i]}return i}
      for(let i=0;i<indices.length;i+=3){
        const a=root(indices[i]);
        parent[root(indices[i+1])]=parent[root(indices[i+2])]=a;
      }
      const centers=new Float32Array(n*4), seen=new Set(indices);
      for(const i of seen){
        const a=root(i)*4;
        for(let k=0;k<3;k++)centers[a+k]+=pos[i*3+k];
        centers[a+3]++;
      }
      const cap=.40*Math.max(...g.accessors[p.attributes.POSITION].max)*.1;
      for(const i of seen){
        const a=root(i)*4;
        for(let k=0;k<3;k++){
          const d=pos[i*3+k]-centers[a+k]/centers[a+3];
          pos[i*3+k]+=Math.max(-cap,Math.min(cap,d*(.91/Math.sqrt(coverage)-.79)));
        }
      }
    } else {
      const target=id.includes('branch')||id.includes('bark')?17000:4200;
      if(indices.length>target*3) [indices]=opt.simplify(indices,pos,3,target*3,.016,['Prune']);
    }
    return {pos,norm,uv,indices,id};
  });
  output(name+'_district',parts);
}
if(process.argv.length<3||process.argv.includes('district')){
  for(const id of ['avenue','small','spruce','sapling'])district(id);
}
if(process.argv.length<3||process.argv.includes('nursery')){
  nursery('shrub_01',[0,-.30,-.60,-.87,-1.08,-1.30,-1.59,-2.00,-2.38],'border',.045);
  nursery('shrub_04',[0,-.17,-.34,-.51],'privet',.044);
}
if(process.argv.length<3||process.argv.includes('district')||process.argv.includes('beds')){
  for(const id of ['border','privet'])district(id);
}


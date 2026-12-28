// Run with bedroom.mjs. Optional final argument: path to the original CC BY 4.0 GLB:
// https://huggingface.co/datasets/allenai/objaverse/resolve/main/glbs/000-114/a2b2645701c94fa49e65661806219c6b.glb
// “Messy bed 2.0 (with wall mounted backboard)” by thethieme, via Sketchfab.
// Keep the sculpted tangent-space detail and curvature, and fit the four textile
// layers to the existing ash frame. All sizes in metres; axis +X faces the head.
import {readFile,writeFile,mkdir} from 'node:fs/promises';
import assert from 'node:assert/strict';
const id='a2b2645701c94fa49e65661806219c6b';

export async function bedding(T,out,source= new URL('../build/bedwork/'+id+'.glb',import.meta.url)){
  const raw=await readFile(source);
  const head=raw.readUInt32LE(12)+20, g=JSON.parse(raw.toString('utf8',20,head));
  assert(g.asset.extras.source.endsWith(id)&&g.asset.extras.license.startsWith('CC-BY-4.0'));
  await mkdir(new URL('cloth/',out),{recursive:true});
  for(const [i,key] of [[3,'dye'],[4,'arm'],[5,'normal']]){
    const img=g.images[g.textures[i].source],b=g.bufferViews[img.bufferView];
    assert.equal(img.mimeType,'image/png');
    const start=head+8+(b.byteOffset||0);
    await writeFile(new URL('cloth/bedding_'+key+'.png',out),raw.subarray(start,start+b.byteLength));
  }
  function access(i){
    const a=g.accessors[i],v=g.bufferViews[a.bufferView],d={VEC3:3,VEC2:2,SCALAR:1}[a.type];
    const type={5126:Float32Array,5125:Uint32Array,5123:Uint16Array}[a.componentType];
    assert(!v.byteStride||v.byteStride===type.BYTES_PER_ELEMENT*d);
    return new type(raw.buffer,raw.byteOffset+head+8+(v.byteOffset||0)+(a.byteOffset||0),a.count*d);
  }
  const pieces=[];
  for(const [i,name] of ['','cases','fitted','comforter','coverlet'].entries()){
    if(!i)continue;
    const p=g.meshes[i].primitives[0];
    let xyz=Array.from(access(p.attributes.POSITION)),n=Array.from(access(p.attributes.NORMAL));
    const uv=Array.from(access(p.attributes.TEXCOORD_0));
    let indices=Array.from(access(p.indices));
    // Compute material scale from the median edge ratio, excluding UV seams.
    const ratios=[];
    for(let k=0;k<indices.length;k+=3){
      const a=indices[k],b=indices[k+1],du=Math.hypot(uv[2*a]-uv[2*b],uv[2*a+1]-uv[2*b+1]);
      if(du>.0004)ratios.push(Math.hypot(...[0,1,2].map(j=>xyz[3*a+j]-xyz[3*b+j]))/du);
    }
    ratios.sort((a,b)=>a-b);
    console.log(name,'atlas metres',ratios[ratios.length>>1]);
    // The original low mesh is faceted at close range. Interpolate the two
    // tangent planes at each shared edge, without moving seam endpoints.
    for(let level=0;level<(i===1||i===3?2:1);level++){
      const seen=new Map(),next=[];
      function cut(a,b){
        if(b<a)[a,b]=[b,a];
        const key=a*1000000+b;
        if(seen.has(key))return seen.get(key);
        const out=xyz.length/3;
        let aa=0,bb=0,dot=0;
        for(let j=0;j<3;j++){
          const dx=xyz[3*b+j]-xyz[3*a+j];
          aa+=dx*n[3*a+j];bb+=dx*n[3*b+j];dot+=n[3*a+j]*n[3*b+j];
        }
        const blend=Math.max(0,Math.min(1,(dot-.36)/.42))*.099;
        const inv=1/Math.sqrt(Math.max(1e-7,2+2*dot));
        for(let j=0;j<3;j++){
          const na=n[3*a+j],nb=n[3*b+j];
          xyz.push((xyz[3*a+j]+xyz[3*b+j])*.5+blend*(nb*bb-na*aa));
          n.push((na+nb)*inv);
        }
        uv.push((uv[2*a]+uv[2*b])*.5,(uv[2*a+1]+uv[2*b+1])*.5);
        seen.set(key,out);
        return out;
      }
      for(let j=0;j<indices.length;j+=3){
        const a=indices[j],b=indices[j+1],c=indices[j+2];
        const ab=cut(a,b),bc=cut(b,c),ca=cut(c,a);
        next.push(a,ab,ca, ab,b,bc, ca,bc,c, ab,bc,ca);
      }
      indices=next;
    }
    const geom=new T.BufferGeometry();
    for(let j=0;j<xyz.length;j+=3){
      const x=xyz[j],y=xyz[j+1],z=xyz[j+2];
      const nx=n[j],ny=n[j+1],nz=n[j+2];
      // Round the inside corner at the open drawer; keep the lower edge
      // of the hanging throw above the floor and out of the evidence path.
      const t=Math.max(0,z-.99),u=Math.max(0,x-.65);
      xyz[j]=-z*.994+t*u*.96;
      // The underside of the turned-back corner almost touches the
      // comforter. Give its facing room for the fabric's actual thickness.
      const k=j/3*2;
      const lift=i===4?.006*Math.exp(-((uv[k]-.443)**2+(uv[k+1]-.623)**2)/.00027):0;
      xyz[j+1]=.515+y*.995+lift;
      // The new frame has a 33 mm rail directly under this fold.
      const outward=i===4?.019*Math.exp(-((x+.94)**2/.038+(y-.33)**2/.022)):0;
      xyz[j+2]=x*.861-outward;
      const a=-nz/(.994-(t>0?u*.96:0));
      const vec=new T.Vector3(a,ny/.995,(nx-a*(u>0?t*.96:0))/.861).normalize();
      n[j]=vec.x;n[j+1]=vec.y;n[j+2]=vec.z;
    }
    geom.setAttribute('position',new T.Float32BufferAttribute(xyz,3));
    geom.setAttribute('normal',new T.Float32BufferAttribute(n,3));
    geom.setAttribute('uv',new T.Float32BufferAttribute(uv,2));
    geom.setIndex(indices);
    geom.computeBoundingBox();
    console.log(name,indices.length/3,geom.boundingBox.min,geom.boundingBox.max);
    pieces.push({name,geom});
  }
  return pieces;
}

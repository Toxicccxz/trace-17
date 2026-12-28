// Deterministic hardwoods. Branch collars, flutes and the entire crown are geometry.
// Export in metres. Call node tools/trees.mjs path/to/three
import {pathToFileURL} from 'node:url';
import {resolve} from 'node:path';
import {writeFile,mkdir} from 'node:fs/promises';
const path = pathToFileURL(resolve(process.argv[2] || 'node_modules/three')+'/');
const T=await import(new URL('build/three.module.js',path));
const {GLTFExporter}=await import(new URL('examples/jsm/exporters/GLTFExporter.js',path));
globalThis.FileReader=class { async readAsArrayBuffer(b){ this.result=await b.arrayBuffer(); this.onloadend() } };
const out=new URL('../assets/canopy/',import.meta.url);
await mkdir(out,{recursive:true});
const {cos,sin,PI,abs}=Math, V=(...v)=>new T.Vector3(...v), up=V(0,1,0);
let seed=807,wood,leaves,lite=false;
const r=(a=0,b=1)=>a+(b-a)*((seed=(Math.imul(1664525,seed)+1013904223)>>>0)/4294967296);
const dir=(a,y=0)=>V(cos(a),y,sin(a)).normalize();
const move=(p,d,l)=>p.clone().addScaledVector(d,l);
const random=()=>dir(r(0,6.28),r(-1,1));
class Batch{
  pos=[];uv=[];n=[];ix=[];
  v(p,n,u,v){this.pos.push(...p.toArray());this.n.push(...n.toArray());this.uv.push(u,v);return this.pos.length/3-1;}
  mesh(name){
    const g=new T.BufferGeometry();
    for (let [k,v,l] of [['position',this.pos,3],['normal',this.n,3],['uv',this.uv,2]])g.setAttribute(k,new T.Float32BufferAttribute(v,l));
    g.setIndex(this.ix);
    const obj=new T.Mesh(g,new T.MeshStandardMaterial({side:T.DoubleSide}));obj.name=name;
    console.log(name,this.ix.length/3);
    return obj;
  }
}
// Parallel transport avoids seams at junctions and tight changes of direction.
function limb(points,radius,end,n,trunk=false){
  if (trunk || (radius>.078 && points.length>6)) {
    const curve=new T.CatmullRomCurve3(points);
    points=curve.getPoints((points.length-1)*3);
  }
  let w=dir(r(0,6.28)),v=r(),u=r(),prev;
  for(let j=0;j<points.length;j++){
    const p=points[j],t=j/(points.length-1),b=points[Math.min(j+1,points.length-1)].clone().sub(points[Math.max(0,j-1)]).normalize();
    if(j)v+=p.distanceTo(points[j-1])*.92;
    if(!j&&Math.abs(b.dot(w))>.95)w=up.clone();
    let z=b.clone().cross(w).normalize(); w=z.clone().cross(b).normalize();
    let R=(radius*Math.pow(1-t,.77)+end*t)*(1+.30*Math.exp(-t*15));
    if(trunk)R*=1+.48*Math.exp(-Math.max(0,p.y)*4);
    let start=wood.pos.length/3;
    for(let i=0;i<=n;i++){
      let a=i/n*2*PI,d=w.clone().multiplyScalar(cos(a)).addScaledVector(z,sin(a));
      const flute=sin(a*5+t*1.8)*.073+sin(a*9+t*4)*.045;
      wood.v(move(p,d,R*(1+flute)),d,u+i/n*(radius>.15?1.5:radius>.07?.6:.27),v);
      if(i&&j){let a0=prev+i,b0=start+i;wood.ix.push(a0-1,a0,b0, a0-1,b0,b0-1);}
    }
    prev=start;
  }
}
function spray(p,d,tint,count){
  // Each leaf has a different pitch, fold, radius and crown-normal blend.
  const axis=random().cross(d).normalize();
  let phase=r(0,6);
  for(let i=0;i<count;i++){
    let yaw=phase+i*2.4, stem=axis.clone().applyAxisAngle(d,yaw).addScaledVector(d,r(.12,1.35)).normalize();
    let base=move(p,d,r(-.21,.21)),L=lite?r(.105,.163):r(.062,.123);
    base.addScaledVector(stem,r(.008,.14));
    const mid=move(base,stem,L*.48),side=stem.clone().cross(random()).normalize();
    const tip=move(base,stem,L);tip.y-=r(.014,.054);
    const normal=stem.clone().cross(side);if(normal.y<0)normal.negate();
    const crown=V(mid.x,mid.y-5,mid.z).normalize();
    const nn=normal.addScaledVector(crown,1.15).addScaledVector(up,.45).normalize();
    const shade=Math.min(1,Math.max(.05,(mid.y-2.8)*.103+Math.hypot(mid.x,mid.z)*.074+r(-.19,.13)));
    const width=L*r(.185,.32);
    if(lite) {
      const v=leaves.v(move(base,stem,-.028),nn,tint,shade*.6);
      leaves.v(move(mid,side,width*1.61),nn,tint,shade);
      leaves.v(move(tip,stem,.028),nn,tint,shade);
      leaves.v(move(mid,side,-width*1.61),nn,tint,shade);
      leaves.ix.push(v,v+1,v+2,v,v+2,v+3);
      continue;
    }
    let id=leaves.v(base,nn,tint,shade*.48);
    const fold=move(mid,normal,L*.078);
    leaves.v(fold,nn,tint,shade*.85);
    leaves.v(tip,nn,tint,shade);
    for(const s of [-1,1]){
      let e=s===-1?id+3:id+5;
      let outer=nn.clone().addScaledVector(side,s*.12).normalize();
      leaves.v(move(base.clone().lerp(mid,.54),side,width*s*.86),outer,tint,shade*.76);
      leaves.v(move(mid.clone().lerp(tip,.28),side,width*s*.97),outer,tint,shade);
      leaves.ix.push(id,e,id+1,e,e+1,id+1,e+1,id+2,id+1);
    }
  }
}
function grow(p,d,L,R,depth,thin){
  const steps=(lite?[2,3,4,7]:[3,4,6,9])[depth],pts=[p],tilt=random(),sway=r(-.42,.4);
  for(let i=1;i<=steps;i++){
    let v=d.clone().addScaledVector(tilt,sway*Math.cos(i/steps*PI)).addScaledVector(random(),.31);
    v.y+=i/steps*.23;
    pts.push(move(pts.at(-1),v.normalize(),L/steps));
  }
  limb(pts,R,depth>1?R*.25:.002,(lite?[3,3,5,8]:[3,4,7,12])[depth]);
  let angle=r(0,6.28),tone=r();
  if(depth){
    const forks=(lite?[0,4,4,6]:[0,5,5,7])[depth];
    for(let i=0;i<forks;i++){
      const t=(i+1)/forks,k=Math.ceil(steps*(.09+.91*t));
      const forward=pts[k].clone().sub(pts[k-1]).normalize();
      const side=dir(angle+2.399*i,r(-.55,.95));
      let b=forward.multiplyScalar(.72).addScaledVector(side,r(.66,1.3)).addScaledVector(up,r(-.04,.36)).normalize();
      grow(pts[k],b,L*r(.42,.63)*(1.1-.20*t),R*(.51-.18*t),depth-1,thin);
    }
  }else if(r()>thin){
    for(let j=1;j<=steps;j++)spray(pts[j],d,Math.min(1,.74*tone+.26*r()),lite?7:j===steps?13:9);
  }
}
async function tree(name,h,width,sparse){
  wood=new Batch();leaves=new Batch();
  const trunk=[V(0,-.17,0),V(0,.08,0),V(-.01,.34,.01),V(.03,.75,0)];
  for(let i=0;i<14;i++)trunk.push(move(trunk.at(-1),dir(r(0,6.28),r(2,8)),h/14));
  limb(trunk,.274,.031,26,true);
  for(let i=0;i<8;i++){
    const d=dir(i*.79+r(-.35,.35));
    limb([V(0,.57,0),move(V(0,.19,0),d,.21),move(V(0,.01,0),d,.40),move(V(0,-.10,0),d,r(.50,.72))],.132,.028,9);
  }
  for(let i=0;i<15;i++){
    const k=7+Math.floor(i*10/14);
    const v=dir(i*2.399+r(-.43,.43),r(.1,.85)+i*.078);
    grow(trunk[k],v,width*r(.84,1.20)*(1-i*.024),.127-i*.00495,3,sparse);
  }
  const scene=new T.Group();scene.add(wood.mesh('Boughs'),leaves.mesh('Canopy'));
  const glb=await new GLTFExporter().parseAsync(scene,{binary:true});
  await writeFile(new URL(name+'.glb',out),Buffer.from(glb));
}
await tree('maple',6.7,3.15,.08);
await tree('elm',8.2,2.74,.31);
await tree('ash',5.7,2.62,.67);
lite=true;
await tree('grove',7.45,3.03,.10);
await tree('copse',6.55,3.42,.27);


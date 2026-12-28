// North American walnut casework, local Y up and +Z toward the seating.
// node tools/lounge.mjs <three r180 package directory>
import {readFile, writeFile, mkdir} from 'node:fs/promises';
import {pathToFileURL} from 'node:url';
import {resolve} from 'node:path';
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
const dir=new URL('../assets/lounge/',import.meta.url);
await mkdir(dir,{recursive:true});
globalThis.FileReader=class { async readAsArrayBuffer(blob){this.result=await blob.arrayBuffer();this.onloadend();} };
const palette={
  walnut:[0x805135,.37], burl:[0x8d6243,.36], espresso:[0x4e3727,.42], maple:[0xba8a54,.36],
  bronze:[0x826544,.39,.81], brass:[0xc49b61,.28,.8], aluminum:[0xb6b2ab,.33,.69],
  rubber:[0x16191a,.81], enamel:[0x2a2928,.26,.37], dial:[0x1d302e,.16,.26],
  glow:[0xf9e8b6,.42,0,0xe1ac5c], paper:[0xcfbfa1,.85], parchment:[0xeee0c8,.73],
  vermilion:[0x9a482e,.63], mustard:[0xc19043,.58], ink:[0x192835,.6],
  pine:[0x435c52,.63], maroon:[0x5b2723,.57]
};
const X=[1,0,0],Y=[0,1,0],Z=[0,0,1],pi=Math.PI,tau=2*pi,S=[-1,1];
const V=v=>new T.Vector3(...v);
const axis=(a,b)=>new T.Quaternion().setFromUnitVectors(V(a),V(b).normalize());
const quat=r=>r.isQuaternion?r:new T.Quaternion().setFromEuler(new T.Euler(...r));
const mats=new Map();
let frame=new T.Matrix4(),seed=117;
const rnd=()=>((seed=(Math.imul(seed,1664525)+1013904223)>>>0)/4294967296);
function group(p,r,fn) {
  const save=frame;
  frame=save.clone().multiply(new T.Matrix4().compose(V(p),quat(r),V([1,1,1])));
  fn();
  frame=save;
}
// UVs are metres in each board's local coordinates. V follows its longest
// dimension, even on tilted legs. End cuts get a separate projection.
function boardUV(g,along,phase) {
  const {position,normal}=g.attributes;
  const uv=[];
  for(let i=0;i<position.count;i++){
    const p=[position.getX(i),position.getY(i),position.getZ(i)];
    const across=(along+1)%3, edge=(along+2)%3;
    const a=along===0?normal.getX(i):along===1?normal.getY(i):normal.getZ(i);
    const u=p[edge]+p[across];
    const v=Math.abs(a)>.999?p[edge]-p[across]:p[along];
    uv.push(u+phase,v+.36);
  }
  g.setAttribute('uv',new T.Float32BufferAttribute(uv,2));
}
function part(m,g,p=[0,0,0],r,grain=0,phase) {
  assert(palette[m],m);
  if(!g.attributes.normal)g.computeVertexNormals();
  const wood=['walnut','espresso','burl','maple'].includes(m);
  if(wood && grain!==null)boardUV(g,grain,phase??rnd()*1.29);
  if(!wood)g.deleteAttribute('uv');
  if(r)g.applyQuaternion(quat(r));
  g.translate(...p).applyMatrix4(frame);
  if(!g.index)g=mergeVertices(g,.000001);
  if(!mats.has(m))mats.set(m,[]);
  mats.get(m).push(g);
}
function box(m,p,d,b=0,r,grain=d.indexOf(Math.max(...d)),phase) {
  part(m,b?new RoundedBoxGeometry(...d,b>.006?2:1,Math.min(.49*Math.min(...d),b)):new T.BoxGeometry(...d),p,r,grain,phase);
}
function spin(m,p,profile,a=Y,n=28) {
  const geo=new T.LatheGeometry(profile.map(([h,r])=>new T.Vector2(r,h)),n);
  part(m,geo,p,axis(Y,a),1);
}
const cyl=(m,p,r,h,a=Y,n=28)=>part(m,new T.CylinderGeometry(r,r,h,n),p,axis(Y,a),1);
const ring=(m,p,d,r,a=Y,n=36)=>part(m,new T.TorusGeometry(d,r,6,n),p,axis(Z,a));
const rod=(m,a,b,r,n=16)=>cyl(m,V(a).lerp(V(b),.5).toArray(),r,V(b).distanceTo(V(a)),V(b).sub(V(a)).toArray(),n);
function label(m,text,p,width,h,flat=false) {
  const g=new TextGeometry(text,{font,size:h,depth:.00016,curveSegments:2,bevelEnabled:false});
  g.center();g.computeBoundingBox();g.scale(width/(g.boundingBox.max.x-g.boundingBox.min.x),1,1);
  part(m,g,p,flat?[-pi/2,0,0]:undefined);
}
function outline(w,d,r) {
  const v=[];
  for(let c=0;c<4;c++)for(let k=0;k<=10;k++){
    const t=pi*.5*(c+k/10);
    v.push([(c===0||c===3?1:-1)*(w/2-r)+Math.cos(t)*r,(c<2?1:-1)*(d/2-r)+Math.sin(t)*r]);
  }
  return v;
}
// Routed, radiused edges are built from concentric perimeter loops.
function cap(m,w,d,r,y,sections) {
  const g=new T.BufferGeometry(),v=[],uv=[],ix=[];
  for(const [h,inset] of sections){
    const pts=outline(w-2*inset,d-2*inset,Math.max(.002,r-inset));
    const count=pts.length,base=v.length/3;
    for(let i=0;i<count;i++){
      const [x,z]=pts[i];
      v.push(x,y+h,z);uv.push(z+h+.672,x+.873);
      if(!base)continue;
      const a=base+i,b=base+(i+1)%count;
      ix.push(a-count,a,b-count,b-count,a,b);
    }
  }
  // Separate end caps keep the flat top's normals strictly vertical.
  for(const s of S){
    const [h,inset]=s===1?sections.at(-1):sections[0];
    const pts=outline(w-2*inset,d-2*inset,Math.max(.002,r-inset));
    const c=v.length/3;
    v.push(0,y+h,0);uv.push(.672,.873);
    pts.forEach(([x,z],i)=>{
      v.push(x,y+h,z);uv.push(.672+z,.873+x);
      const a=c+i+1,b=c+1+(i+1)%pts.length;
      ix.push(...(s===1?[c,b,a]:[c,a,b]));
    });
  }
  g.setAttribute('position',new T.Float32BufferAttribute(v,3));
  g.setAttribute('uv',new T.Float32BufferAttribute(uv,2));
  g.setIndex(ix);
  part(m,g,[0,0,0],undefined,null);
}
function stringing(w,d,r,y,breadth,m) {
  const outer=outline(w,d,r),inner=outline(w-2*breadth,d-2*breadth,r-breadth);
  const g=new T.BufferGeometry(),v=[],ix=[],uv=[];
  for(let i=0;i<outer.length;i++){
    for(const [x,z] of [outer[i],inner[i]]){
      v.push(x,y,z);uv.push(.32+z,.08+x);
    }
    const a=2*i,b=2*((i+1)%outer.length);
    ix.push(a,a+1,b,b,a+1,b+1);
  }
  g.setAttribute('position',new T.Float32BufferAttribute(v,3));
  g.setAttribute('uv',new T.Float32BufferAttribute(uv,2));
  g.setIndex(ix);part(m,g,[0,0,0],undefined,null);
}
function top(w,d,r,y){
  cap('walnut',w,d,r,y,[[-.042,.026],[-.041,.021],[-.028,.006],[-.024,.002],[-.019,0],[-.007,0],[-.004,.0007],[-.001,.003],[0,.006]]);
  cap('espresso',w-.073,d-.066,r-.027,y-.042,[[-.012,.004],[-.01,0],[-.004,0],[0,.002]]);
  stringing(w-.056,d-.056,r-.023,y+.00024,.004,'espresso');
  stringing(w-.065,d-.065,r-.027,y+.00024,.0024,'maple');
}
function legs(ax,az,h,spread) {
  for(const x of S)for(const z of S) {
    const foot=[x*(ax+spread),.007,z*(az+spread*.67)];
    const upper=[x*ax,h+.005,z*az];
    const diff=V(upper).sub(V(foot));
    const L=diff.length();
    cyl('rubber',[foot[0],.004,foot[2]],.016,.008);
    group(foot,axis(Y,diff.toArray()),()=>{
      spin('bronze',[0,0,0],[[0,0],[0,.015],[.002,.018],[.013,.019],[.025,.02],[.027,.019],[.027,0]]);
      ring('brass',[0,.024,0],.0195,.00095);
      spin('walnut',[0,0,0],[[.026,.018],[.028,.019],[L*.48,.024],[L-.044,.033],[L-.033,.035],[L-.021,.034],[L-.016,.031],[L,.032],[L,0]]);
      ring('espresso',[0,L-.027,0],.034,.0012);
      cyl('espresso',[0,L-.008,0],.042,.017);
    });
  }
}
function pull(x,y,z,w=.156){
  // Turned backplates, brass mounting posts, faceted dark spindle.
  for(const s of S){
    const u=x+s*w*.5;
    spin('bronze',[u,y,z],[[0,0],[0,.016],[.002,.016],[.004,.013],[.006,.009],[.022,.007],[.024,0]],Z);
    ring('brass',[u,y,z+.003],.013,.001,Z,20);
    cyl('brass',[u,y,z+.026],.009,.021,X);
    cyl('bronze',[u+s*.01,y,z+.026],.007,.003,X);
  }
  spin('espresso',[x,y,z+.026],[[-w/2+.008,.008],[-w*.32,.009],[0,.01],[w*.32,.009],[w/2-.008,.008]],X,12);
}
function drawer(x,y,z,w,h,i){
  box('burl',[x,y,z-.013],[w,h,.026],.004,undefined,0,.29+i*.212);
  for(const s of S){
    box('walnut',[x+s*(w/2-.013),y,z+.001],[.021,h-.008,.012],.003,undefined,1);
    box('walnut',[x,y+s*(h/2-.012),z+.001],[w-.045,.019,.012],.003);
  }
  pull(x,y,z);
}
function book(p,w,d,h,a,cover,title){
  group(p,[0,a,0],()=>{
    box('paper',[0,h*.5,0],[w-.007,h-.005,d-.007],.0017);
    for(const y of [.0014,h-.0014])box(cover,[0,y,0],[w,.0028,d],.001);
    box(cover,[0,h*.5,d*.5-.003],[w,h,.009],.004);
    for(const s of S)for(const t of [.011,.015])box('mustard',[s*(w/2-t),h*.5,d/2+.0017],[.001,h*.86,.0003]);
    label('parchment',title,[0,h*.5,d/2+.00195],w*.65,h*.285);
    for(let i=1;i<8;i++)box('parchment',[(w-.007)*.5,.003+(h-.006)*i/9,0],[.0005,.0004,d-.012]);
  });
}
function magazine(p,a,upper){
  group(p,[0,a,0],()=>{
    const w=.207,d=.273;
    box('paper',[0,.003,0],[w,.006,d],.001);
    box(upper?'pine':'maroon',[0,.0063,0],[w,.00062,d]);
    box(upper?'pine':'maroon',[-w*.5,.0033,0],[.0026,.0066,d],.0012);
    if(!upper)return;
    // A faded, screen-printed travel quarterly with a lake and a setting sun.
    box('parchment',[0,.00681,.015],[.184,.00032,.164]);
    cyl('vermilion',[.026,.00719,-.009],.046,.0004,Y,48);
    for(let i=0;i<16;i++){
      const len=.171-rnd()*.028;
      box(i%4===0?'pine':'ink',[rnd()*.009-.004,.00764,.02+i*.0047],[len,.00039,.004-i*.00009]);
    }
    for(const x of [-.069,-.058,-.039,-.028]){
      const h=.036+rnd()*.022;
      for(let i=0;i<9;i++)box('ink',[x,.0079,.022-h*i/9],[.021-i*.00245,.00025,h/8]);
    }
    label('parchment','LAKELAND',[0,.00698,-.102],.181,.028,true);
    label('parchment','THE ISLANDS OF ERIE',[0,.00698,.113],.155,.009,true);
    label('mustard','VOL. 16    /    AUTUMN',[0,.00698,-.079],.115,.0047,true);
  });
}
function coffee(){
  top(1.57,.79,.066,.524);
  legs(.599,.267,.352,.071);
  // Floating drawer apron and open magazine rack.
  box('espresso',[0,.409,0],[1.374,.122,.618],.005);
  box('walnut',[0,.354,0],[1.396,.025,.656],.009);
  for(const s of S){
    box('walnut',[s*.678,.417,0],[.034,.117,.658],.005);
    box('walnut',[s*.488,.416,.319],[.336,.1,.024],.004);
    box('walnut',[0,.168,s*.236],[1.283,.032,.035],.005);
    box('espresso',[s*.636,.168,0],[.035,.032,.593],.005);
  }
  drawer(0,.416,.334,.629,.098,0);
  for(let i=-4;i<=4;i++)box('walnut',[0,.191,i*.051],[1.23,.016,.044],.004);
  book([-.218,.199,.053],.285,.206,.037,.047,'maroon','FIELD GUIDE');
  book([-.198,.236,.081],.236,.164,.029,-.088,'ink','NORTH SHORE');
  book([.235,.199,.054],.269,.189,.036,-.046,'pine','WOODLANDS');
  // Clear the shared evidence at (-.26,-.13) and (+.27,+.166).
  magazine([-.529,.524,.104],.116,false);
  magazine([-.514,.53065,.086],-.127,true);
}
function receiver(){
  // Late-1970s brushed-aluminium FM receiver, tuning scale and milled knobs.
  const w=.469;
  for(const s of S)for(const t of S)cyl('rubber',[s*.185,.008,t*.126],.023,.016);
  box('enamel',[0,.092,0],[w,.153,.339],.006);
  for(const s of S)box('walnut',[s*.235,.092,0],[.014,.154,.344],.003);
  box('aluminum',[0,.092,.171],[w-.016,.146,.01],.003);
  box('enamel',[0,.122,.177],[.432,.06,.005],.002);
  box('dial',[-.043,.122,.18],[.326,.051,.003]);
  for(let i=0;i<=49;i++){
    const x=-.19+i*.006;
    box('glow',[x,.122,.182],[.0006,i%5?.005:.01,.0005]);
    if(i%10===0)label('paper',String(88+i*.4),[x,.134,.1822],.014,.005);
  }
  box('vermilion',[-.094,.123,.183],[.001,.044,.001]);
  label('paper','STEREO',[.166,.122,.181],.062,.008);
  for(const [x,r] of [[-.187,.012],[-.098,.016],[-.04,.016],[.018,.016],[.086,.019],[.17,.031]]){
    cyl('enamel',[x,.057,.178],r+.003,.005,Z);
    cyl('aluminum',[x,.057,.19],r,.022,Z);
    ring('enamel',[x,.057,.201],r*.92,.0006,Z,24);
    box('rubber',[x,.057+r*.72,.2014],[.001,.32*r,.001]);
  }
  cyl('glow',[-.151,.055,.178],.0028,.005,Z,12);
}
function cabinet(){
  top(1.74,.59,.043,.95);
  legs(.706,.188,.236,.047);
  box('walnut',[0,.245,0],[1.669,.048,.532],.007);
  box('espresso',[0,.564,-.247],[1.636,.611,.022],.002);
  for(const s of S){
    box('walnut',[s*.814,.578,0],[.042,.64,.533],.005,undefined,1);
    box('espresso',[s*.286,.576,0],[.029,.639,.52],.003,undefined,1);
    box('espresso',[s*.549,.578,.206],[.494,.62,.064],.006);
  }
  for(let i=0;i<3;i++)drawer(.545,.374+i*.208,.269,.481,.199,i);
  // The tambour shutter's individual flutes have separate grain offsets.
  for(let i=0;i<22;i++)box('walnut',[-.778+i*.0202,.581,.25],[.0194,.612,.027],.006,undefined,1);
  box('burl',[-.329,.581,.252],[.043,.612,.03],.006,undefined,1);
  group([-.331,.583,.267],[0,0,pi*.5],()=>pull(0,0,0));
  box('walnut',[0,.564,0],[.555,.029,.513],.004);
  group([0,.5785,.066],[0,0,0],receiver);
  book([-.113,.269,.119],.242,.192,.048,.041,'ink','HISTORY');
  book([-.103,.317,.106],.258,.169,.037,-.066,'pine','AMERICA');
  book([-.093,.354,.121],.208,.164,.03,.046,'vermilion','THE LAKES');
  for(let i=0;i<8;i++){
    const x=.047+i*.027,h=.211+.043*rnd(),z=.12+.014*rnd();
    const m=['pine','ink','maroon','mustard','espresso'][i%5];
    box('paper',[x,.269+h/2,z],[.021,h-.004,.15],.001);
    for(const s of S)box(m,[x+s*.011,.269+h/2,z],[.002,h,.161]);
    box(m,[x,.269+h/2,z+.079],[.024,h,.006],.003,undefined,1);
    for(const t of [.015,.022,h-.02])box('mustard',[x,.269+t,z+.0825],[.021,.002,.0006]);
    box('parchment',[x,.269+h*.63,z+.0825],[.015,.048,.0005]);
  }
  // A trailing power cord disappears behind the back panel.
  const path=[[.22,.258,-.236],[.25,.097,-.21],[.306,.018,-.199],[.347,.006,-.197],[.451,.006,-.21],[.566,.006,-.226],[.698,.006,-.29],[.737,.018,-.314],[.733,.11,-.327],[.687,.343,-.231]].map(V);
  part('rubber',new T.TubeGeometry(new T.CatmullRomCurve3(path),36,.004,8));
}
async function emit(name,build){
  build();
  const scene=new T.Group();
  let count=0;
  for(const [key,parts] of mats){
    const geo=mergeGeometries(parts);
    for(const a of Object.values(geo.attributes))assert(a.array.every(Number.isFinite));
    count+=geo.index.count/3;
    const [color,roughness,metalness=0,emissive=0]=palette[key];
    const mat=new T.MeshStandardMaterial({name:key,color,roughness,metalness,emissive});
    const mesh=new T.Mesh(geo,mat);mesh.name=key;scene.add(mesh);
  }
  const bounds=new T.Box3().setFromObject(scene);
  assert(Math.abs(bounds.min.y)<.0001&&bounds.max.y<1&&bounds.max.x<.9&&bounds.min.x>-.9,JSON.stringify(bounds));
  const data=await new GLTFExporter().parseAsync(scene,{binary:true});
  await writeFile(new URL(name+'.glb',dir),Buffer.from(data));
  console.log(name,count,'triangles',mats.size,'materials',data.byteLength,'bytes',bounds);
  mats.clear();
}
await emit('cocktail',coffee);
await emit('stereo',cabinet);

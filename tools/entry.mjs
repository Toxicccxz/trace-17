// Rebuild the three entry assemblies with Node 22 and three 0.180.
// node tools/entry.mjs [path-to-three]   (defaults to a local npm install)
import {readFile, writeFile, mkdir} from 'node:fs/promises';
import {resolve} from 'node:path';
import {pathToFileURL} from 'node:url';
import assert from 'node:assert/strict';
const lib = pathToFileURL(resolve(process.argv[2] || 'node_modules/three') + '/');
const load = path => import(new URL(path, lib));
const T = await load('build/three.module.js');
const {RoundedBoxGeometry} = await load('examples/jsm/geometries/RoundedBoxGeometry.js');
const {TextGeometry} = await load('examples/jsm/geometries/TextGeometry.js');
const {FontLoader} = await load('examples/jsm/loaders/FontLoader.js');
const {GLTFExporter} = await load('examples/jsm/exporters/GLTFExporter.js');
const {mergeGeometries} = await load('examples/jsm/utils/BufferGeometryUtils.js');
const face = new FontLoader().parse(JSON.parse(await readFile(
  new URL('examples/fonts/gentilis_bold.typeface.json',lib),'utf8')));
const out = new URL('../assets/entry/',import.meta.url);
await mkdir(out,{recursive:true});
globalThis.FileReader = class {
  async readAsArrayBuffer(blob) { this.result=await blob.arrayBuffer(); this.onloadend(); }
};

// Work in millimetres. Parts sharing a finish become a single indexed surface.
const finishes = {
  brass:[0xbb8a4d,.34,.79], worn:[0xd4ad69,.27,.82], umber:[0x79532c,.48,.67],
  joint:[0x241913,.59,.38], black:[0x121518,.61,.09], iron:[0x292725,.42,.61],
  enamel:[0x223632,.3,.34], zinc:[0x91887b,.41,.73], casing:[0xe7dfcf,.54,.02],
  pearl:[0xffeed4,.24,.03], lamp:[0xffdfab,.2,.03,0xffb259], lens:[0x132833,.11,.37],
};
let bins = new Map();
const vec = p => new T.Vector3(...p);
const Y=[0,1,0], F=[0,0,1], B=[0,0,-1], X=[1,0,0];
const axis = (d,base=Y) => new T.Quaternion().setFromUnitVectors(vec(base),vec(d).normalize());
const offset = (p,d,f) => vec(p).addScaledVector(vec(d),f).toArray();
function push(m,g,p=[0,0,0],q) {
  if (q) q.isQuaternion ? g.applyQuaternion(q) : g.applyQuaternion(new T.Quaternion().setFromEuler(new T.Euler(...q)));
  g.translate(...p);
  g.scale(.001,.001,.001);
  for (const attr of Object.keys(g.attributes)) if (attr!=='position' && attr!=='normal') g.deleteAttribute(attr);
  if (!g.index) g.setIndex(Array.from({length:g.attributes.position.count},(_,i)=>i));
  if (!bins.has(m)) bins.set(m,[]);
  bins.get(m).push(g);
}
const box = (m,p,s,r=0,q=null) => push(m, r ? new RoundedBoxGeometry(...s,1,r) : new T.BoxGeometry(...s),p,q);
const turn = (m,p,d,profile,n=36) => push(m,new T.LatheGeometry(profile.map(([a,r])=>new T.Vector2(r,a)),n),p,axis(d));
const cyl = (m,p,d,r,l,n=24) => push(m,new T.CylinderGeometry(r,r,l,n),p,axis(d));
const ring = (m,p,d,r,w,n=40) => push(m,new T.TorusGeometry(r,w,7,n),p,axis(d,F));
const tube = (m,pts,r,n=18) => push(m,new T.TubeGeometry(new T.CatmullRomCurve3(pts.map(vec)),n,r,10));
function screw(p,d,r=3.6,a=.3) {
  cyl('joint',p,d,r+.34,.67,14);
  turn('worn',p,d,[[.1,r],[.86,r],[1.17,r*.77],[1.23,0]],16);
  for(const rot of [a,a+Math.PI/2]) {
    const q=axis(d,F).multiply(new T.Quaternion().setFromAxisAngle(vec(F),rot));
    box('joint',offset(p,d,1.25),[r*1.36,r*.22,.16],0,q);
  }
}
function letters(m,txt,p,size,depth=2) {
  const g=new TextGeometry(txt,{font:face,size,depth,curveSegments:5,bevelEnabled:true,
      bevelThickness:Math.min(depth/3,.48),bevelSize:Math.min(depth/3,.48),bevelSegments:2});
  g.center();
  push(m,g,p);
}
async function bake(id) {
  const root=new T.Group();
  let triangles=0, parts=0;
  for(const [k,group] of bins) {
    const [color,roughness,metalness,emissive=0]=finishes[k];
    const mat=new T.MeshStandardMaterial({color,roughness,metalness,emissive});
    mat.name=k;
    const geo=mergeGeometries(group);
    assert(geo.attributes.position.array.every(Number.isFinite));
    assert(geo.attributes.normal.array.every(Number.isFinite));
    geo.computeBoundingBox();
    assert(geo.boundingBox.min.length()<5 && geo.boundingBox.max.length()<5);
    assert.equal(geo.index.count%3,0);
    const mesh=new T.Mesh(geo,mat);
    mesh.name=id+'_'+k;
    root.add(mesh);
    triangles+=geo.index.count/3;
    parts+=group.length;
  }
  const data=await new GLTFExporter().parseAsync(root,{binary:true});
  await writeFile(new URL(id+'.glb',out),Buffer.from(data));
  console.log(id,{triangles,parts,surfaces:bins.size,bytes:data.byteLength});
  bins.clear();
}

// Moving leaf datum at the left end of its centre plane.
for(const s of [-1,1]) {
  const d=[0,0,s];
  for(const y of [963,1118]) {
    const p=[836,y,22.5*s];
    cyl('joint',p,d,36,2);
    turn('brass',p,d,[[0,35],[2,35],[3,34.6],[4,33],[5,32],[6,31],[8,29],[9,25],[9,0]],48);
    ring('worn',offset(p,d,4),d,33,.88);
    ring('umber',offset(p,d,8.3),d,27.6,.6);
    if(s<0) for (const side of [-1,1]) screw([836+side*22,y,-31.5],d,3.1,y);
    if(y===963) {
      cyl('joint',offset(p,d,9),d,15,1);
      continue;
    }
    if(s>0) {
      turn('brass',p,d,[[9,24],[16,21],[19,17],[19,0]]);
      cyl('joint',offset(p,d,19),d,13.2,1.5);
      cyl('worn',offset(p,d,20),d,11.6,2.3);
      cyl('umber',offset(p,d,21),d,7.9,1);
      cyl('brass',offset(p,d,21.6),d,7.3,1);
      for(const [x,y1] of [[0,4],[.9,1],[0,-3]]) box('joint',[836+x,y+y1,44.62],[2.35,4.6,.24]);
    } else {
      cyl('joint',offset(p,d,9),d,13,2);
      cyl('brass',offset(p,d,14),d,11,9);
      box('worn',offset(p,d,23),[9,42,16],4.2);
    }
  }
  const viewer=[450,1530,22.5*s];
  turn('brass',viewer,d,[[0,13.5],[2,13.5],[4,11],[4,0]],36);
  ring('worn',offset(viewer,d,4),d,9,1);
  cyl('joint',offset(viewer,d,4),d,8,2);
  cyl('lens',offset(viewer,d,5),d,6,.9);
}
// Latch faceplates, edge bolts, kick plate and knuckles.
for(const h of [963,1118]) {
  box('brass',[900.7,h,0],[1.8,58,25],.8);
  box('joint',[901.8,h,0],[.8,29,16]);
  box('worn',[903,h,0],[3.3,24,12],1.1);
  for (const s of [-1,1]) screw([901.7,h+s*21,0],X);
}
box('umber',[450,88,23.1],[844,121,1.8],.8);
box('brass',[450,88,24.2],[841,118,1.4],.6);
for (const x of [42,246,450,654,858]) for(const y of [39,137]) screw([x,y,25],F,3.1,y+x);
for(const h of [244,1030,1820]) {
  box('brass',[18,h,-23.8],[37,99,2.8],.8);
  for(const s of [-1,0,1]) screw([s===0?15:28,h+s*36,-25.2],B,3.6,h);
  for(let i=-2;i<=2;i++) cyl(i%2?'umber':'brass',[0,h+i*20,-26],Y,6,19.3,24);
  for(const s of [-1,1]) cyl('worn',[0,h+s*51,-26],Y,6.4,3.2);
}
await bake('fittings');

// Spindle origin is also the animation pivot, one shaft through both faces.
for(const s of [-1,1]) {
  const d=[0,0,s];
  turn('brass',[0,0,0],d,[[31,0],[31,14],[35,14],[36,12],[38,11],[54,11],[61,13],[73,13],[76,11],[77,0]]);
  for(const z of [36,53]) ring('worn',[0,0,s*z],d,11.5,.72);
  tube('brass',[[0,0,s*64],[-20,-1,68*s],[-52,-3,s*70],[-88,-1,s*68],[-107,0,s*58],[-109,0,s*51]],9,36);
  cyl('umber',[-109,0,51*s],d,9,1.8);
  ring('worn',[-109,0,53*s],d,8.9,.8);
}
await bake('handles');

// Porch datum = outside face of siding, centred under the door, on the slab.
// Jamb weather strip, sill extrusion, screws, water channels and latch keeper.
for(const s of [-1,1]) {
  box('casing',[s*450,1022,-60],[21,2044,32],2);
  box('black',[s*446,1020,-76],[14,2040,3],1);
  for(const [x,w,z,r] of [[465,12,21,3],[476,7,24,2],[551,20,24,3]]) {
    box('casing',[s*x,1050,z],[w,2100,13],r);
  }
  box('casing',[s*510,70,26],[110,140,22],3);
  box('casing',[s*510,145,26],[112,14,25],3);
}
for(const [y,w,depth] of [[2064,1110,28],[2076,1110,32],[2149,1150,49]])
  box('casing',[0,y,depth/2],[w,14,depth],3);
box('casing',[0,2048,-60],[920,24,32],2);
box('black',[0,2041,-76],[911,15,3],1);
box('zinc',[0,6,-80],[919,13,244],2);
for(let k=0;k<9;k++) box('zinc',[0,13,34-k*8],[917,3,3],1);
for(const x of [-395,0,395]) screw([x,12.6,-48],Y);
box('joint',[0,14,-65],[916,6,9],1);
for(const y of [963,1118]) {
  box('brass',[457,y,-107],[3,73,55],1);
  box('joint',[455,y,-101],[1,32,17]);
  for(const s of [-1,1]) screw([455.5,y+28*s,-103],[-1,0,0]);
}

// Ceramic bell, inset illuminated button and a die-cast house number.
box('iron',[511,1255,28],[42,111,15],5);
box('brass',[511,1255,36],[39,107,5],2);
for(const y of [1215,1295]) screw([511,y,38.5],F,3);
ring('umber',[511,1255,39],F,14,2);
cyl('lamp',[511,1255,40],F,12,4);
cyl('pearl',[511,1255,43],F,10,4);
const plaque=[-914,1435,23];
for(const [m,w,h,z,d] of [['iron',482,198,10,21],['brass',476,192,21,8],['enamel',463,179,26,5]])
  box(m,[plaque[0],plaque[1],z],[w,h,d],d/2.5);
for(const s of [-1,1]) {
  screw([plaque[0]+s*211,plaque[1],29],F,6,s*.35);
  for(const u of [-1,1]) box('worn',[plaque[0]+s*198,plaque[1]+u*9,29],[1,3,1]);
}
letters('worn','1427',[-914,1450,32],100,6);
letters('brass','B I R C H W O O D',[-914,1373,30],15,1.8);

// Hooded lantern, turned finial, bronze cage, diffuser and hanging bracket.
const lampX=790;
box('iron',[lampX,1640,17],[91,258,38],12);
for(const s of [-1,1]) screw([lampX,1640+s*106,36],F,4);
tube('iron',[[lampX,1710,18],[lampX,1840,51],[lampX,1870,142],[lampX,1822,181]],10,36);
const foot=[lampX,1486,181];
turn('iron',foot,Y,[[-75,0],[-72,7],[-64,12],[-58,10],[-48,5],[-36,14],[-33,30],[-25,31],[-21,65],[-11,92],[0,92],[0,0]],8);
turn('lamp',foot,Y,[[3,0],[3,69],[212,86],[212,0]],8);
turn('iron',foot,Y,[[204,0],[204,97],[218,97],[224,119],[229,119],[236,108],[285,44],[287,35],[295,26],[301,26],[307,12],[308,0]],8);
turn('brass',foot,Y,[[307,0],[307,15],[312,16],[317,8],[337,8],[337,0]]);
for(let k=0;k<8;k++) {
  const pt=(y,r)=>[lampX+Math.cos(Math.PI*k/4)*r,1486+y,181+Math.sin(Math.PI*k/4)*r];
  tube('iron',[pt(-4,76),pt(80,83),pt(210,93)],5,4);
}
for(const h of [0,199]) cyl('iron',offset(foot,Y,h),Y,h?95:81,13,8);
// Stepped caps and a pair of curved cast-iron braces under the porch header.
for(const s of [-1,1]) {
  const x=1490*s-10;
  for(const [y,w,h] of [[132,182,24],[149,170,10],[1820,165,22],[1844,190,25],[1885,203,60],[1927,228,26]])
    box('casing',[x,y,1650],[w,h,w],4);
  const p=(u,y)=>[x-u*s,y,1650];
  tube('iron',[p(66,1485),p(125,1705),p(264,1862),p(460,1940)],11,30);
  ring('iron',p(160,1845),F,79,8);
  box('iron',p(75,1640),[10,344,45],2);
  box('iron',p(306,1937),[377,9,45],2);
}
await bake('porch');

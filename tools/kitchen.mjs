// Node 22. Pass a local three@0.180.0 package directory as the first argument.
// Models are in metres, Y-up. Generate once, then Godot runs entirely offline.
import { readFile, writeFile, mkdir } from 'node:fs/promises';
import { pathToFileURL } from 'node:url';
import { resolve } from 'node:path';
import assert from 'node:assert/strict';

const pkg=pathToFileURL(resolve(process.argv[2] || 'node_modules/three')+'/');
const mod=path=>import(new URL(path,pkg).href);
const T=await mod('build/three.module.js');
const addon=path=>mod('examples/jsm/'+path+'.js');
const {GLTFExporter}=await addon('exporters/GLTFExporter');
const {mergeGeometries,mergeVertices}=await addon('utils/BufferGeometryUtils');
const {RoundedBoxGeometry}=await addon('geometries/RoundedBoxGeometry');
const {TextGeometry}=await addon('geometries/TextGeometry');
const {FontLoader}=await addon('loaders/FontLoader');
const font=new FontLoader().parse(JSON.parse(await readFile(new URL('examples/fonts/helvetiker_regular.typeface.json',pkg),'utf8')));
const out=new URL('../assets/kitchen/',import.meta.url);
await mkdir(out,{recursive:true});
globalThis.FileReader=class { async readAsArrayBuffer(b){ this.result=await b.arrayBuffer(); this.onloadend() } };
const finishes={
  ash:[0x745037,.48],walnut:[0x452d22,.44],ebony:[0x221919,.6],brass:[0xb29258,.33,.87],
  nickel:[0xbcc1c0,.25,.94],graphite:[0x252729,.43,.5],rubber:[0x161619,.8],enamel:[0xede4cd,.21],
  ivory:[0xddd9c9,.5],linen:[0x927660,.92],paper:[0xefe6d3,.91],ink:[0x19222c,.71],
  sage:[0x3c5d58,.38],ochre:[0xc88826,.39],oxblood:[0x84342d,.56],wine:[0x4d0615,.1],
  glass:[0xaebfc3,.055],display:[0x131b20,.15,0,0x1e313c],letters:[0xb5d9df,.4,0,0xd6e7f0],
  filament:[0xffdaad,.75,0,0xffbe74],led:[0xf8fcff,.45,0,0xfff9ea],
};
const V=a=>new T.Vector3(...a),Y=[0,1,0],X=[1,0,0],Z=[0,0,1],pi=Math.PI,twopi=2*pi,S=[-1,1];
const Q=(a,b)=>new T.Quaternion().setFromUnitVectors(V(a),V(b).normalize());
const rot=r=>r.isQuaternion?r:new T.Quaternion().setFromEuler(new T.Euler(...r));
let xf=new T.Matrix4(), bins=new Map(),seed=1472;
const rand=()=>((seed=(Math.imul(1664525,seed)+1013904223)>>>0)/4294967296);
function local(p,r,fn){
  const old=xf;
  xf=old.clone().multiply(new T.Matrix4().compose(V(p),rot(r),V([1,1,1])));
  fn();
  xf=old;
}
function part(m,g,p=[0,0,0],r){
  assert(finishes[m],m);
  if(r) g.applyQuaternion(rot(r));
  g.translate(...p).applyMatrix4(xf);
  if(!g.getAttribute('normal')) g.computeVertexNormals();
  if(!g.userData.joinery)g.deleteAttribute('uv');
  if(!g.index)g=mergeVertices(g,.000001);
  if(!bins.has(m))bins.set(m,[]);
  bins.get(m).push(g);
}
function box(m,p,d,b=0,r){
  part(m,b?new RoundedBoxGeometry(...d,1,Math.min(b,.48*Math.min(...d))):new T.BoxGeometry(...d),p,r);
}
const spin=(m,p,profile,n=40,a=Y)=>part(m,new T.LatheGeometry(profile.map(([h,r])=>new T.Vector2(r,h)),n),p,Q(Y,a));
const cyl=(m,p,r,h,a=Y,n=28)=>part(m,new T.CylinderGeometry(r,r,h,n),p,Q(Y,a));
const ring=(m,p,r,d,a=Y,n=44)=>part(m,new T.TorusGeometry(r,d,8,n),p,Q(Z,a));
const line=(m,path,r,n=32)=>part(m,new T.TubeGeometry(new T.CatmullRomCurve3(path.map(V)),n,r,8));
const rod=(m,a,b,r,n=12)=>cyl(m,V(a).lerp(V(b),.5).toArray(),r,V(b).distanceTo(V(a)),V(b).sub(V(a)).toArray(),n);
function txt(m,s,p,h,flat=false){
  const g=new TextGeometry(s,{font,size:h,depth:.00012,bevelEnabled:false,curveSegments:3});
  part(m,g.center(),p,flat?[-pi/2,0,0]:undefined);
}
async function save(name){
  let triangles=0,parts=0;
  const scene=new T.Group();
  for(const [k,gs] of bins){
    const geometry=mergeGeometries(gs);
    for(const attr of Object.values(geometry.attributes))assert(attr.array.every(Number.isFinite));
    geometry.computeBoundingBox();
    assert(geometry.boundingBox.min.length()<15 && geometry.boundingBox.max.length()<15);
    triangles+=geometry.index.count/3;
    parts+=gs.length;
    const [color,roughness,metalness=0,emissive=0]=finishes[k];
    const material=new T.MeshStandardMaterial({name:k,color,roughness,metalness,emissive});
    if(k==='glass')Object.assign(material,{transparent:true,opacity:.24,side:T.DoubleSide});
    if(['linen','label','stripe','towel'].includes(k))material.side=T.DoubleSide;
    const mesh=new T.Mesh(geometry,material);
    mesh.name=name+'_'+k;
    scene.add(mesh);
  }
  const data=await new GLTFExporter().parseAsync(scene,{binary:true});
  await writeFile(new URL(name+'.glb',out),Buffer.from(data));
  console.log({name,parts,triangles,surfaces:bins.size,bytes:data.byteLength});
  bins.clear();
}


// Cabinet geometry is in scene space. Merge per finish to limit draw calls.
Object.assign(finishes,{
  walnut:[0x785038,.38], oak:[0x926141,.42], paint:[0xb5b9aa,.49], panel:[0xbfc3b4,.49],
  stone:[0x676661,.32], grout:[0x787771,.81], tileA:[0xd8d9cd,.24], tileB:[0xc4ccc3,.23],
  steel:[0xafb1b0,.31,.73], chrome:[0xdde1e3,.15,.89], gunmetal:[0x383735,.37,.66],
  brass:[0xc7a66b,.29,.76], black:[0x111317,.11,.19], white:[0xece5d5,.2], 
  pine:[0x264a47,.25], cork:[0xbf8956,.77], burgundy:[0x591825,.33,.27], 
  label:[0xece5cd,.73], stripe:[0xab8b52,.36,.49], velvet:[0x430414,.15],
  bottle:[0x101911,.12,.06], wine:[0x300811,.10], linen:[0xc3b499,.94], 
  frame:[0xb78f65,.45], moulding:[0x8e6747,.42], centre:[0xa67c59,.54], carcass:[0x955b37,.55],
  basin:[0xc2c5c5,.3,.83], splash:[0xddd9c7,.34], drain:[0x61584d,.48,.75],
  trim:[0x63513a,.42,.77], joint:[0x21150d,.73], satin:[0xbaa27e,.31,.75],
  screen:[0xa2d9c3,.23,0,0x62c4ad], seams:[0x9e8d75,.84], towel:[0x6e8c89,.92]
});
// The table is a solid edge-glued slab with eased edges, a beaded apron, and
// tapered turned legs. Top of cloth matches marker 09 at y=1.311.
local([-4.3,1.306,1.3],[0,0,0],()=>{
  box('oak',[0,-.023,0],[2.04,.046,1.072],.009);
  box('walnut',[0,-.05,0],[1.993,.014,1.031],.006);
  for(const sx of S){
    box('walnut',[sx*.88,-.107,0],[.035,.107,.79],.003);
    box('walnut',[0,-.107,sx*.404],[1.68,.107,.035],.003);
    box('oak',[0,-.147,sx*.422],[1.68,.008,.009],.003);
    for(const sz of S){
      box('walnut',[sx*.88,-.115,sz*.404],[.1,.143,.1],.004);
      spin('walnut',[sx*.88,0,sz*.404],[[-.806,0],[-.806,.024],[-.801,.027],[-.778,.028],[-.775,.024],[-.737,.024],[-.34,.039],[-.326,.035],[-.318,.041],[-.31,.042],[-.303,.034],[-.28,.026],[-.25,.028],[-.235,.039],[-.224,.045],[-.198,.045],[-.188,.039],[-.179,.042],[-.179,0]]);
    }
  }
});
// Soft ripples stay confined to the hem. A separate stitch and folded edge
// keep the weave from reading like a texture over a floating slab.
const clothPoint=(x,z)=>{
  const edge=Math.max(0,(Math.abs(z)-.375)*14,(Math.abs(x)-.74)*14);
  return [-4.3+x+edge*.002*Math.sin(z*35),1.31+edge*(.0017*Math.sin(21*x+z*8)+.001*Math.sin(63*x+24*z)),1.3+z+.001*edge*Math.sin(31*x)];
};
const patch=new T.PlaneGeometry(1.62,.89,126,62);
for(let i=0;i<patch.attributes.position.count;i++){
 const a=patch.attributes.position;
 a.setXYZ(i,...clothPoint(a.getX(i),-a.getY(i)));
}
patch.computeVertexNormals(); part('linen',patch);
for(const s of S){
 for(const inset of [0,.013]){
  const pts=Array.from({length:100},(_,i)=>clothPoint((i/99-.5)*(1.62-2*inset),s*(.445-inset)));
  const end=Array.from({length:50},(_,i)=>clothPoint(s*(.81-inset),(i/49-.5)*(.89-2*inset)));
  for(const path of [pts,end]){
   if(!inset)for(const q of path)q[1]-=.0014;
   line(inset?'seams':'linen',path,inset?.00048:.00195,path.length);
  }
 }
}
function glass(p,level){
 local(p,[0,0,0],()=>{
  spin('glass',[0,0,0],[[0,0],[0,.034],[.001,.037],[.002,.037],[.003,.031],[.005,.018],[.009,.008],[.015,.004],[.027,.003],[.081,.003],[.09,.005],[.094,.011],[.099,.021],[.106,.031],[.119,.04],[.134,.043],[.151,.043],[.168,.041],[.189,.036],[.202,.032],[.202,.031],[.189,.035],[.168,.04],[.151,.042],[.134,.042],[.119,.039],[.106,.03],[.099,.02],[.095,0]],64);
  for(const [h,r] of [[.202,.0315],[.001,.0365]]) ring('glass',[0,h,0],r,.00077,Y,64);
  const R=level<.134?.039+(.003*(level-.119)/.015):.04185;
  spin('wine',[0,0,0],[[.097,0],[.10,.02],[.107,.029],[.119,.0388],[Math.min(.134,level-.001),R-.0002],[level+.00086,R],[level,.036],[level,.001],[level,0]],64);
  ring('velvet',[0,level+.0004,0],R-.0005,.0006,Y,64);
 });
}
glass([-4.4,1.31,1.05],.151);
glass([-3.85,1.31,1.55],.126);
local([-4.27,1.321,1.37],[0,-.45,pi/2],()=>{
 cyl('cork',[0,0,0],.011,.048);
 cyl('velvet',[0,-.023,0],.0111,.0021);
 for(const h of [-.019,-.016,.015,.018])ring('walnut',[0,h,0],.011,.00041);
 for(let i=0;i<33;i++){
  const a=rand()*twopi;
  cyl('walnut',[Math.sin(a)*.01056,rand()*.039-.019,Math.cos(a)*.01056],.00047+rand()*.0005,.001,[Math.sin(a),0,Math.cos(a)],6);
 }
});
// Real curved lettering and gilt rules follow the radius of the glass.
local([-4.05,1.31,1.2],[0,.85,0],()=>{
 spin('bottle',[0,0,0],[[0,0],[0,.033],[.003,.037],[.009,.039],[.171,.039],[.182,.038],[.191,.035],[.196,.031],[.201,.025],[.207,.019],[.215,.015],[.228,.013],[.282,.012],[.283,.015],[.294,.015],[.296,.013],[.296,.01],[.262,.009],[.26,0]],72);
 spin('burgundy',[0,0,0],[[.241,.012],[.241,.01395],[.28,.0133],[.282,.01534],[.293,.01534],[.293,.014]]);
 for(const h of [.243,.247,.283,.293])ring('brass',[0,h,0],h>.28?.01535:.0137,.00083);
 function wrap(m,h,ht,a,r){
   part(m,new T.CylinderGeometry(r,r,ht,56,1,true,-a*.5,a),[0,h,0]);
 }
 wrap('label',.089,.114,3.45,.03928);
 for(const h of [.036,.038,.059,.139,.142]) wrap('stripe',h,.00091,3.26,.03964);
 for(const [str,h,size,mat] of [['ALDER',.118,.0118,'ink'],['C R E E K',.104,.0052,'ink'],['CABERNET SAUVIGNON',.069,.00355,'burgundy'],['2017',.049,.0062,'ink']]){
   const g=new TextGeometry(str,{font,size,depth:.00022,bevelEnabled:false,curveSegments:3}).center();
   const pos=g.attributes.position;
   for(let i=0;i<pos.count;i++){
     const a=pos.getX(i)/.0398,r=.03986+pos.getZ(i);
     pos.setXYZ(i,Math.sin(a)*r,h+pos.getY(i),Math.cos(a)*r);
   }
   g.computeVertexNormals(); part(mat,g);
 }
 for(let i=0;i<5;i++){
  const x=(i-2)*.009;
  for(let j=0;j<3;j++){
   const g=new T.ConeGeometry(.005-.0007*j,.012,8).scale(1,1,.019);
   part('pine',g,[.03976*Math.sin(x/.03976),.083+.004*j-.002*Math.abs(i-2),.03976*Math.cos(x/.03976)],[0,x/.03976,0]);
  }
 }
});

function plate(x,y,z,a){
  local([x,y,z],[0,a,0],()=>{
    spin('white',[0,0,0],[[0,0],[0,.066],[.002,.071],[.005,.079],[.013,.1],[.022,.12],[.024,.127],[.027,.126],[.028,.12],[.025,.105],[.014,.085],[.009,.068],[.008,0]],72);
    for(const [r,h,d] of [[.123,.0277,.00165],[.117,.0275,.00074],[.088,.0159,.00068]])ring('pine',[0,h,0],r,d,Y,80);
    for(const s of S)local([s*.169,0,0],[0,s<0?.06:-.045,0],()=>{
     box('steel',[0,.003,.048],[.014,.006,.111],.0029);
     box('chrome',[0,.003,.007],[.009,.004,.051],.002);
     if(s<0){
      box('chrome',[0,.005,-.028],[.021,.003,.025],.0013,[-.16,0,0]);
      for(let j=0;j<4;j++)line('chrome',[[.0055*(j-1.5),.006,-.037],[.0055*(j-1.5),.009,-.06],[.005*(j-1.5),.007,-.086]],.00154,7);
     }else{
      box('chrome',[-.004,.0017,-.052],[.018,.002,.101],.0009);
      for(let j=0;j<22;j++)box('chrome',[-.013,.0017,-.04-j*.0027],[.002,.001,.0012],0,[0,.27,0]);
     }
    });
  });
}
plate(-4.79,1.31,1.035,pi-.043);
plate(-4.68,1.31,1.558,.17);
for(const [x,z,a] of [[-4.54,1.05,-.05],[-4.94,1.53,.12]])local([x,1.31,z],[0,a,0],()=>{
  for(let k=0;k<3;k++)box('linen',[k*.003,.0016+.003*k,0],[.1,.003,.19],.0014,[0,.02*k,0]);
});
await save('supper');

// Local grain coordinates preserve end-grain on rounded corners. UV1 stores
// metres plus an offset in the source board, UV2 stores distance to the joints.
function board(m,p,d,b=.002,vertical=false) {
 const g=new RoundedBoxGeometry(...d,2,Math.min(b,.48*Math.min(...d)));
 const a=g.attributes.position,uv=g.attributes.uv;
 const edges=new T.Float32BufferAttribute(new Float32Array(a.count*2),2);
 const u=rand(),v=rand();
 for(let i=0;i<a.count;i++){
   const x=a.getX(i),y=a.getY(i),z=a.getZ(i);
   const across=x+z*.46,up=y+z*.63;
   uv.setXY(i,u+(vertical?up:across)*.88,v+(vertical?across:up)*1.03);
   edges.setXY(i,x/d[0]+.5,y/d[1]+.5);
 }
 g.setAttribute('uv1',edges);g.userData.joinery=true;part(m,g,p);
}
// Turned brass escalons with slotted screws, stepped bases and bail pulls.
function pull(x,y,z,vertical=false){
 local([x,y,z],[0,0,vertical?pi/2:0],()=>{
  for(const s of S){
   spin('trim',[s*.051,0,0],[[0,0],[0,.015],[.002,.015],[.004,.013],[.0045,.009],[.006,.007],[.009,.006],[.009,0]],32,Z);
   ring('satin',[s*.051,0,.003],.013,.0009,Z,24);
   cyl('satin',[s*.051,0,.009],.006,.01,Z,20);
   cyl('trim',[s*.051,0,.014],.004,.002,Z,16);
   box('joint',[s*.051,0,.015],[.006,.001,.0005],0,[0,0,s*.55]);
  }
  line('satin',[[-.051,0,.009],[-.049,0,.022],[-.04,0,.031],[0,0,.034],[.04,0,.031],[.049,0,.022],[.051,0,.009]],.0042,30);
  for(const s of S)ring('trim',[s*.033,0,.0325],.005,.0014,X,20);
  cyl('trim',[0,0,.034],.0062,.064,X);
 });
}
function shutter(x,y,z,w,h,side,upper){
 const b=.064;
 // Deep reveal behind the raised panel, then face frame and three beads.
 box('joint',[x,y,z-.027],[w+.004,h+.005,.006],.0015);
 if(h>.2){
  const iw=w-2*b,ih=h-2*b;
  board('centre',[x,y,z-.017],[w-.006,h-.006,.013],.002,true);
  for(const s of S){
   board('frame',[x+s*(w-b)*.5,y,z-.012],[b,h,.024],.0032,true);
   board('frame',[x,y+s*(h-b)*.5,z-.012],[iw-.0008,b,.024],.003);
  }
  // The centre panel stands off the grooves. Rounded stepped inner bevels
  // give the profile a highlight, shadow and reflected edge, even at a slant.
  for(const [off,width,depth,mat] of [[.004,.008,.009,'moulding'],[.011,.006,.006,'moulding'],[.018,.006,.004,'centre']]){
   for(const s of S){
    board(mat,[x+s*(iw*.5-off),y,z-.0105+depth*.5],[width,ih-2*off+width,depth],.002,true);
    board(mat,[x,y+s*(ih*.5-off),z-.0105+depth*.5],[iw-2*off-width,width,depth],.002);
   }
  }
  board('centre',[x,y,z-.008],[iw-.042,ih-.042,.011],.005,true);
  pull(x+side*(w*.5-.034),y+(upper?-1:1)*(h*.5-.142),z,true);
 }else{
  board('frame',[x,y,z-.014],[w,h,.021],.0048);
  board('frame',[x,y,z-.004],[w-.025,h-.024,.007],.003);
  pull(x,y,z);
 }
}
for(const [left,right,n] of [[-6.79,-5.905,2],[-5.335,-4.5,2],[-4.5,-3.5,2],[-3.5,-2.15,3]]){
 const w=(right-left)/n,c=(left+right)*.5;
 board('carcass',[c,.55,-1.57],[right-left-.003,.102,.45]);
 // The original solid base intruded into the sink. Leave a dedicated well.
 const bowl=left===-4.5;
 board('carcass',[c,bowl?.887:.978,-1.51],[right-left-.003,bowl?.582:.764,.571],.002,true);
 if(bowl)for(const s of S)board('carcass',[c+s*.45,1.268,-1.51],[.094,.184,.568],.002,true);
 board('moulding',[c,1.352,-1.188],[right-left-.001,.011,.032],.002);
 for(let i=0;i<n;i++){
  const x=left+w*(i+.5);
  shutter(x,.899,-1.196,w-.005,.586,i%2?-1:1,false);
  if(left===-4.5)continue;
  shutter(x,1.275,-1.196,w-.005,.151);
 }
 if(left===-4.5){
  // False front under the basin, where a normal drawer won't fit.
  board('frame',[c,1.275,-1.208],[.994,.152,.024],.0045);
  board('frame',[c,1.275,-1.196],[.967,.125,.009],.004);
 }
}
// The countertop is split at the basin. Its recessed floor and drain are
// visible from the player's actual viewpoint.
for(const [left,right] of [[-6.8,-5.905],[-5.335,-4.38],[-3.62,-2.15]])
 box('stone',[(left+right)*.5,1.38,-1.47],[right-left,.04,.659],.004);
for(const [z,d] of [[-1.745,.109],[-1.205,.129]])box('stone',[-4,1.38,z],[.767,.04,d],.003);
// One-piece pressed sink. Successive rounded sections form a sloping
// floor, the radius of each wall, the rolled lip and the undercut.
{
 const p=[],ix=[],steps=12,count=4*(steps+1);
 function section(x,z,r,y){
   const start=p.length/3;
   for(let i=0;i<4;i++)for(let k=0;k<=steps;k++){
     const a=(i+k/steps)*pi/2;
     p.push((x-r)*(i===0||i===3?1:-1)+Math.cos(a)*r,y,(z-r)*(i<2?1:-1)+Math.sin(a)*r);
   }
   if(start)for(let k=0;k<count;k++){
     const a=start-count+k,b=start-count+(k+1)%count;
     ix.push(a,b,a+count,b,b+count,a+count);
   }
 }
 for(const row of [
   [.052,.052,.052,1.211],[.058,.058,.058,1.210],[.065,.065,.065,1.214],
   [.129,.081,.071,1.215],[.261,.111,.080,1.218],[.315,.144,.076,1.219],
   [.331,.158,.066,1.223],[.344,.172,.061,1.231],[.352,.181,.060,1.242],
   [.357,.186,.059,1.256],[.371,.197,.054,1.382],[.373,.201,.047,1.394],
   [.376,.204,.043,1.399],[.381,.209,.042,1.403],[.387,.214,.039,1.405],
   [.401,.228,.031,1.406],[.405,.232,.031,1.405],[.406,.233,.031,1.399]
 ])section(...row);
 const g=new T.BufferGeometry();
 g.setAttribute('position',new T.Float32BufferAttribute(p,3));g.setIndex(ix);g.computeVertexNormals();
 part('basin',g,[-4,0,-1.48]);
 cyl('graphite',[-4,1.205,-1.48],.054,.009,Y,64);
 for(const [r,y,t] of [[.053,1.21,.002],[.046,1.211,.004],[.037,1.209,.003],[.024,1.208,.0015]])ring('chrome',[-4,y,-1.48],r,t,Y,56);
 for(let j=0;j<16;j++)local([-4,1.21,-1.48],[0,pi*j/8,0],()=>box('drain',[0,0,.023],[.004,.003,.032],.001));
 cyl('steel',[-4,1.21,-1.48],.012,.012);
 box('graphite',[-4,1.217,-1.48],[.016,.001,.002],0,[0,.4,0]);
}
local([-4,1.4,-1.747],[0,0,0],()=>{
 spin('chrome',[0,0,0],[[0,0],[0,.035],[.006,.035],[.011,.029],[.012,.027],[.026,.026],[.032,.024],[.133,.024],[.14,.022],[.14,0]]);
 line('chrome',[[0,.125,0],[0,.245,0],[0,.304,.034],[0,.32,.094],[0,.304,.159],[0,.255,.202],[0,.221,.205]],.015,48);
 for(const y of [.219,.234,.24])cyl('steel',[0,y,.205],.02,.006);
 cyl('graphite',[0,.214,.205],.015,.006);
 cyl('chrome',[.032,.085,0],.021,.045,X);
 rod('chrome',[.049,.085,0],[.063,.17,.018],.006);
 spin('pine',[.505,0,.04],[[0,0],[0,.039],[.007,.043],[.126,.043],[.14,.041],[.154,.018],[.165,.018],[.165,0]]);
 cyl('brass',[.505,.174,.04],.015,.018);
 cyl('chrome',[.505,.193,.04],.005,.02);
 box('brass',[.49,.206,.04],[.062,.008,.014],.003);
});
for(const [left,right,n] of [[-6.797,-6,2],[-6,-5.24,2],[-5.24,-4.703,1],[-3.301,-2.15,3]]){
 const w=(right-left)/n,c=(left+right)/2,h=left===-6?.535:.772;
 board('carcass',[c,2.71-h/2,-1.633],[right-left-.001,h,.333],.002,true);
 board('frame',[c,2.71-h,-1.619],[right-left,.023,.357],.003);
 board('moulding',[c,2.703-h,-1.449],[right-left,.018,.035],.002);
 board('frame',[c,2.72,-1.616],[right-left,.031,.365],.003);
 for(const [y,d,h] of [[2.746,.38,.022],[2.762,.396,.014],[2.774,.405,.012]]){
   board('moulding',[c,y,-1.8+d*.5],[right-left,d===.38?.023:h,d],.0038);
 }
 for(let i=0;i<n;i++)shutter(left+w*(i+.5),2.71-h/2,-1.44,w-.005,h-.006,i%2?-1:1,true);
 box('splash',[c,1.80,-1.791],[right-left,.80,.017],.0008);
}
box('splash',[-4,1.452,-1.791],[1.406,.105,.017],.001);
for(const [x,w] of [[-5.75,2.094],[-2.725,1.15]])box('seams',[x,1.404,-1.78],[w,.009,.011],.003);
// The real appliance is imported with its authored UVs and hinge geometry.
local([-5.62,.074,-.052],[0,0,0],()=>{
 // Cloth folds wrap around the actual door pull before hanging free.
 const towel=new T.PlaneGeometry(.217,1,54,48);
 const coords=towel.attributes.position;
 for(let i=0;i<coords.count;i++){
  const x=coords.getX(i), t=coords.getY(i)+.5;
  const f=.0105*Math.sin(113*x+1.7*t)+.004*Math.sin(201*x-t);
  const y=1.167+.021*Math.sin(pi*Math.min(t*6,1))
     -Math.max(0,t-1/6)*(.344+.014*Math.sin(27*x)+.006*Math.sin(74*x));
  const z=-1.06-.021*Math.cos(pi*Math.min(t*6,1))+f*t;
  coords.setXYZ(i,x-.069+.011*t,y,z);
 }
 towel.computeVertexNormals();
 part('towel',towel);
});
local([-5.62,0,0],[0,0,0],()=>{
 box('steel',[0,2.123,-1.576],[.753,.086,.438],.008);
 box('steel',[0,2.095,-1.335],[.751,.055,.067],.005);
 box('graphite',[0,2.094,-1.301],[.739,.031,.005]);
 for(let j=0;j<5;j++)cyl('steel',[.201+j*.03,2.095,-1.294],.006,.009,Z);
 txt('ivory','EMERSON',[-.294,2.095,-1.298],.009);
 for(const x of [-.16,.16]){
   box('gunmetal',[x,2.076,-1.557],[.292,.009,.265],.004);
   for(let i=0;i<19;i++)box('steel',[x,2.071,-1.675+i*.013],[.28,.003,.003],.001);
 }
});
// Two outlet covers sit proud of the recessed grout lines.
for(const x of [-6.375,-3.052])local([x,1.703,-1.778],[0,0,0],()=>{
 box('ivory',[0,0,0],[.082,.125,.012],.006);
 cyl('steel',[0,0,.006],.0025,.002,Z);
 for(const s of S){
  box('white',[0,s*.029,.007],[.037,.031,.006],.003);
  for(const k of S)box('rubber',[k*.0063,s*.029+.004,.0113],[.002,.007,.001]);
  cyl('rubber',[0,s*.029-.007,.0113],.0026,.001,Z);
 }
});
// Dovetailed knife block. Four handles, five open mortises. The blade of
// the missing central knife must remain absent for evidence number ten.
local([-2.56,1.4,-1.53],[0,.12,0],()=>{
 box('walnut',[0,.018,0],[.19,.036,.158],.005);
 box('oak',[0,.102,0],[.175,.16,.143],.006);
 box('oak',[0,.195,-.01],[.175,.064,.123],.006);
 for(let j=-2;j<=2;j++){
  const x=j*.032;
  box('rubber',[x,.227,-.011],[.007,.002,.063],.001);
  if(j===0)continue;
  local([x,.227,-.012],[.13,0,0],()=>{
   box('steel',[0,.009,0],[.0038,.024,.041],.001);
   box('chrome',[0,.022,0],[.017,.011,.03],.003);
   box('rubber',[0,.079,0],[.016,.11,.024],.006);
   box('steel',[0,.078,0],[.002,.112,.0245],.0009);
   for(let k=0;k<3;k++)cyl('steel',[0,.042+.038*k,0],.00255,.0168,X);
  });
 }
});
function mug(x,z,m,a){
 local([x,1.4,z],[0,a,0],()=>{
 spin(m,[0,0,0],[[0,0],[0,.031],[.004,.034],[.011,.039],[.085,.042],[.09,.041],[.09,.038],[.012,.034],[.009,0]]);
 line(m,[[.037,.073,0],[.058,.076,0],[.07,.065,0],[.068,.041,0],[.05,.025,0],[.036,.021,0]],.0058);
 ring('brass',[0,.088,0],.0415,.00095);
 cyl('walnut',[0,.012,0],.033,.003);
 });
}
mug(-4.91,-1.585,'white',-.53); mug(-6.50,-1.291,'pine',-2.52);
line('rubber',[[-6.55,1.424,-1.648],[-6.59,1.413,-1.734],[-6.447,1.451,-1.747],[-6.385,1.571,-1.737],[-6.375,1.673,-1.743]],.0038,50);
box('graphite',[-6.375,1.673,-1.75],[.033,.035,.032],.005);
// Found objects near stove and window.
for(const [x,r,h] of [[-6.234,.071,.196],[-6.082,.061,.145]]){
 spin('white',[x,1.4,-1.665],[[0,0],[0,r*.9],[.005,r],[h-.025,r],[h-.021,r*.93],[h,r*.92],[h,0]]);
 cyl('walnut',[x,1.4+h,-1.665],r,.014);
 ring('brass',[x,1.4+h-.018,-1.665],r*.926,.0015);
 spin('trim',[x,1.407+h,-1.665],[[0,0],[0,.007],[.008,.008],[.012,.012],[.018,.012],[.02,.008],[.02,0]],24);
 local([x,1.4+h*.52,-1.665],[0,x<-6.2?.13:-.09,0],()=>{
   box('trim',[0,0,r-.001],[.058,.032,.008],.002);
   txt('ivory',x<-6.2?'COFFEE':'SUGAR',[0,0,r+.0034],.008);
 });
}
local([-3.10,1.4,-1.637],[0,.03,0],()=>{
 box('steel',[0,.087,0],[.286,.174,.17],.043);
 box('satin',[0,.093,.085],[.082,.021,.004],.002);
 txt('joint','TOASTMASTER',[0,.093,.0873],.006);
 for(const s of S) {
   box('gunmetal',[0,.169,s*.034],[.213,.012,.045],.004);
   box('nickel',[0,.175,s*.034],[.206,.005,.037],.002);
 }
 line('rubber',[[.135,.018,-.052],[.179,.006,-.077],[.203,.012,-.128],[.141,.009,-.143],[.079,.083,-.134],[.044,.229,-.111],[.044,.272,-.109]],.003,40);
 box('rubber',[.044,.272,-.112],[.031,.026,.034],.005);
 box('graphite',[0,.011,0],[.267,.022,.16],.01);
 for(const s of S)box('black',[0,.177,s*.034],[.196,.004,.028],.002);
 box('black',[.143,.098,0],[.008,.094,.009],.003);
 box('rubber',[.157,.138,0],[.047,.015,.048],.005);
 cyl('graphite',[.144,.055,.041],.015,.014,X);
 for(let j=0;j<3;j++)cyl('brass',[.144,.052+.021*j,-.041],.007,.012,X);
});
// A few mismatched magnets, paper shopping list and torn reminder.
local([.5,.5,-1.44],[0,0,0],()=>{
 box('steel',[0,.89,-.035],[.876,1.78,.64],.034);
 box('rubber',[0,.883,.286],[.856,1.735,.02],.008);
 for(const [y,h] of [[.59,1.14],[1.47,.588]]){
  box('steel',[0,y,.326],[.87,h,.083],.025);
  const k=h*.33;
  line('chrome',[[-.369,y-k,.355],[-.369,y-k+.042,.423],[-.369,y,.435],[-.369,y+k-.042,.423],[-.369,y+k,.355]],.014);
 }
 for(let i=0;i<4;i++)box('graphite',[0,.042+i*.009,.368],[.732,.004,.002]);
 for(const [x,y,w,h,m,a] of [[.144,1.427,.155,.226,'paper',-.097],[-.041,1.514,.082,.081,'ochre',.14],[.26,.969,.097,.086,'ivory',-.094]]){
  local([x,y,.369],[0,0,a],()=>{
   box(m,[0,0,0],[w,h,.001]);
   for(let i=0;i<(w>.1?9:3);i++)box('sage',[-.011,h*.245-i*.014,.0008],[w*(.27+rand()*.45),.0014,.0004]);
   cyl(iMag(x),[.004,h*.397,.005],.013,.009,Z);
  });
 }
 function iMag(x){return x>.2?'sage':x<0?'graphite':'oxblood'}
});
await save('galley');



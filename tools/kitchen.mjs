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
  g.deleteAttribute('uv');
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

function pull(x,y,z,vertical=false){
 local([x,y,z],[0,0,vertical?pi/2:0],()=>{
  for(const s of S){
   cyl('gunmetal',[s*.05,0,.003],.013,.006,Z);
   cyl('brass',[s*.05,0,.015],.006,.028,Z);
   cyl('brass',[s*.069,0,.03],.0076,.006,X);
  }
  cyl('gunmetal',[0,0,.03],.0067,.136,X);
 });
}
function shutter(x,y,z,w,h,side,upper){
 const b=.057;
 box('panel',[x,y,z-.016],[w-.008,h-.006,.017],.003);
 if(h>.2){
  for(const s of S){
   box('paint',[x+s*(w-b)*.5,y,z-.012],[b,h,.024],.0027);
   box('paint',[x,y+s*(h-b)*.5,z-.012],[w-b*2,b,.024],.0027);
   box('panel',[x+s*(w*.5-b-.005),y,z-.006],[.011,h-2*b,.009],.003);
   box('panel',[x,y+s*(h*.5-b-.005),z-.006],[w-2*b-.02,.011,.009],.003);
  }
  pull(x+side*(w*.5-.029),y+(upper?-1:1)*(h*.5-.136),z,true);
 }else{
  box('paint',[x,y,z-.01],[w,h,.02],.0035);
  pull(x,y,z);
 }
}
for(const [left,right,n] of [[-6.79,-6,2],[-5.24,-4.5,2],[-4.5,-3.5,2],[-3.5,-2.15,3]]){
 const w=(right-left)/n,c=(left+right)*.5;
 box('gunmetal',[c,.55,-1.57],[right-left-.003,.1,.45]);
 box('grout',[c,.978,-1.51],[right-left-.003,.764,.571],.002);
 for(let i=0;i<n;i++){
  const x=left+w*(i+.5);
  shutter(x,.899,-1.196,w-.004,.591,i%2?-1:1,false);
  shutter(x,1.278,-1.196,w-.004,.156);
 }
}
// The countertop is split at the basin. Its recessed floor and drain are
// visible from the player's actual viewpoint.
for(const [left,right] of [[-6.8,-6],[-5.24,-4.38],[-3.62,-2.15]])
 box('stone',[(left+right)*.5,1.38,-1.47],[right-left,.04,.659],.004);
for(const [z,d] of [[-1.745,.109],[-1.205,.129]])box('stone',[-4,1.38,z],[.767,.04,d],.003);
for(const s of S){
 box('steel',[-4+s*.381,1.3,-1.48],[.009,.203,.436],.003);
 box('steel',[-4,1.3,-1.48+s*.211],[.769,.203,.009],.003);
 box('chrome',[-4+s*.383,1.401,-1.48],[.018,.005,.44],.002);
 box('chrome',[-4,1.401,-1.48+s*.212],[.77,.005,.018],.002);
}
box('steel',[-4,1.206,-1.48],[.759,.014,.418],.006);
cyl('graphite',[-4,1.214,-1.48],.044,.002);
for(const r of [.026,.043])ring('chrome',[-4,1.216,-1.48],r,.002);
for(let j=0;j<6;j++)box('steel',[-4,1.216,-1.48],[.08,.002,.003],0,[0,pi*j/6,0]);
local([-4,1.4,-1.733],[0,0,0],()=>{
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
 box('grout',[c,2.71-h/2,-1.633],[right-left-.001,h,.333],.002);
 box('paint',[c,2.71-h,-1.619],[right-left,.024,.357],.003);
 box('paint',[c,2.72,-1.616],[right-left,.032,.365],.004);
 for(let i=0;i<n;i++)shutter(left+w*(i+.5),2.71-h/2,-1.44,w-.005,h-.006,i%2?-1:1,true);
 box('grout',[c,1.80,-1.797],[right-left,.8,.005]);
 for(let j=0;j<9;j++)for(let x=left-(j%2)*.09;x<right;x+=.18){
   const lo=Math.max(left,x),hi=Math.min(right,x+.18);
   if(hi-lo>.004)box(rand()>.33?'tileA':'tileB',[(lo+hi)/2,1.445+j*.09,-1.789],[hi-lo-.0025,.0875,.012],.0025);
 }
}
// Freestanding steel electric range. Door gasket, glass, trim, hinge,
// digital clock, marked control dials, exposed heating elements and hood.
local([-5.62,0,0],[0,0,0],()=>{
 box('graphite',[0,.945,-1.491],[.751,.887,.61],.008);
 box('steel',[0,1.39,-1.465],[.751,.023,.657],.005);
 box('black',[0,.947,-1.16],[.744,.524,.061],.01);
 box('steel',[0,.616,-1.161],[.741,.12,.06],.005);
 box('steel',[0,1.297,-1.166],[.743,.155,.061],.005);
 for(const s of S){
  box('steel',[s*.353,.947,-1.127],[.035,.517,.008],.003);
  box('gunmetal',[s*.285,1.167,-1.097],[.047,.045,.071],.007);
 }
 cyl('steel',[0,1.167,-1.06],.019,.648,X);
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
 for(const y of [.705,1.183])box('steel',[0,y,-1.128],[.714,.042,.008],.002);
 for(let i=0;i<18;i++)box('rubber',[(i-8.5)*.031,1.082,-1.129],[.019,.034,.003],.001);
 box('black',[0,1.301,-1.131],[.187,.083,.012],.005);
 txt('screen','4:48',[0,1.302,-1.124],.026);
 for(const x of [-.307,-.179,.179,.307]){
  cyl('graphite',[x,1.295,-1.128],.039,.021,Z);
  cyl('steel',[x,1.295,-1.105],.032,.036,Z);
  box('gunmetal',[x,1.317,-1.086],[.003,.018,.002]);
  for(let i=-6;i<7;i++)local([x,1.295,-1.134],[0,0,i*.4],()=>box('graphite',[0,.049,0],[.002,i%3?.004:.009,.002]));
 }
 box('steel',[0,2.116,-1.553],[.753,.091,.482],.007);
 box('graphite',[0,2.104,-1.31],[.753,.033,.005]);
 for(let j=0;j<5;j++)cyl('steel',[.201+j*.03,2.105,-1.304],.006,.009,Z);
 for(const x of [-.18,.18])for(const z of [-1.62,-1.35]){
  const r=(x<0)===(z<-1.5)?.096:.115;
  cyl('graphite',[x,1.404,z],r,.005,Y,52);
  ring('chrome',[x,1.408,z],r,.0027,Y,56);
  const path=[];
  for(let i=0;i<132;i++){
   const t=i/131,a=t*twopi*5.8,d=r*(.92-t*.74);
   path.push([x+Math.cos(a)*d,1.412,z+Math.sin(a)*d]);
  }
  line('rubber',path,.0054,132);
 }
});

// Two outlet covers sit proud of the recessed grout lines.
for(const x of [-6.375,-3.052])local([x,1.703,-1.778],[0,0,0],()=>{
 box('ivory',[0,0,0],[.082,.125,.012],.006);
 cyl('steel',[0,0,.006],.0025,.002,Z);
 for(const s of S){
  box('white',[0,s*.029,.007],[.037,.031,.006],.003);
  for(const k of S)box('rubber',[k*.0063,s*.029+.004,.01],[.002,.007,.001]);
  cyl('rubber',[0,s*.029-.007,.010],.0026,.001,Z);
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
mug(-4.66,-1.45,'white',-.53); mug(-6.28,-1.387,'pine',-2.52);
// Found objects near stove and window.
for(const [x,r,h] of [[-6.637,.076,.231],[-6.453,.071,.183],[-6.28,.062,.14]]){
 spin('white',[x,1.4,-1.665],[[0,0],[0,r*.9],[.005,r],[h-.025,r],[h-.021,r*.93],[h,r*.92],[h,0]]);
 cyl('walnut',[x,1.4+h,-1.665],r,.014);
 ring('brass',[x,1.4+h-.018,-1.665],r*.926,.0015);
}
local([-3.10,1.4,-1.637],[0,.03,0],()=>{
 box('steel',[0,.087,0],[.286,.174,.17],.043);
 box('graphite',[0,.011,0],[.267,.022,.16],.01);
 for(const s of S)box('black',[0,.173,s*.032],[.196,.005,.028],.002);
 box('black',[.143,.098,0],[.008,.094,.009],.003);
 box('rubber',[.157,.138,0],[.047,.015,.048],.005);
 cyl('graphite',[.144,.055,.041],.015,.014,X);
 for(let j=0;j<3;j++)cyl('brass',[.144,.052+.021*j,-.041],.007,.012,X);
});
local([-4.905,1.4,-1.626],[0,.07,0],()=>{
 spin('sage',[0,0,0],[[0,0],[0,.07],[.006,.075],[.156,.075],[.163,.072],[.163,.065],[.01,.064],[.009,0]]);
 for(let j=0;j<5;j++){
  const a=twopi*j/5;
  local([Math.sin(a)*.028,.017,Math.cos(a)*.028],[0,a,0],()=>{
    rod('oak',[0,0,0],[0,.285,.045],.007);
    const g=new T.SphereGeometry(.026,20,12).scale(1,1.61,.32);
    part(j%2?'oak':'walnut',g,[0,.31,.049],[.142,0,.3]);
  });
 }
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



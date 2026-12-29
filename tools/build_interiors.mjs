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
const out=new URL('../assets/trace_interiors/',import.meta.url);
await mkdir(out,{recursive:true});
globalThis.FileReader=class { async readAsArrayBuffer(b){ this.result=await b.arrayBuffer(); this.onloadend() } };
const finishes={
  ash:[0x745037,.48],walnut:[0x452d22,.44],ebony:[0x221919,.6],brass:[0xb29258,.33,.87],
  nickel:[0xbcc1c0,.25,.94],graphite:[0x252729,.43,.5],rubber:[0x161619,.8],enamel:[0xede4cd,.21],
  stereo_cord:[0x161619,.8],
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
  part(m,b?new RoundedBoxGeometry(...d,2,Math.min(b,.48*Math.min(...d))):new T.BoxGeometry(...d),p,r);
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
    const limit=name==='lights'?22:15; // The portable light is on the front lawn.
    assert(geometry.boundingBox.min.length()<limit && geometry.boundingBox.max.length()<limit);
    triangles+=geometry.index.count/3;
    parts+=gs.length;
    const [color,roughness,metalness=0,emissive=0]=finishes[k];
    const material=new T.MeshStandardMaterial({name:k,color,roughness,metalness,emissive});
    if(k==='glass')Object.assign(material,{transparent:true,opacity:.24,side:T.DoubleSide});
    if(k==='linen')material.side=T.DoubleSide;
    const mesh=new T.Mesh(geometry,material);
    mesh.name=name+'_'+k;
    scene.add(mesh);
  }
  const data=await new GLTFExporter().parseAsync(scene,{binary:true});
  await writeFile(new URL(name+'.glb',out),Buffer.from(data));
  console.log({name,parts,triangles,surfaces:bins.size,bytes:data.byteLength});
  bins.clear();
}

// The hallway console faces the front door. The drawer fronts are set into
// the frame, each with a projecting brass bail and a pair of cast rosettes.
local([-.56,.5,3.385],[0,0,0],()=>{
  for(const x of [-.658,.658])for(const z of [-.174,.174]){
    spin('walnut',[x,0,z],[[0,0],[0,.031],[.015,.033],[.03,.029],[.04,.021],[.055,.025],[.067,.021],[.14,.018],[.16,.022],[.163,.026],[.173,.026],[.18,.022],[.47,.03],[.52,.035],[.56,.032],[.565,.038],[.58,.038],[.59,.032],[.62,.032],[.63,.04],[.65,.04],[.65,0]]);
    ring('brass',[x,.015,z],.033,.0026);
  }
  box('walnut',[0,.151,0],[1.36,.032,.39],.006);
  box('walnut',[0,.705,0],[1.406,.16,.43],.008);
  box('ash',[0,.805,0],[1.493,.04,.48],.009);
  box('walnut',[0,.774,0],[1.436,.017,.454],.004);
  for(const x of [-.463,0,.463]){
    box('ash',[x,.7,.218],[.447,.119,.023],.006);
    box('walnut',[x,.7,.23],[.394,.088,.008],.003);
    for(const s of S){
      cyl('brass',[x+s*.047,.709,.24],.014,.014,Z);
      ring('brass',[x+s*.047,.709,.249],.01,.002,Z);
    }
    line('brass',[[x-.047,.709,.248],[x-.045,.688,.258],[x-.032,.683,.263],[x+.032,.683,.263],[x+.045,.688,.258],[x+.047,.709,.248]],.0043);
  }
  // Turned lamp, pleated shade, a curved cable and wall outlet.
  local([-.484,.825,-.045],[0,0,0],()=>{
    spin('brass',[0,0,0],[[0,0],[0,.102],[.006,.107],[.014,.108],[.019,.099],[.024,.097],[.041,.061],[.049,.059],[.049,0]],56);
    spin('sage',[0,.045,0],[[0,0],[0,.057],[.013,.064],[.032,.075],[.083,.091],[.124,.09],[.154,.078],[.186,.044],[.208,.033],[.221,.033],[.226,.04],[.238,.04],[.238,0]],56);
    for(const h of [.08,.099,.23,.277])ring('brass',[0,h,0],h<.11?.081:.045,.002);
    cyl('brass',[0,.348,0],.012,.169);
    for(let i=0;i<104;i++){
      const a=i*twopi/104,b=a+twopi/104;
      const edge=(t,r)=>[Math.cos(t)*r,Math.sin(t)*r];
      const pts=[];
      for(const [t,j,h,r] of [[a,i,.326,.192],[b,i+1,.326,.192],[b,i+1,.57,.131],[a,i,.57,.131]]){
        const [x,z]=edge(t,r+.011*(j%2));pts.push(x,h,z);
      }
      const geo=new T.BufferGeometry();
      geo.setAttribute('position',new T.Float32BufferAttribute(pts,3));
      geo.setIndex([0,2,1,0,3,2]);part('filament',geo);
    }
    for(const [h,r] of [[.326,.197],[.57,.137]])ring('brass',[0,h,0],r,.006,Y,88);
    spin('brass',[0,.565,0],[[0,0],[0,.009],[.017,.013],[.026,.011],[.03,0]]);
    for(let i=0;i<3;i++)rod('brass',[0,.57,0],[.137*Math.cos(i*twopi/3),.57,.137*Math.sin(i*twopi/3)],.002);
  });
  // Ceramic dish, letters and a pair of keys
  spin('sage',[.034,.825,.04],[[0,0],[0,.065],[.005,.074],[.019,.105],[.034,.117],[.036,.119],[.039,.117],[.039,.113],[.023,.1],[.008,.067],[.008,0]],64);
  ring('brass',[.034,.862,.04],.116,.0018);
  ring('nickel',[.025,.841,.029],.018,.0018);
  for(const s of S)local([.025+s*.014,.838,.041],[0,s*1.04,0],()=>{
    ring('brass',[0,0,0],.010,.003);
    box('brass',[0,0,.026],[.008,.002,.036]);
    for(let j=0;j<5;j++)box('brass',[.004,0,.021+j*.005],[.003+rand()*.007,.002,.003]);
  });
  for(let i=0;i<4;i++)local([.38+.02*rand(),.826+i*.0018,.04+rand()*.035],[0,rand()*.64-.32,0],()=>{
    box(i===1?'ivory':'paper',[0,0,0],[.236,.0016,.104]);
    if(i===3){
      box('oxblood',[.093,.001,-.03],[.031,.00025,.025]);
      txt('paper','CAN',[.093,.00125,-.03],.006,true);
      txt('ink','238 HELEN AVE',[0,.0012,.008],.005,true);
      for(let k=0;k<45;k++)box('ink',[-.032+.0015*k,.001,.034],[.00061,.0002,.004+rand()*.005]);
    }
  });
  const bindings=['sage','oxblood','ash','ink','ivory','graphite'];
  let x=-.593;
  for(let i=0;i<18;i++){
    const w=.02+rand()*.04,h=.19+rand()*.104,z=rand()*.026;
    x+=w/2;
    box(bindings[i%6],[x,.167+h/2,z],[w,h,.195],.003);
    box('paper',[x,.166+h,z-.005],[w-.006,.002,.176]);
    for(const y of [.2,.21,.154+h])box('brass',[x,y,z+.098],[w-.003,.003,.001]);
    x+=w/2+.002;
  }
});
// Framed wall clock, independently indexed minute ticks, 16:47.
local([-.56,2.25,3.163],[0,0,0],()=>{
  cyl('walnut',[0,0,0],.277,.068,Z,96);
  cyl('paper',[0,0,.035],.236,.005,Z,96);
  ring('brass',[0,0,.043],.243,.008,Z,96);
  ring('brass',[0,0,.034],.27,.006,Z,96);
  for(let i=0;i<60;i++){
    const t=i*twopi/60;
    box('ink',[.219*Math.sin(t),.219*Math.cos(t),.0385],[i%5?.002:.006,i%5?.011:.024,.001],0,[0,0,-t]);
    if(!(i%5))txt('ink',String(i/5||12),[.178*Math.sin(t),.178*Math.cos(t),.039],.031);
  }
  for(const [i,l,w,z] of [[23.92,.109,.012,.046],[47,.171,.008,.051],[37,.193,.002,.055]]){
    const t=i*twopi/60;
    box(i===37?'oxblood':'ink',[l*.4*Math.sin(t),l*.4*Math.cos(t),z],[w,l*1.2,.003],0,[0,0,-t]);
  }
  cyl('brass',[0,0,.054],.012,.016,Z);
});
await save('foyer');

// Linen panels pulled to the sides. The hem follows a second seam, the
// gathered rail and softer lower pleats use a shared continuous surface.
function curtains(width,drop){
  const full=width+.5;
  rod('brass',[-full/2-.04,0,0],[full/2+.04,0,0],.014,24);
  for(const s of S){
    const x=s*full/2;
    rod('brass',[x,0,-.162],[x,0,0],.012);
    cyl('brass',[x,0,-.147],.029,.025,Z);
    spin('brass',[x,0,0],[[.02,0],[.02,.021],[.04,.021],[.046,.032],[.052,.036],[.066,.04],[.08,.037],[.098,.02],[.1,0]],32,[s,0,0]);
    const f=(u,v)=>{
      const y=-.03-(drop-.035)*v+.009*Math.sin(u*34+v*2)+.005*Math.sin(u*57+1);
      const r=.49+.17*v+.041*Math.sin(6*v+s);
      const x=s*(full/2-.041-r*u+.03*v*Math.sin(6*v+u));
      const t=u*twopi*7+.24*Math.cos(7*v+u*7)+s*.1;
      const z=(.039+.009*Math.sin(u*19+v*4))*Math.cos(t)+.007*Math.sin(2*t)+.012*Math.sin(6*v+u*9);
      return [x,y,z];
    };
    const g=new T.PlaneGeometry(1,1,126,50);
    const p=g.getAttribute('position');
    for(let i=0;i<p.count;i++)p.setXYZ(i,...f(p.getX(i)+.5,.5-p.getY(i)));
    g.computeVertexNormals();
    part('linen',g);
    for(const v of [.024,.972,.996])line('linen',Array.from({length:108},(_,j)=>f(j/107,v)),.0024,140);
    for(let j=0;j<8;j++){
      const [x,y,z]=f(j/7,0);
      ring('brass',[x,-.01,0],.024,.0035,X,24);
      rod('brass',[x,-.031,.007],[x,y-.007,z],.003);
    }
  }
}
local([-6.642,2.807,6.41],[0,pi/2,0],()=>curtains(1.42,2.266));
local([4.7,2.807,-1.638],[0,0,0],()=>curtains(1.8,2.266));

// Kitchen venetian blinds. The bottom rail rests at a slight angle.
function blind(width,height,offset){
  for(const s of S)box('ivory',[s*width*.41,.006,-(offset+.031)/2],[.047,.035,offset-.031],.002);
  box('ivory',[0,0,0],[width,.056,.065],.006);
  for(let i=0;i<height;i++){
    const y=-.048-.025*i;
    box('ivory',[0,y,0],[width-.012,.0024,.035],0,[.44+Math.sin(i*.4)*.05,0,.013]);
  }
  for(const s of S){
    for(const z of [-.018,.018])rod('ivory',[s*width*.367,-.023,z],[s*width*.367,-.053-height*.025+.013*s*width*.367,z],.0018,8);
  }
  box('ivory',[0,-.046-height*.025,0],[width,.016,.039],.003,[0,0,.013]);
  line('ivory',[[width*.44,0,0],[width*.44,-.23,.04],[width*.435,-.59,.046],[width*.439,-.72,.043]],.0017);
  spin('ash',[width*.439,-.77,.043],[[0,0],[0,.009],[.004,.011],[.034,.006],[.049,.002],[.05,0]],20);
}
local([-4,2.756,-1.717],[0,0,0],()=>blind(1.3,14,.083));
local([-6.72,2.756,.30],[0,pi/2,0],()=>blind(1.49,32,.08));
local([6.72,2.756,5.8],[0,-pi/2,0],()=>blind(1.33,29,.08));
// Privacy blind above the bed leaves a band of late afternoon sky.
local([6.757,2.715,.10],[0,-pi/2,0],()=>blind(1.45,41,.043));
await save('curtains');

// Opening view of the back of a crime-scene light. Black powder coated
// heat sink, battery, yoke, locking knobs, folding spreader and cable.
function tripod(base,target){
  const h=1.75;
  local(base,[0,0,0],()=>{
    spin('graphite',[0,0,0],[[.45,0],[.45,.024],[.47,.024],[.47,.018],[1.24,.018],[1.24,.025],[1.29,.025],[1.29,.013],[1.53,.013],[1.54,.021],[1.56,.024],[1.56,0]]);
    for(const y of [.54,1.15,1.245,1.51]){
      cyl('rubber',[0,y,0],.033,.041);
      cyl('nickel',[0,y,.04],.005,.025,Z);
      cyl('graphite',[0,y,.053],.016,.02,Z,10);
      ring('ochre',[0,y+.016,0],.033,.002);
    }
    for(let k=0;k<3;k++){
      local([0,0,0],[0,-twopi*k/3-.3,0],()=>{
        rod('graphite',[.431,.016,0],[.022,1.15,0],.014);
        rod('rubber',[.437,.008,0],[.42,.057,0],.024);
        rod('graphite',[.022,.54,0],[.296,.39,0],.009);
        rod('graphite',[.313,.343,0],[.286,.417,0],.018);
        for(const [x,y] of [[.296,.39],[.027,1.139],[.021,.54]]){
          cyl('nickel',[x,y,0],.005,.048,Z);
          for(const s of S)cyl('nickel',[x,y,s*.024],.009,.006,Z,6);
        }
      });
    }
    const d=V(target).sub(V(base)).sub(V([0,h,0])).normalize();
    const yaw=Math.atan2(d.x,d.z),pitch=-Math.asin(d.y);
    local([0,h,0],[0,yaw,0],()=>{
      box('graphite',[0,-.198,0],[.48,.023,.042],.005);
      for(const s of S){
        box('graphite',[s*.23,-.1,0],[.013,.219,.04],.004);
        cyl('nickel',[s*.224,0,0],.025,.043,X);
        cyl('rubber',[s*.248,0,0],.031,.032,X,16);
        for(let i=0;i<16;i++)cyl('graphite',[s*.248,.031*Math.cos(twopi*i/16),.031*Math.sin(twopi*i/16)],.002,.03,X,6);
      }
      local([0,0,0],[pitch,0,0],()=>{
        box('graphite',[0,0,0],[.406,.282,.071],.016);
        box('ochre',[0,0,.021],[.416,.29,.013],.006);
        box('nickel',[0,0,.035],[.391,.261,.01],.004);
        box('led',[0,0,.041],[.371,.241,.004],.001);
        for(let i=0;i<17;i++)for(const s of S){
          box('graphite',[s*(.082+i*.0068),0,-.046],[.003,.252,.025],.002);
        }
        box('rubber',[0,-.011,-.069],[.146,.18,.073],.009);
        box('graphite',[0,-.011,-.109],[.135,.158,.009],.004);
        box('ochre',[0,.035,-.114],[.124,.03,.002]);
        local([0,.035,-.115],[0,pi,0],()=>txt('ink','SCENE  04',[0,0,.001],.014));
        local([0,0,-.115],[0,pi,0],()=>txt('paper','LED   /   5600 K',[0,0,.001],.008));
        for(const x of [-.182,.182])for(const y of [-.123,.123])cyl('nickel',[x,y,-.061],.007,.006,Z,6);
        for(let i=0;i<4;i++)box('letters',[.039-i*.009,-.072,-.115],[.006,.011,.002]);
        line('rubber',[[-.095,.132,0],[-.095,.181,-.01],[0,.188,-.01],[.095,.181,-.01],[.095,.132,0]],.009);
      });
      line('rubber',[[0,-.07,-.07],[.057,-.14,-.118],[.183,-.21,-.081],[.179,-.29,-.02],[.05,-.275,.012],[0,-.25,.015]],.005);
    });
  });
}
tripod([-.55,.5,6.9],[-4,.5,4.1]);
tripod([5.9,0,19.64],[2.4,1.74,14]);
await save('lights');

// Broken phone. Millimetre dimensions, black anodized side keys, earpiece,
// speaker drillings, subtly illuminated call log and branched impact cracks.
local([-3.35,.512,4.54],[0,-.65,0],()=>{
  box('nickel',[0,.0048,0],[.076,.0096,.157],.0042);
  box('graphite',[0,.005,0],[.0763,.007,.1573],.0034);
  box('rubber',[0,.009,0],[.075,.002,.156],.0009);
  box('display',[0,.0101,0],[.07,.0008,.14]);
  box('nickel',[0,.01022,-.074],[.016,.0006,.0013]);
  for(let i=-5;i<=5;i++)cyl('ink',[i*.0014,.0106,-.074],.0004,.0001,Y,8);
  cyl('display',[.021,.0103,-.074],.0023,.0006);
  box('ink',[0,.004,.0787],[.01,.003,.0002]);
  for(const s of S){
    for(let i=0;i<6;i++)cyl('ink',[s*(.012+.003*i),.004,.0787],.00086,.0002,Z,10);
    box('graphite',[s*.038,.0045,-.029],[.002,.003,.016],.0008);
  }
  ring('nickel',[0,.0103,.074],.0031,.00042);
  txt('letters','RECENT',[0,.0107,-.055],.0032,true);
  cyl('sage',[0,.01065,-.023],.015,.0002,Y,44);
  txt('letters','M',[0,.0109,-.023],.013,true);
  txt('letters','OUTGOING',[0,.0107,.003],.003,true);
  txt('letters','15:12',[0,.0107,.02],.008,true);
  txt('letters','00:47',[0,.0107,.032],.004,true);
  box('sage',[0,.01066,.054],[.052,.0002,.012]);
  txt('letters','CALL BACK',[0,.0109,.054],.003,true);
  const x=.023,z=.044;
  for(let i=0;i<19;i++){
    const a=i*twopi/19;
    let p=[x,.0111,z];
    for(let j=0;j<14;j++){
      const t=.004+rand()*.009;
      const q=[p[0]+Math.cos(a+rand()*.56)*t,.0111,p[2]+Math.sin(a+rand()*.56)*t];
      if(Math.abs(q[0])>.036||Math.abs(q[2])>.073)break;
      rod(i%3?'nickel':'ivory',p,q,.00018/(1+j*.28),5);
      if(rand()>.72)rod('nickel',q,[q[0]+.003*Math.cos(a+1),.0111,q[2]+.003*Math.sin(a+1)],.0001,5);
      p=q;
    }
  }
});
// The photograph fell face down. Slots, staples, a hinged kickstand,
// signature and damaged glass on the floor explain the nearby wall hook.
local([-5.02,.5,4.22],[0,-.44,0],()=>{
  box('walnut',[0,.009,0],[.282,.018,.202],.003);
  box('ash',[0,.018,0],[.254,.002,.172]);
  box('paper',[0,.0195,-.04],[.163,.001,.046]);
  txt('ink','M. & D.   2019',[0,.0202,-.04],.011,true);
  for(const s of S)for(const j of S){
    box('graphite',[s*.091,.021,j*.086],[.011,.002,.023],.00065);
    cyl('nickel',[s*.091,.022,j*.093],.003,.001);
  }
  ring('brass',[0,.021,-.086],.009,.0015);
  box('walnut',[0,.022,.041],[.035,.006,.093],.002);
  cyl('brass',[0,.025,-.001],.003,.039,X);
});
// Remote, stack of mail, and an interrupted crossword on the coffee table.
local([-4.55,1.036,5.55],[0,104*pi/180,0],()=>{
  local([.27,0,.166],[0,.15,0],()=>{
    for(let i=0;i<5;i++)box(i%2?'ivory':'paper',[0,.001+i*.002,0],[.252,.002,.315],0,[0,i*.037,0]);
    txt('ink','THE LAKE RECORD',[0,.0104,-.127],.015,true);
    box('ink',[0,.0104,-.104],[.218,.0004,.002]);
    box('ink',[-.006,.0104,.008],[.183,.0003,.183]);
    for(let i=0;i<13;i++)for(let j=0;j<13;j++)if(rand()>.19){
      box('paper',[-.09+.014*i,.0107,-.076+.014*j],[.013,.0002,.013]);
    }
    rod('ochre',[.105,.015,.125],[.011,.015,.031],.004,6);
  });
  local([-.26,0,-.13],[0,-.18,0],()=>{
    box('graphite',[0,.011,0],[.053,.022,.181],.008);
    for(let i=0;i<3;i++)for(let j=0;j<8;j++)box(i===0&&j===0?'oxblood':'ivory',[(i-1)*.015,.023,j*.016-.07],[.011,.005,.008],.002);
    ring('rubber',[0,.024,.063],.014,.004);
  });
});
await save('evidence');

// Study: recessed touchpad, key caps, screen, paper tray and cup.
local([5.5,1.278,4.05],[0,0,0],()=>{
  box('graphite',[0,.0005,-.022],[.308,.001,.114]);
  for(let i=0;i<15;i++)for(let j=0;j<5;j++){
    box('rubber',[(i-7)*.02,.002,-.069+j*.022],[.018,.003,.018]);
    box('ivory',[(i-7)*.02-.004,.0036,-.073+j*.022],[.0026,.0002,.0015]);
  }
  box('nickel',[0,.0008,.071],[.116,.001,.069]);
  box('graphite',[0,.0014,.071],[.114,.001,.067]);
  local([0,.102,-.122],[-pi/12,0,0],()=>{
    box('display',[0,0,.002],[.309,.198,.002]);
    txt('letters','SESSION LOCKED',[0,.002,.004],.01);
    txt('letters','Sign in to continue',[0,-.018,.004],.004);
    ring('letters',[0,.045,.005],.012,.00086,Z);
  });
});
local([5.141,1.26,4.125],[0,-.452,0],()=>{
  spin('sage',[0,0,0],[[0,0],[0,.038],[.005,.044],[.101,.045],[.103,.044],[.103,.041],[.101,.04],[.011,.04],[.011,0]]);
  ring('ivory',[0,.103,0],.042,.002);
  cyl('ebony',[0,.067,0],.04,.003);
  line('sage',[[.04,.02,0],[.061,.027,0],[.077,.049,0],[.075,.073,0],[.063,.083,0],[.041,.084,0]],.0065);
});
for(let i=0;i<9;i++)local([4.315+rand()*1.705,.503+i*.00058,5.062+rand()*1.288],[0,rand()*twopi,0],()=>{
  box('paper',[0,0,0],[.216,.0004,.279]);
  box('sage',[0,.00029,-.105],[.184,.00012,.027]);
  for(let j=0;j<17;j++){
    const w=.066+rand()*.109;
    box('ink',[-.088+w/2,.00029,-.068+j*.007],[w,.00012,.0014]);
  }
  box('oxblood',[.055,.00029,.096],[.063,.00012,.018]);
});
// Bath fixtures. Tub built around an actual hollow space with a thick lip.
local([5.92,.502,1.98],[0,0,0],()=>{
  box('enamel',[0,.036,0],[1.68,.071,.72],.024);
  for(const s of S){
    box('enamel',[s*.79,.28,0],[.123,.56,.724],.034);
    box('enamel',[0,.28,s*.318],[1.571,.56,.091],.022);
  }
  cyl('nickel',[.56,.073,0],.034,.006);
  cyl('graphite',[.56,.077,0],.026,.003);
  ring('nickel',[.56,.081,0],.018,.003);
  line('nickel',[[.796,.554,0],[.796,.719,0],[.76,.761,0],[.674,.761,0],[.649,.71,0]],.017);
  for(const s of S){
    cyl('nickel',[.795,.599,.105*s],.028,.101);
    cyl('ivory',[.795,.66,.105*s],.03,.025);
  }
  rod('nickel',[.829,.559,-.217],[.829,1.989,-.217],.014);
  line('nickel',[[.829,1.979,-.217],[.81,2.042,-.217],[.735,2.088,-.217],[.642,2.083,-.205],[.59,2.048,-.19]],.014);
  local([.59,2.042,-.19],[0,0,-.485],()=>{
    spin('nickel',[0,0,0],[[-.065,0],[-.065,.092],[-.049,.092],[-.023,.036],[0,.02],[.009,.018],[.009,0]],48);
    for(let i=0;i<28;i++)cyl('graphite',[.073*Math.cos(twopi*i/28),-.068,.073*Math.sin(twopi*i/28)],.003,.007,Y,8);
  });
});
local([3.7,1.385,3.165],[0,0,0],()=>{
  spin('enamel',[0,0,0],[[0,0],[0,.13],[.01,.156],[.049,.178],[.083,.186],[.099,.186],[.104,.178],[.098,.171],[.061,.154],[.019,.102],[.019,0]],64);
  cyl('nickel',[0,.02,0],.023,.006);
  line('nickel',[[0,0,.237],[0,.186,.237],[0,.237,.205],[0,.239,.123],[0,.206,.092]],.014);
  for(const s of S)cyl('nickel',[s*.111,.049,.223],.024,.094);
  for(const s of S){
    box('nickel',[s*.442,.665,.299],[.018,.909,.023],.004);
    box('nickel',[0,.665+s*.442,.299],[.909,.018,.023],.004);
  }
});
spin('enamel',[4.75,.502,3.096],[[0,0],[0,.156],[.02,.167],[.052,.137],[.155,.123],[.224,.156],[.319,.218],[.395,.22],[.395,0]],48);
cyl('enamel',[4.75,.924,3.096],.222,.04,Y,52);
ring('ivory',[4.75,.925,3.096],.214,.016,Y,56);
box('enamel',[4.75,1.31,3.385],[.445,.041,.18],.016);
cyl('nickel',[4.75,1.336,3.385],.029,.012);
// Framed national park prints in a walnut rebate. The illustration is
// built from opaque cut paper layers, without reflective placeholder art.
function landscape(origin,yaw,name,variation,w=.544,h=.75){
  local(origin,[0,yaw,0],()=>{
    box('walnut',[0,0,.014],[w,h,.028],.005);
    box('paper',[0,0,.028],[w-.034,h-.034,.004]);
    const half=(w-.11)*.5, low=-h*.5+.15, high=h*.5-.066;
    box(variation?'sage':'ash',[0,(high+low)/2,.031],[half*2,high-low,.001]);
    cyl('ochre',[half*(variation?.41:-.38),high-.09,.032],.067,.001,Z,48);
    for(let j=0;j<4;j++){
      const outline=new T.Shape();
      outline.moveTo(-half,low);
      for(let i=0;i<=36;i++){
        const f=i/36;
        const y=high-(high-low)*(.38+j*.149+.058*Math.sin(f*8+j*5+variation)+rand()*.067);
        outline.lineTo(-half+2*half*f,y);
      }
      outline.lineTo(half,low);
      outline.closePath();
      part(['ivory','linen','sage','ink'][j],new T.ShapeGeometry(outline),[0,0,.033+j*.00055]);
    }
    for(let i=0;i<37;i++){
      const x=(rand()-.5)*half*1.87,r=.018+rand()*.113;
      const tree=new T.Shape();
      tree.moveTo(x-r*.109,low+.012);tree.lineTo(x+r*.109,low+.012);tree.lineTo(x,low+r);tree.closePath();
      part('ink',new T.ShapeGeometry(tree),[0,0,.035]);
    }
    txt('ink',name,[0,low-.042,.031],.026);
    txt('ash','NATIONAL PARK',[0,low-.081,.031],.011);
  });
}
landscape([-6.05,2.272,3.12],0,'CUYAHOGA',true);
// The west window spans z=5.70..7.12. Use the solid wall opposite the kitchen instead.
landscape([-4.34,2.035,7.8],pi,'GLACIER',false,.593,.808);
landscape([.28,1.957,7.8],pi,'ACADIA',false);
landscape([1.12,1.966,1.5],pi/2,'DENALI',false);
landscape([2.4,1.966,6.6],-pi/2,'SEQUOIA',true);
// Two wall shelves, stoneware, archive boxes, upright books, and brackets.
local([-6.8,0,4.015],[0,pi/2,0],()=>{
  for(const y of [1.772,2.185]){
    box('ash',[0,y,.115],[1.039,.03,.222],.005);
    for(const x of [-.391,.391]){
      box('graphite',[x,y-.112,.014],[.026,.194,.011],.002);
      rod('graphite',[x,y-.192,.02],[x,y-.02,.194],.008);
      cyl('brass',[x,y-.174,.023],.006,.006,Z);
    }
  }
  let x=-.43;
  for(let i=0;i<13;i++){
    const h=.181+rand()*.074,w=.021+rand()*.033;
    box(['ash','ink','oxblood','sage','ivory'][i%5],[x+w/2,1.787+h/2,.111],[w,h,.158],.003);
    for(const y of [1.81,1.82,1.76+h])box('brass',[x+w/2,y,.191],[w-.004,.003,.001]);
    x+=w+.002;
  }
  for(const [x,y,r] of [[.267,1.787,.086],[-.24,2.2,.089],[-.041,2.2,.063]]){
    spin(x<0?'sage':'ivory',[x,y,.113],[[0,0],[0,.68],[.13,.91],[.56,1],[1.25,.91],[1.65,.67],[1.98,.37],[2.35,.304],[2.49,.35],[2.58,.35],[2.58,.27],[2,.27]].map(([a,b])=>[a*r,b*r]));
    ring('brass',[x,y+2.49*r,.113],.35*r,.002);
  }
});
// Duplex receptacles, slotted plate screws and switch levers.
for(const [x,y,z,a,switchPlate] of [[-6.8,.854,1.71,pi/2],[-6.8,.84,3.51,pi/2],[-1.60,1.65,7.8,pi,1],
    [2.52,1.624,.464,pi/2,1],[5.36,.832,1.48,pi],[6.8,1.435,.989,-pi/2],
    [3.051,.843,-1.8,0],[-2.357,1.66,-1.7825,0,1],[-6.8,1.628,-.642,pi/2,1],[2.52,1.618,4.798,pi/2,1]]){
  local([x,y,z],[0,a,0],()=>{
    box('ivory',[0,0,.004],[.078,.123,.009],.004);
    for(const s of S){
      cyl('nickel',[0,s*.054,.0088],.0024,.0012,Z,12);
      box('graphite',[0,s*.054,.0096],[.0036,.0006,.0005]);
      if(!switchPlate){
        box('paper',[0,s*.023,.011],[.035,.032,.006],.0025);
        for(const i of S)box('graphite',[i*.0064,s*.023+.003,.0141],[.0019,.008,.0005]);
        cyl('ink',[0,s*.023-.009,.014],.0023,.001,Z,10);
      }
    }
    if(switchPlate){
      box('ebony',[0,0,.0095],[.016,.024,.004],.001);
      box('ivory',[0,.005,.017],[.011,.008,.023],.002,[-.58,0,0]);
    }
  });
}
// The straight stereo has a different position than the angled period cabinet.
// Keep the cable separate from the rubber keyboard caps so that it can be hidden.
// Set the wire down with two short bends, then keep the floor run level.
line('stereo_cord',[[-6.537,1.126,5.235],[-6.737,.83,5.18],[-6.75,.548,5.15],
  [-6.75,.514,5.121],[-6.745,.506,5.075],[-6.737,.506,4.98],[-6.648,.506,4.16],
  [-6.702,.506,3.754],[-6.718,.506,3.611],[-6.732,.515,3.555],
  [-6.743,.56,3.513],[-6.755,.823,3.51]],.0041,96);
box('stereo_cord',[-6.769,.831,3.51],[.031,.032,.026],.004);
line('ebony',[[6.566,1.053,-1.279],[6.654,1.056,-1.295],[6.707,1.021,-1.31],[6.725,.533,-1.342],[6.701,.505,-1.47]],.0033,40);
await save('private_rooms');

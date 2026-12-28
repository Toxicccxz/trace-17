// Node 22. Pass a local three@0.180.0 package directory as the first argument.
// Models are in metres, Y-up. Generate once, then Godot runs entirely offline.
import { writeFile, mkdir } from 'node:fs/promises';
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
const out=new URL('../assets/bedroom/',import.meta.url);
await mkdir(out,{recursive:true});
globalThis.FileReader=class { async readAsArrayBuffer(b){ this.result=await b.arrayBuffer(); this.onloadend() } };
const finishes={
  cotton:[0xe6e4dc,.89],ticking:[0x858c87,.96],quilt:[0x6d807d,.95],flannel:[0x6c4a3b,.98],wool:[0xd4c9b0,.96],denim:[0x394363,.98],piping:[0xaeafa2,.88],tan:[0x715043,.91],
  ash:[0x745037,.48],walnut:[0x452d22,.44],ebony:[0x221919,.6],brass:[0xb29258,.33,.87],
  ivory:[0xddd9c9,.5],paper:[0xefe6d3,.91],ink:[0x19222c,.71],
  sage:[0x3c5d58,.38],oxblood:[0x84342d,.56],filament:[0xffdaad,.75,0,0xffbe74],
};
const V=a=>new T.Vector3(...a),Y=[0,1,0],X=[1,0,0],Z=[0,0,1],pi=Math.PI,S=[-1,1];
const textile=new Set(['cotton','ticking','quilt','flannel','wool','denim']);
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
  if(!g.getAttribute('uv'))throw new Error('No UV in '+m);
  if(textile.has(m) && !g.attributes.color){
    const c=new Float32Array(g.attributes.position.count*3).fill(.92);
    g.setAttribute('color',new T.BufferAttribute(c,3));
  }
  if(!g.index)g=mergeVertices(g,.000001);
  if(!bins.has(m))bins.set(m,[]);
  bins.get(m).push(g);
}
function box(m,p,d,b=0,r){
  const g=b?new RoundedBoxGeometry(...d,2,Math.min(b,.48*Math.min(...d))):new T.BoxGeometry(...d);
  if(m==='ash'||m==='walnut'||textile.has(m)){
    // Align the veneer along the length of each individual board, including its rounded edges.
    const axes=[0,1,2].sort((a,b)=>d[b]-d[a]);
    const offset=V(p).dot(V([.63,.72,.081]))+(.135*d[0]+d[1]*7);
    const {position,uv}=g.attributes;
    for(let i=0;i<position.count;i++){
      const p=position.array, base=i*3;
      const a=p[base+axes[0]],b=p[base+axes[1]],c=p[base+axes[2]];
      uv.setXY(i,offset+a+c,.489*offset+b+c);
    }
  }
  part(m,g,p,r);
}
const spin=(m,p,profile,n=40,a=Y)=>part(m,new T.LatheGeometry(profile.map(([h,r])=>new T.Vector2(r,h)),n),p,Q(Y,a));
const cyl=(m,p,r,h,a=Y,n=28)=>part(m,new T.CylinderGeometry(r,r,h,n),p,Q(Y,a));
const ring=(m,p,r,d,a=Y,n=44)=>part(m,new T.TorusGeometry(r,d,8,n),p,Q(Z,a));
const line=(m,path,r,n=32)=>part(m,new T.TubeGeometry(new T.CatmullRomCurve3(path.map(V)),n,r,8));
const rod=(m,a,b,r,n=12)=>cyl(m,V(a).lerp(V(b),.5).toArray(),r,V(b).distanceTo(V(a)),V(b).sub(V(a)).toArray(),n);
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
    const material=new T.MeshStandardMaterial({name:k,color,roughness,metalness,emissive,vertexColors:textile.has(k)});
    const v=geometry.attributes.position.array;
    for(let i=0;i<v.length;i+=3)if(v[i+1]<.68){
      assert(Math.hypot(v[i]-3.64,v[i+2]-.35)>.18,'Keep evidence #11 visible');
    }
    const mesh=new T.Mesh(geometry,material);
    mesh.name=name+'_'+k;
    scene.add(mesh);
  }
  const data=await new GLTFExporter().parseAsync(scene,{binary:true});
  await writeFile(new URL(name+'.glb',out),Buffer.from(data));
  console.log({name,parts,triangles,surfaces:bins.size,bytes:data.byteLength});
  bins.clear();
}

// The parameter domain stays in metres after the cloth has folded over an edge.
// A short dark trough to one side of every ridge forms biased compression folds.
const gauss=x=>Math.exp(-x*x);
const clamp=x=>Math.min(1,Math.max(0,x));
function bunch(n,lx,lz,w,h,len,ang=0,span=pi){
  const ridges=Array.from({length:n},()=>{
    const a=ang+(rand()-.5)*span;
    return [(rand()-.5)*lx,(rand()-.5)*lz,Math.cos(a),Math.sin(a),
      w*(.4+rand()), h*(.3+rand()), len*(.3+rand()), rand()-.5];
  });
  return (x,z)=>{
    let sum=0;
    for(const [cx,cz,c,s,width,height,length,bias] of ridges){
      const v=((x-cx)*c+(z-cz)*s)/length;
      if(Math.abs(v)>2.3)continue;
      const u=(-(x-cx)*s+(z-cz)*c)/width+bias*v*v;
      if(Math.abs(u)<3.6) sum+=height*gauss(v)*(gauss(u)-.54*gauss(u-1.32));
    }
    return sum;
  }
}
function skin(m,f,n,k,sx,sy,reverse=false){
  const g=new T.BufferGeometry(),v=[],uv=[],idx=[];
  for(let j=0;j<=k;j++)for(let i=0;i<=n;i++){
    v.push(...f(i/n,j/k)); uv.push(sx*i/n,sy*j/k);
    const a=j*(n+1)+i,b=a+n+1;
    if(i<n&&j<k) idx.push(...(reverse?[a,a+1,b,b,a+1,b+1]:[a,b,a+1,b,b+1,a+1]));
  }
  g.setAttribute('position',new T.Float32BufferAttribute(v,3));
  g.setAttribute('uv',new T.Float32BufferAttribute(uv,2));
  g.setIndex(idx);g.computeVertexNormals();
  // Horizon occlusion gathered along eight rays in pattern space. This survives
  // mesh simplification and picks up valleys finer than the screen-space AO.
  const levels=[],normal=g.attributes.normal.array;
  for(let j=0;j<=k;j++)for(let i=0;i<=n;i++){
    let sum=0;
    const a=(j*(n+1)+i)*3;
    for(let dj=-1;dj<=1;dj++)for(let di=-1;di<=1;di++){
      if(di===0&&dj===0)continue;
      let horizon=0;
      for(let t of [1,2,4,7,11,18]){
        const x=i+t*di,z=j+t*dj;
        if(x<0||x>n||z<0||z>k)break;
        const b=(z*(n+1)+x)*3;
        const dx=v[b]-v[a],dy=v[b+1]-v[a+1],dz=v[b+2]-v[a+2];
        const d=Math.sqrt(dx*dx+dy*dy+dz*dz);
        const dot=(dx*normal[a]+dy*normal[a+1]+dz*normal[a+2])/(d+.001);
        horizon=Math.max(horizon,dot*(1-d*3.8));
      }
      sum+=horizon;
    }
    const ao=Math.exp(-.36*sum);
    levels.push(ao,ao,ao);
  }
  g.setAttribute('color',new T.Float32BufferAttribute(levels,3));
  part(m,g);
}
function seam(m,f,u,v,du,dv,r=.002,n=52){
  line(m,Array.from({length:n+1},(_,i)=>f(u+du*i/n,v+dv*i/n)),r,n);
}
function edges(m,f,r=.003,n=52){
  for (let s of [0,1]){
    seam(m,f,s,0,0,1,r,n);seam(m,f,0,s,1,0,r,n);
  }
}
function pillow(p,r,m,w,d,h,flat=false){
  const creases=bunch(28,w,d,.019,.009,.103);
  const orient=(p[2]<0?-1:1);
  local(p,r,()=>{
    for (let s of S){
      const f=(u,v)=>{
        const x=u*2-1,z=v*2-1;
        const b=(1-x*x)*(1-z*z), puff=Math.pow(b,.36);
        const pinch=creases(x*w*.5,z*d*.5)*Math.min(1,5*puff)*(flat?.35:1);
        // The cotton case is gathered into the side seams. The centre sags under
        // the weight of the sleeper, while the four corners have very little fill.
        const dip=gauss((x-.122)/.59)*gauss((z+.18*orient)/.46);
        const edge=gauss((Math.abs(x)-.81)/.27)*gauss((z-.26*x)/.084);
        const lobe=gauss((Math.abs(z)-.73)/.39)*gauss((x+.18*z)/.115);
        const face=h*(puff*(1.03-.27*dip-.105*edge-.14*lobe));
        const curl=.109*x*z+.134*z*z-.071*gauss((z+.28*orient)/.21);
        const shapeX=x*(.50-.026*z*z-.018*gauss((z-.032)/.32))+.013*z+.008*gauss((z-.42)/.13);
        const shapeZ=z*(.50-.017*x*x-.016*gauss((x+.41)/.17));
        return [shapeX*w,s*(face+pinch)+h*curl,shapeZ*d];
      };
      skin(m,f,52,56,w,d,s<0);
      if(s>0){ edges(m,f,.0023); seam(m,f,0,.90,1,0,.00145); }
    }
  });
}
// Upholstered frame with tapered legs, a sprung mattress and a slatted oak back.
local([5.72,0,-.25],[0,0,0],()=>{
  for(const x of S)for(const z of S)spin('walnut',[.95*x,.503,.73*z],[[0,.027],[.112,.037],[.155,.042]],12);
  box('ticking',[0,.717,0],[2.026,.216,1.572],.046);
  box('cotton',[0,.925,0],[1.997,.253,1.523],.08);
  for(const s of S){
    box('walnut',[.009,.746,.79*s],[2.053,.206,.033],.007);
    box('walnut',[1.016,1.066,.795*s],[.063,1.124,.065],.009);
    for (let k of [.862,.996]) rod('piping',[-.926,k,.755*s],[.93,k,.755*s],.003);
  }
  box('walnut',[-1.004,.73,0],[.034,.192,1.563],.007);
  for (let h of [.974,1.554])box('ash',[1.016,h,0],[.052,.094,1.546],.009);
  for (let i=-5;i<=5;i++)box('ash',[1.018,1.268,i*.139],[.032,.495,.079],.011);
  pillow([.767,1.239,-.356],[-.058,-.13,1.07],'ticking',.527,.744,.142);
  pillow([.547,1.131,-.378],[-.042,-.135,.251],'cotton',.468,.684,.103);
  pillow([.777,1.222,.378],[-.068,.081,.981],'ticking',.519,.73,.134);
  pillow([.517,1.163,.333],[.024,.19,.435],'cotton',.492,.717,.112);
  const rumple=bunch(53,1.92,2.025,.072,.043,.299), fine=bunch(114,1.9,2,.021,.009,.132);
  const foot=bunch(16,1.86,.74,.035,.03,.266,pi/2,.68);
  function roll(t,r){
    const angle=Math.min(t/r,pi/2),tail=t-r*angle;
    return [angle,r*Math.sin(angle),r*(1-Math.cos(angle))+tail];
  }
  function drop(x,z,lift=0){
    const tx=Math.max(0,-x-.921),tz=Math.max(0,Math.abs(z)-.68);
    const [a,dx,dy]=roll(tx,.153), [b,dz,ey]=roll(tz,.148);
    const shadow=.079*gauss((x-.35+z*.11)/.28)*gauss((z+.334)/.43);
    const h=.068*Math.tanh((rumple(x,z)+fine(x,z))/.073)+shadow+.032*gauss((x+.71+z*.4)/.167)+lift;
    // At the free corners the excess length fans out past the two hems.
    const corner=Math.sqrt(tx*tz)*.34;
    return [x+tx-dx-(h+.119*tx+corner)*Math.sin(a),
      1.128-Math.hypot(dy,ey)+h*Math.cos(a)*Math.cos(b),
      z+Math.sign(z)*(dz-tz+(h+.13*tz+corner)*Math.sin(b))];
  }
  function duvet(u,v){
    const z=(v-.49)*2.196+.032*(u-.5),x=-1.474+u*(1.848+.136*z-.168*gauss((z+.45)/.22));
    return drop(x,z,.016*gauss((u-.984)*37));
  }
  skin('quilt',duvet,142,155,1.85,2.20);
  edges('quilt',duvet,.009,142);
  seam('ticking',duvet,.978,0,0,1,.003,140);
  function turnback(u,v){
    const z=(v-.49)*2.18+.016,x=.366+.136*z-.168*gauss((z+.45)/.22)-.24*(1-u)+.035*gauss(z/.29);
    return drop(x,z,.012+.033*Math.sin(pi*u)+.011*gauss((u-.03)*14));
  }
  skin('cotton',turnback,24,134,.24,2.18);
  edges('cotton',turnback,.005,96);
  seam('piping',turnback,.056,0,0,1,.0028,126);
  function throwFn(u,v){
    const z=(v-.483)*2.388,x=-1.387+u*.641+.078*z+.066*gauss((z+.3)/.25)-.036*gauss((z-.13)/.16);
    const tail=gauss((z-.487-.26*u)/.073)*.019-.014*gauss((z-.348-.27*u)/.082);
    return drop(x,z,.04+.71*foot(z,x+1.037)+.023*gauss((u-.87+.04*z)/.083)+tail);
  }
  skin('wool',throwFn,52,168,.64,2.39);
  edges('wool',throwFn,.004,126);
  for(let i=0;i<68;i++){
    const v=(i+.3)/68,p=throwFn(0,v);
    const curl=.03*(rand()-.5),hang=.023+.032*rand(),bend=.013*rand();
    const knot=[p[0]-bend,p[1]-.011,p[2]+curl*.31];
    for(let j=-1;j<=1;j++){
      const root=throwFn(0,v+j*.003);
      rod('wool',root,knot,.0022,5);
      const tip=[p[0]-bend*1.26,p[1]-hang+j*.003,p[2]+curl+j*.0041];
      line('wool',[knot,[p[0]-bend*2,p[1]-.017,p[2]+curl*.73],tip],.00167,4);
    }
  }
});

// Finger-jointed drawer boxes. Keep shadow gaps, runners and inside walls visible.
function handle(p){
  local(p,[0,0,0],()=>{
    for (let s of S){
      spin('brass',[s*.071,0,0],[[0,.019],[.002,.019],[.003,.015],[.005,.014],[.006,.008],[.012,.006],[.016,.007],[.023,.005],[.024,0]],24,[0,0,-1]);
      ring('ebony',[s*.071,0,-.003],.014,.0007,Z,20);
    }
    line('brass',[[-.071,0,-.018],[-.064,-.009,-.029],[-.056,-.022,-.036],[0,-.026,-.038],[.056,-.022,-.036],[.064,-.009,-.029],[.071,0,-.018]],.004,32);
    rod('brass',[-.043,-.025,-.037],[.043,-.025,-.037],.0059);
  });
}
function foot(p){
  spin('walnut',p,[[0,.024],[.009,.024],[.013,.021],[.072,.029],[.075,.033],[.079,.032],[.081,.028],[.097,.032],[.11,.032]],14);
}
local([4,.503,1.22],[0,0,0],()=>{
  box('ash',[0,.8385,0],[1.326,.037,.5],.008);
  box('walnut',[0,.808,0],[1.296,.024,.481],.004);
  box('walnut',[0,.106,0],[1.295,.036,.477],.007);
  box('ebony',[0,.455,.219],[1.24,.69,.021]);
  for (let s of S){
    for(let t of S)foot([.588*s,0,.179*t]);
    box('walnut',[.619*s,.46,.003],[.032,.694,.446],.006);
    for(let t of S)box('ash',[.621*s,.461,.211*t],[.048,.699,.045],.005);
  }
  box('walnut',[0,.46,.002],[.022,.694,.446],.003);
  for(let j=0;j<3;j++){
    const y=.235+j*.224;
    if(j)box('walnut',[0,y-.112,-.012],[1.246,.019,.402]);
    for(let s of S){
      const pull=s===(j===1?-1:1)?[.21,.314,.26][j]:0;
      local([s*.306,y,-.224-pull],[0,0,0],()=>{
        box('ash',[0,0,0],[.582,.214,.024],.006);
        box('walnut',[0,0,-.012],[.553,.184,.008],.005);
        box('ash',[0,0,-.015],[.537,.168,.007],.004);
        handle([0,.015,-.018]);
        if(!pull)return;
        box('ash',[0,-.091,.217],[.548,.011,.405],.001);
        box('ash',[0,-.01,.408],[.546,.158,.015],.002);
        for (let t of S){
          box('ash',[t*.277,-.011,.212],[.016,.182,.398],.002);
          box('walnut',[t*.286,-.059,.216],[.004,.022,.38],.001);
          for(let i=0;i<4;i++)box('walnut',[t*.285,-.074+i*.043,.024],[.001,.018,.02]);
        }
        const cloths=['ticking','flannel','denim','cotton','quilt'];
        for(let i=0;i<2;i++){
          for(let k=0;k<2;k++)local([-.126+i*.255,-.061+k*.047,.199+.027*rand()],[0,(rand()-.4)*.11,0],()=>{
            const m=cloths[(i+k+j*2)%5];
            box(m,[0,0,0],[.238,.05,.304],.024);
            line(m,[[-.114,-.006,-.14],[-.081,-.006,-.15],[.098,-.006,-.15],[.104,-.006,-.14]],.0025,16);
          });
        }
        if(j>0)pillow([.117,.046,.193],[.05,-.17,.11],cloths[j+1],.216,.33,.057,true);
        const ruffle=bunch(21,.219,.299,.025,.013,.098);
        const bundle=(u,v)=>{
          const x=(u-.5)*.223,z=(v-.5)*.287;
          const crown=Math.pow(16*u*(1-u)*v*(1-v),.42);
          return [x-.118,.012+crown*(.044+ruffle(x,z)),z+.199];
        };
        skin(cloths[(3+j)%5],bundle,27,29,.225,.287);
        edges(cloths[(3+j)%5],bundle,.002,24);
      });
    }
  }
});
// Pair of matching bedside tables, book stack, enamel case, and a turned reading lamp.
for(let z of [-1.381,.931])local([6.445,.503,z],[0,pi/2,0],()=>{
  box('ash',[0,.534,0],[.501,.032,.452],.007);
  box('walnut',[0,.502,0],[.482,.032,.436],.005);
  box('walnut',[0,.401,0],[.438,.17,.408],.006);
  box('ash',[0,.403,-.211],[.38,.136,.021],.006);
  handle([0,.012+.403,-.221]);
  box('ash',[0,.137,0],[.452,.026,.412],.006);
  for(let s of S)for(let t of S){
    foot([s*.209,0,t*.178]);
    box('ash',[s*.209,.285,t*.178],[.044,.409,.044],.005);
  }
});
local([6.437,1.053,.935],[0,-.082,0],()=>{
  box('oxblood',[0,.037,0],[.206,.074,.157],.015);
  box('brass',[0,.071,0],[.205,.004,.155],.0018);
  box('oxblood',[0,.089,0],[.206,.033,.157],.009);
  for (let s of S){
    rod('brass',[s*.085,.105,-.061],[s*.085,.105,.061],.0013);
    rod('brass',[-.085,.105,.061*s],[.085,.105,.061*s],.0013);
  }
  box('brass',[-.105,.068,0],[.007,.031,.034],.003);
  cyl('ebony',[-.109,.067,0],.003,.001,X);
  box('ebony',[-.109,.063,0],[.001,.007,.003]);
});
for(let i=0;i<3;i++)local([6.354,1.053+.031*i,-1.443],[0,-.095+i*.139,0],()=>{
  const m=['ink','oxblood','walnut'][i];
  box('paper',[0,.0155,0],[.139,.027,.2],.002);
  for(let h of [.001,.03])box(m,[0,h,0],[.145,.002,.208],.001);
  box(m,[-.071,.0155,0],[.008,.031,.208],.004);
  for(let s of S)box('brass',[-.075,.0155,.085*s],[.001,.027,.003]);
});
local([6.542,1.053,-1.292],[0,0,0],()=>{
  spin('sage',[0,0,0],[[0,.058],[.013,.06],[.02,.05],[.05,.059],[.08,.077],[.122,.081],[.151,.069],[.181,.035],[.198,.031],[.201,0]]);
  cyl('brass',[0,.261,0],.014,.132);
  spin('ivory',[0,.255,0],[[0,.147],[.191,.104],[.191,.102],[0,.145],[0,.147]],64);
  ring('ash',[0,.255,0],.146,.003);
  ring('ash',[0,.446,0],.103,.003);
  spin('filament',[0,.323,0],[[0,.021],[.036,.032],[.056,.027],[.069,.011],[.073,0]]);
});

// Garments have actual cut patterns. The back panel remains below the neck opening.
// Along the edges their thickness vanishes into a rolled or stitched seam.
function shirt(x,z,a,m,sleeveLength,placket){
  local([x,.507,z],[0,a,0],()=>{
    const bunching=bunch(23,.454,.396,.033,.031,.135,.38,pi);
    const wrinkles=bunch(27,.452,.465,.012,.007,.068);
    function body(u,v){
      const z=(v-.5)*(.432-.031*gauss((u-.57)/.17))+.038*gauss((u-.49)/.174)-.024*u;
      const yoke=.089*gauss(z/.063)+.034*gauss((Math.abs(z)-.216)/.062);
      const x=(u-.5)*.501+(1-u)*yoke+.026*gauss((z-.126)/.062)*u;
      const lift=clamp(12*u)*clamp(5*(1-u))*clamp(9*v)*clamp(8*(1-v));
      const h=.016+bunching(x,z)+wrinkles(x,z)+.023*gauss((z+.031+.168*x)/.057);
      const drape=.046*Math.tanh(h/.048);
      const hem=.013*gauss((v-.36)/.077)*gauss((u-.87)/.157);
      return [x,Math.max(.003,.004+hem+lift*drape),z];
    }
    skin(m,body,56,49,.55,.46);
    edges(m,body,.0023);
    seam(m,body,.967,0,0,1,.0016);
    // Lower yoke, visible inside a knitted rib collar.
    skin(m,(u,v)=>[-.242+.131*u,.002+.003*(1-u),.222*(v-.5)],9,11,.131,.222);
    box('paper',[-.218,.0057,0],[.028,.0011,.042]);
    for(let i=0;i<3;i++)box('ink',[-.223+.004*i,.0064,0],[.001,.0003,.021+i*.003]);
    skin(m,(u,v)=>{
      const t=(v-.5)*.482+.5;const [x,y,z]=body(.012,t);
      return [x+.021*u,y+.005+.01*Math.sin(u*pi),z];
    },6,60,.021,.2);
    if(placket){
      for(let s of S){
        const collar=(u,v)=>{
          const [x,y,z]=body(.012,.5+s*(.009+.21*v));
          return [x+u*(.068-.046*v),y+.009+.022*Math.sin(u*pi+.52)*(1-.6*v),z+s*.05*u];
        };
        skin(m,collar,14,21,.06,.12,s<0);
        edges(m,collar,.0021,20);
      }
      const band=(u,v)=>{
        const [x,y,z]=body(u,.476+v*.06);
        return [x,y+.003,z];
      };
      skin(m,band,56,6,.55,.03);
      edges(m,band,.0013);
      for(let i=0;i<6;i++){
        const [x,y,z]=band(.084+i*.162,.5);
        cyl('paper',[x,y+.003,z],.006,.002,Y,12);
      }
    }
    for(let s of S){
      const folds=bunch(18,sleeveLength,.15,.017,.012,.119,pi/2,.74);
      const sleeve=(u,v)=>{
        const w=.182-.046*u, x=-.144+(v-.5)*w+u*u*(s<0?.071:.084);
        const z=s*(.190+u*sleeveLength-(v-.5)*.061*u);
        const lift=clamp(v*5)*clamp((1-v)*5)*clamp((1-u)*6);
        return [x,.003+lift*Math.max(0,.024+folds((u-.5)*sleeveLength,(v-.5)*w)),z];
      };
      skin(m,sleeve,27,17,sleeveLength,.175,s>0);
      edges(m,sleeve,.0023,18);
      seam('piping',sleeve,.84,0,0,1,.0016,22);
      seam(m,sleeve,.93,0,0,1,.0015,22);
    }
  });
}
shirt(3.922,-.13,.215,'flannel',.197,true);
shirt(4.195,.472,1.90,'cotton',.113,false);
local([3.982,.507,-.839],[0,-.308,0],()=>{
  const folds=bunch(45,.84,.367,.022,.018,.142,pi/2,1.57);
  for(let s of S){
    const leg=(u,v)=>{
      const width=.203-.064*u,u2=gauss((u-.551)/.167);
      const x=.381-u*(.806+s*.069)+s*(v-.5)*.041*u2;
      const z=.081*u2-.09*u*u+s*(width*v+.062*u-.023*gauss(u/.285));
      const y=.013+.022*u2+.031*Math.tanh(folds(x,z)/.032)+.025*gauss((x-.243)/.16);
      return [x,.004+clamp(6*(1-u))*clamp(6*(1-v))*clamp(5*v+5*clamp(1-u*3))*Math.max(y,0),z];
    };
    skin('denim',leg,68,29,.86,.195,s>0);
    seam('denim',leg,0,1,1,0,.003,56);
    seam('tan',leg,0,.958,1,0,.0016,56);
    seam('tan',leg,.966,0,0,1,.002,18);
    seam('denim',leg,1,0,0,1,.005,18);
    seam('tan',leg,.071,0,0,1,.0016,22);
    seam('tan',leg,.092,.488,.123,.481,.0019,21);
    const waist=(u,v)=>{
      const [x,y,z]=leg(0,v);
      return [x-.015*Math.sin(pi*u),y*(1-u),z];
    };
    skin('denim',waist,6,29,.04,.195,s>0);
    const loop=(u,v)=>{
      const [x,y,z]=leg(.081*u,.268+.078*v);
      return [x,y+.003+.006*Math.sin(u*pi),z];
    };
    skin('denim',loop,8,5,.064,.015,s>0);
    seam('tan',loop,0,0,1,0,.001,12);
    seam('tan',loop,0,1,1,0,.001,12);
    if(s>0){
      seam('tan',leg,.032,.118,.275,0,.0013,25);
      seam('tan',leg,.092,.279,.126,-.174,.0014,25);
      const [fx,fy,fz]=leg(.027,.11);
      cyl('brass',[fx,fy+.002,fz],.008,.004,Y,22);
    }
    const [x,y,z]=leg(.084,.51);
    cyl('brass',[x,y+.003,z],.004,.004,Y,12);
  }
});
await save('bedroom');


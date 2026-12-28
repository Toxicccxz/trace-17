// Original vehicle studies only. For the street fleet use vehicle_fit.mjs.
// Y-up vehicles in metres. Run with node vehicles.mjs path/to/node_modules/three (r180).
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
const out=new URL('./.vehicle_studies/',import.meta.url);
await mkdir(out,{recursive:true});
globalThis.FileReader=class { async readAsArrayBuffer(blob){ this.result=await blob.arrayBuffer(); this.onloadend(); } };
const palette={
  Body:[0x252c33,.2,.44], Shadow:[0x0e0e10,.78], Molding:[0x212228,.46,.08],
  Rubber:[0x242525,.85], Alloy:[0xa7aaae,.29,.78], Bright:[0xcfd4d7,.16,.85],
  Tint:[0x162126,.085,.35], Reflector:[0xfff5de,.21,.49],
  Brake:[0x9e0b12,.13,.27], Ruby:[0xd01b0d,.16,.22,0x420503], Amber:[0xc77918,.2,.14],
  Porcelain:[0xe6e7df,.3,.21], Ink:[0x132646,.33], StrobeRed:[0xb0130d,.16], StrobeBlue:[0x164ab9,.16]
};
const V=p=>new T.Vector3(...p), X=[1,0,0],Y=[0,1,0],Z=[0,0,1], sides=[-1,1],pi=Math.PI, tau=2*pi;
const linear=(a,b,t)=>a+(b-a)*t;
const unit=(n,fn)=>Array.from({length:n+1},(_,i)=>fn(i/n));
const bins=new Map();
function put(m,g,p=[0,0,0],rotation) {
  if(rotation)g.applyQuaternion(rotation.isQuaternion?rotation:new T.Quaternion().setFromEuler(new T.Euler(...rotation)));
  g.translate(...p);
  if(!g.attributes.normal)g.computeVertexNormals();
  g.deleteAttribute('uv');
  if(!g.index)g=mergeVertices(g,1e-6);
  if(!bins.has(m))bins.set(m,[]);
  bins.get(m).push(g);
}
function box(m,p,d,b=0,r){
  put(m,b?new RoundedBoxGeometry(...d,1,Math.min(b,.495*Math.min(...d))):new T.BoxGeometry(...d),p,r);
}
const axis=(a,b)=>new T.Quaternion().setFromUnitVectors(V(a),V(b).normalize());
const cyl=(m,p,r,h,a=Z,n=24)=>put(m,new T.CylinderGeometry(r,r,h,n),p,axis(Y,a));
const rod=(m,a,b,r,n=8)=>cyl(m,V(a).lerp(V(b),.5).toArray(),r,V(a).distanceTo(V(b)),V(b).sub(V(a)).toArray(),n);
const ring=(m,p,r,t,a=Z,n=40)=>put(m,new T.TorusGeometry(r,t,6,n),p,axis(Z,a));
function trim(m,list,r,n=18) {
  put(m,new T.TubeGeometry(new T.CatmullRomCurve3(list.map(V)),n,r,6));
}
function lettering(m,text,p,h,w,angle,warp){
  const g=new TextGeometry(text,{font,size:h,depth:.001,bevelEnabled:false,curveSegments:2});
  g.center();g.computeBoundingBox();
  g.scale(w/(g.boundingBox.max.x-g.boundingBox.min.x),1,1);
  g.rotateY(angle);g.translate(...p);
  if(warp){
    const pos=g.attributes.position;
    for(let i=0;i<pos.count;i++)pos.setZ(i,pos.getZ(i)+warp(pos.getX(i),pos.getY(i)));
  }
  put(m,g);
}
// Sample patches with consistent shared normals and outward winding on both flanks.
function patch(m,n,k,pt,reverse=false) {
  const v=[],ix=[];
  for(let j=0;j<=k;j++)for(let i=0;i<=n;i++){
    const a=v.length/3,b=a+1,c=a+n+1,d=c+1;
    v.push(...pt(i/n,j/k));
    if(i<n&&j<k)ix.push(...(reverse?[a,c,b,b,c,d]:[a,b,c,b,d,c]));
  }
  const g=new T.BufferGeometry();
  g.setAttribute('position',new T.Float32BufferAttribute(v,3));
  g.setIndex(ix);
  put(m,g);
}
function wheel(x,s,R,W,police) {
  const center=R-.004, rim=R*.63, z=W-.147;
  const profile=[[-.12,rim],[-.127,R*.85],[-.116,R*.96],[-.087,R],[-.064,R],[-.061,R-.008],[-.055,R-.008],[-.052,R],[-.008,R],[-.006,R-.008],[.006,R-.008],[.008,R],[.052,R],[.055,R-.008],[.061,R-.008],[.064,R],[.087,R],[.108,R-.009],[.123,R-.036],[.126,R-.073],[.117,rim]];
  put('Rubber',new T.LatheGeometry(profile.map(([h,r])=>new T.Vector2(r,h)),48),[x,center,s*z],axis(Y,[0,0,s]));
  const hub=(offset,dx=0,dy=0)=>[x+dx,center+dy,s*(z+offset)];
  ring('Rubber',hub(.123),R-.048,.003);
  cyl('Shadow',hub(.055),rim+.007,.12,Z,44);
  cyl('Molding',hub(.114),rim*.82,.012,Z,40);
  ring('Alloy',hub(.117),rim,.011);
  ring('Bright',hub(.12),rim-.013,.004);
  const metal=police?'Molding':'Alloy';
  for(let i=0;i<(police?12:5);i++){
    const a=tau*i/(police?12:5);
    const offset=(r,a)=>hub(.123,r*Math.cos(a),r*Math.sin(a));
    if(police){
      box(metal,offset(rim*.64,a),[rim*.64,.052,.016],0,[0,0,a]);
    }else{
      for(const j of sides) rod(metal,offset(.039,a),offset(rim-.012,a+j*.163),.014);
    }
  }
  cyl(metal,hub(.121),rim*(police?.57:.34),.027);
  cyl('Alloy',hub(.14),.047,.023);
  cyl('Bright',hub(.153),.031,.006);
  for(let i=0;i<5;i++)cyl('Bright',hub(.136,.056*Math.cos(tau*i/5),.056*Math.sin(tau*i/5)),.01,.018,Z,6);
}
function build(suv,police) {
  const L=suv?2.48:2.365, W=suv?.995:.914, R=suv?.366:.331, axle=suv?1.46:1.385;
  const belt=suv?1.145:.99, top=suv?1.734:1.421, base=suv?.25:.187;
  const arch=R+.055;
  const width=x=>W-.025*(x/L)**4-.12*(x/L)**16;
  const shoulder=x=>belt-(x>1.09?(suv?.118:.19)*((x-1.09)/(L-1.09))**1.6:x<-1.92?.042*((-x-1.92)/(L-1.92))**1.5:0);
  const sill=x=>{
    const d=Math.abs(Math.abs(x)-axle);
    return d<=arch?R+Math.sqrt(Math.max(0,arch**2-d**2)):base+.066*(x/L)**10;
  };
  const flank=(x,y)=>{
    const t=(y-base)/(shoulder(x)-base);
    return width(x)-.052*(2*t-.93)**4-.012*Math.sin(pi*t*2)-.023*(1-t)**5;
  };
  const crown=(x,t)=>{
    const press=.019*Math.exp(-90*(Math.abs(t)-.68)**2)*Math.max(0,Math.min(1,(x-1.005)*4));
    return [x,shoulder(x)+.036*(1-t*t)+press,t*flank(x,shoulder(x))];
  };
  const xs=unit(60,t=>linear(-L,L,t));
  for(const i of sides){
    for(const d of sides)xs.push(i*axle+d*(arch+.004));
    xs.push(...unit(30,t=>i*axle+arch*Math.cos(pi*t)));
  }
  xs.sort((a,b)=>a-b);
  const sample=t=>xs[Math.round(t*(xs.length-1))];
  patch('Body',xs.length-1,14,(u,v)=>crown(sample(u),2*v-1),true);
  box('Shadow',[0,base+.12,0],[2*L-.19,.26,2*W-.49],.075);
  for(const s of sides){
    const side=(x,y,d=0)=>[x,y,s*(flank(x,y)+d)];
    patch('Body',xs.length-1,16,(u,v)=>{
      const x=sample(u);return side(x,linear(sill(x),shoulder(x),v));
    },s<0);
    patch('Body',18,16,(u,v)=>{
      const x=L*s,t=2*u-1,y=linear(sill(x),shoulder(x),v);
      return [x,y+.036*(1-t*t)*v**7,t*flank(x,y)];
    },s>0);
    for(const i of sides){
      const center=i*axle;
      wheel(center,s,R,W,police);
      // Recessed wheelhouse lining, rolled lip and fender flare.
      patch('Shadow',30,2,(u,v)=>{
        const x=center+arch*Math.cos(pi*u),y=R+arch*Math.sin(pi*u);
        return side(x,y,-v*.33);
      },s<0);
      cyl('Shadow',[center,arch+.01,s*(W-.316)],arch,.03,Z,38);
      const lip=unit(30,t=>side(center+arch*Math.cos(pi*t),R+arch*Math.sin(pi*t),.004));
      for(const j of sides){
        const x=center+j*arch;
        lip[j===1?'unshift':'push'](side(x,base+.015));
      }
      trim(suv?'Molding':'Body',lip,suv?.025:.012,42);
    }
    box('Molding',[0,base+.018,s*(W-.106)],[(axle-arch)*2,.108,.107],.024);
    const front=.95,rear=suv?-1.22:-1.17,mid=-.12;
    const panel=(u,v,d)=>{
      const x=linear(rear,front,u);
      return side(x,linear(Math.max(base+.099,sill(x)+.02),belt-.009,v),d);
    };
    if(police) {
      patch('Porcelain',52,20,(u,v)=>panel(u,v,.004),s<0);
      for(const [h,size] of [[.514,.053],[.563,.013]]){
        patch('Ink',10,1,(u,v)=>side(linear(-1.035,.95,u),h+size*v,.009),s<0);
      }
      lettering('Ink','POLICE',[-.09,.761,0],.195,1.49,s>0?0:pi,(x,y)=>s*(flank(x,y)+.012));
      lettering('Porcelain','911',[-1.78,.967,0],.09,.24,s>0?0:pi,(x,y)=>s*(flank(x,y)+.008));
    }
    for(const x of [rear,mid,front]){
      trim('Shadow',unit(14,t=>side(x+.034*Math.sin(t*pi),linear(Math.max(sill(x)+.014,base+.101),belt,t),.009)),.005);
    }
    for(const x of [rear+.188,mid+.18]){
      box('Shadow',side(x,belt-.129),[.196,.048,.017],.008);
      box(police?'Molding':'Bright',side(x,belt-.121,.021),[.169,.027,.041],.013);
    }
    trim('Molding',unit(18,u=>side(linear(-axle+arch,axle-arch,u),base+.099,.008)),.007);
    // Shoulder crease, bonnet shut lines and side markers.
    trim('Body',unit(30,t=>side(linear(-L+.22,L-.23,t),shoulder(linear(-L+.22,L-.23,t))-.065)),.009);
    trim('Shadow',unit(24,t=>crown(linear(1.08,L,t),s*.814)),.004);
    box('Amber',side(L-.332,shoulder(L-.332)-.114,.003),[.097,.044,.017],.007,[0,s*.16,0]);
  }
  const rear0=suv?-2.316:-1.875, rear1=suv?-2.011:-1.089;
  const front0=1.052,front1=suv?.367:.235;
  const edge=(f,t)=>linear(f>0?front0:rear0,f>0?front1:rear1,t)+f*.046*Math.sin(pi*t);
  const span=t=>linear(W-.085,W-(suv?.232:.244),t)+.016*Math.sin(pi*t);
  const height=t=>linear(belt+.002,top,t);
  const glass=(s,u,t)=>[linear(edge(-1,t),edge(1,t),u),height(t),s*span(t)];
  const screen=(s,u,t)=>[edge(s,t)+s*.098*(1-u*u),height(t)+(1-u*u)*linear(.022,.041,t),u*span(t)];
  const roof=(u,v)=>[linear(edge(-1,1)-.098*(1-v*v),edge(1,1)+.098*(1-v*v),u),top+.041*(1-v*v)+.021*Math.sin(pi*u),v*span(1)];
  patch('Body',24,18,(u,v)=>roof(u,2*v-1),true);
  const dark=police?'Molding':'Bright';
  for(const s of sides){
    patch('Tint',8,12,(u,v)=>glass(s,u,v),s<0);
    patch('Tint',20,10,(u,v)=>screen(s,2*u-1,v),s>0);
    patch('Body',30,3,(u,v)=>{
      const [x,y,z]=glass(s,u,0);
      return [x,y-.117*v,z*(1-.107*v)];
    },s>0);
    patch('Body',24,4,(u,v)=>{
      const [x,y,z]=screen(s,2*u-1,0);
      return [x,y-.137*v,z*(1-.112*v)];
    },s<0);
    for(const end of [0,1]){
      trim('Body',unit(12,t=>glass(s,end,t)),end?.044:(suv?.078:.081));
      trim(end?'Body':dark,unit(18,u=>glass(s,u,end)),end?.041:.019);
      trim('Body',unit(20,u=>screen(s,2*u-1,end)),.037);
    }
    for(const x of suv?[-1.305,-.12]:[-.12]) {
      patch('Molding',2,8,(u,v)=>[x+(u-.5)*.116-.048*v,height(v),s*(span(v)+.007)],s<0);
      trim('Shadow',unit(10,t=>[x-.048*t,height(t),s*(span(t)+.008)]),.005);
    }
    // Rear-view mirrors with glass, turn signal strip and support stalk.
    rod('Molding',[.799,belt+.07,s*(W-.117)],[.756,belt+.111,s*(W+.068)],.032);
    box('Molding',[.771,belt+.144,s*(W+.093)],[.156,.149,.241],.063,[0,s*.19,0]);
    box('Bright',[.696,belt+.144,s*(W+.105)],[.012,.103,.18],.005,[0,s*.19,0]);
    box('Reflector',[.845,belt+.144,s*(W+.1)],[.009,.017,.149],.004,[0,s*.19,0]);
    if(suv){
      trim('Molding',[[-1.971,top+.034,s*.66],[-1.81,top+.081,s*.66],[-.41,top+.091,s*.66],[.044,top+.045,s*.66]],.023);
    }
    // Silhouettes under the tinted glass.
    for(const x of [-1.098,-.151]){
      box('Molding',[x,belt+.035,s*.438],[.15,.42,.476],.063,[0,0,.19]);
      box('Shadow',[x-.058,belt+.296,s*.438],[.158,.174,.277],.067);
    }
    const sweep=s*.396;
    trim('Molding',[screen(1,sweep+.386,.112),screen(1,sweep,.135),screen(1,sweep-.335,.138)],.012);
  }
  patch('Shadow',24,20,(u,v)=>{
    const [x,y,z]=crown(linear(rear0-.047,front0+.019,u),v*1.926-.963);
    return [x,y+.013,z];
  },true);
  box('Molding',[.789,belt+.044,0],[.46,.091,W*1.75],.044);
  ring('Shadow',[.456,belt+.09,-.433],.178,.017,[1,.39,0]);
  box('Shadow',[(rear1+front1)*.5,top-.049,0],[front1-rear1+.024,.048,W*1.397],.022);
  box('Molding',[front1+.047,top-.141,0],[.061,.074,.234],.028);
  rod('Molding',[front1,top-.035,0],[front1+.058,top-.145,0],.012);
  if(suv) {
    box('Body',[rear1-.046,top+.016,0],[.236,.076,1.584],.036);
    trim('Molding',unit(14,t=>screen(-1,linear(-.046,.69,t),.145)),.013);
    if(police){
      box('Shadow',[-.644,belt+.259,0],[.036,.461,1.598],.008);
      box('Molding',[-1.702,belt+.092,0],[.813,.172,1.569],.051);
    }
  }
  box('Brake',[rear1-(suv?.164:.066),top+(suv?.016:-.023),0],[.028,.042,.418],.013);
  ends(L,W,belt,base,suv,police);
  if(police)lights(top,L);
}

function plate(x,y,s,police) {
  const angle=s*pi/2;
  box('Shadow',[x,y,0],[.036,.18,.336],.016);
  box('Porcelain',[x+s*.02,y,0],[.011,.153,.305],.005);
  box('Ink',[x+s*.026,y+.059,0],[.003,.026,.289]);
  lettering('Ink',police?'M 1748':'LDC 280',[x+s*.027,y-.009,0],.065,.248,angle);
  lettering('Porcelain',police?'MUNICIPAL':'O H I O',[x+s*.029,y+.059,0],.013,.149,angle);
  for(const i of sides)for(const j of sides)cyl('Alloy',[x+s*.028,y+i*.058,j*.117],.006,.005,X,8);
}
function ends(L,W,belt,base,suv,police) {
  const front=belt-(suv?.225:.28),rear=belt-.195;
  for(const s of sides) {
    // Lower valance, painted bumper cover, black scuff molding and parking sensors.
    box('Molding',[s*(L-.022),base+.069,0],[.239,.218,2*W-.207],.096);
    box('Body',[s*(L-.029),base+.214,0],[.264,.215,2*W-.183],.097);
    box('Molding',[s*(L+.09),base+.135,0],[.033,.028,2*W-.434],.013);
    for(const i of [-.597,-.312,.312,.597]){
      cyl('Molding',[s*(L+.104),base+.238,i],.014,.006,X,12);
    }
    // Wraparound rear lamps, textured reflectors & light pipes.
    const z=s*(W-.332);
    box('Molding',[-L-.005,rear,z],[.077,.218,.383],.037);
    box('Brake',[-L-.026,rear,z],[.061,.197,.364],.029);
    for(let i=-2;i<=2;i++)box('Ruby',[-L-.057,rear+i*.026,z],[.009,.014,.321],.004);
    box('Reflector',[-L-.061,rear-.032,z-s*.058],[.012,.042,.219],.005);
    trim('Ruby',[[-L-.055,rear+.072,z-s*.166],[-L-.057,rear+.077,z+s*.127],[-L-.051,rear+.065,z+s*.161],[-L-.052,rear-.077,z+s*.161],[-L-.052,rear-.078,z-s*.165]],.008);
    box('Brake',[-L+.128,rear,s*(W-.137)],[.389,.167,.08],.039,[0,-s*.297,0]);
    box('Ruby',[-L-.109,base+.177,s*(W-.369)],[.018,.03,.209],.008);
    cyl('Bright',[-L+.016,base-.016,s*.626],.054,.193,X);
    cyl('Shadow',[-L-.084,base-.016,s*.626],.044,.013,X);
    // Bezel, two separate projector cups, LED signature and outer amber turn indicator.
    box('Molding',[L,front,z],[.112,.181,.413],.051);
    box('Alloy',[L+.035,front,z],[.059,.14,.388],.029);
    for(const j of sides){
      const p=z+j*.084;
      cyl('Shadow',[L+.064,front,p],.056,.012,X);
      ring('Bright',[L+.073,front,p],.049,.006,X,20);
      cyl('Bright',[L+.075,front,p],.038,.01,X);
      cyl('Reflector',[L+.081,front,p],.024,.006,X);
    }
    box('Amber',[L+.062,front,z+s*.17],[.033,.11,.039],.015);
    trim('Reflector',[[L+.082,front+.059,z-s*.155],[L+.081,front+.07,z+s*.081],[L+.075,front+.069,z+s*.157],[L+.06,front+.04,z+s*.181]],.008);
    box('Shadow',[L+.089,base+.19,s*(W-.343)],[.042,.095,.198],.019);
    cyl('Alloy',[L+.115,base+.19,s*(W-.356)],.041,.019,X);
    cyl('Reflector',[L+.124,base+.19,s*(W-.356)],.029,.007,X);
  }
  box('Bright',[-L-.031,rear+.012,0],[.036,.036,2*W-.949],.017);
  box('Molding',[-L-.007,rear-.146,0],[.034,.219,.441],.015);
  for(const s of sides){
    trim('Shadow',[[-L-.004,rear+.116,s*.44],[-L-.005,rear-.115,s*.444],[-L-.005,rear-.261,s*.544],[-L-.005,base+.269,s*.569]],.005);
  }
  box('Molding',[-L-.029,rear-.019,0],[.021,.037,.239],.01);
  box('Bright',[-L-.054,rear+.034,0],[.019,.069,.084],.009);
  box('Ink',[-L-.065,rear+.034,0],[.009,.045,.057],.004);
  plate(-L-.027,rear-.146,-1,police);
  if(police){
    lettering('Porcelain','POLICE',[-L-.109,base+.233,0],.105,.799,-pi/2);
    lettering('Porcelain','1748',[-L-.011,rear-.164,.595],.061,.197,-pi/2);
  }else{
    lettering('Alloy',suv?'AWD':'2.4',[-L-.009,rear-.161,.55],.032,.094,-pi/2);
  }
  const gw=2*W-1.024,gh=suv?.35:.26;
  box(police?'Molding':'Bright',[L+.005,front-.067,0],[.097,gh+.034,gw+.032],.047);
  box('Shadow',[L+.035,front-.067,0],[.061,gh,gw],.028);
  for(let j=-4;j<=4;j++)box(police?'Molding':'Alloy',[L+.068,front-.067+j*gh/10,0],[.014,.009,gw-.032]);
  for(let j=-11;j<=11;j++)box('Molding',[L+.067,front-.067,j*gw/24],[.008,gh-.023,.006]);
  box('Bright',[L+.083,front-.032,0],[.026,.084,.113],.011);
  box('Ink',[L+.097,front-.032,0],[.008,.06,.086],.003);
  box('Shadow',[L+.099,base+.19,0],[.027,.107,gw-.055],.012);
  plate(L+.128,base+.223,1,police);
}
function lights(top,L){
  // Pursuit package. Independent banks provide emissive flashes at runtime.
  for(const s of sides){
    const led=s>0?'StrobeBlue':'StrobeRed';
    box('Molding',[-.367,top+.082,s*.478],[.223,.08,.063],.025);
    box('Molding',[L+.172,.674,s*.383],[.12,.686,.042],.02,[0,0,-.023]);
    box('Rubber',[L+.226,.674,s*.383],[.04,.657,.054],.019,[0,0,-.023]);
    box(led,[L+.216,.803,s*.259],[.023,.059,.153],.011);
    box('Molding',[-1.411,top+.044,s*.411],[.106,.059,.091],.025);
    rod('Molding',[-1.411,top+.065,s*.411],[-1.517,top+.371,s*.411],.005);
    for(const i of sides)for(let j=0;j<5;j++) {
      const z=s*(.197+j*.107);
      box(j===0?'Reflector':led,[-.367+i*.126,top+.164,z],[.043,.066,.103],.019);
      for(let k=-2;k<=2;k++)box('Bright',[-.367+i*.149,top+.164,z+k*.018],[.008,.041,.004]);
    }
  }
  for(const h of [.447,.801,.973])rod('Molding',[L+.161,h,-.385],[L+.161,h,.385],.03,12);
  box('Molding',[-.367,top+.162,0],[.238,.109,1.359],.053);
  for(const h of [.117,.207])box('Alloy',[-.367,top+h,0],[.293,.02,1.342],.009);
}
// Add intermediate vertices across wide bumpers and trim before bending.
function splitFascia(g){
  g.computeBoundingBox();
  const {min,max}=g.boundingBox;
  if((max.x>-1.8 && min.x<1.8) || max.z-min.z<.12)return g;
  const p=Array.from(g.attributes.position.array);
  const n=Array.from(g.attributes.normal.array);
  const ix=[],cache=new Map();
  function triangle(a,b,c){
    const span=(i,j)=>Math.abs(p[3*i+2]-p[3*j+2]);
    const ab=span(a,b),bc=span(b,c),ca=span(c,a);
    if(Math.max(ab,bc,ca)<=.12){ix.push(a,b,c);return;}
    if(bc>ab&&bc>=ca)[a,b,c]=[b,c,a];
    else if(ca>ab&&ca>bc)[a,b,c]=[c,a,b];
    const key=Math.min(a,b)+':'+Math.max(a,b);
    let m=cache.get(key);
    if(m===undefined){
      m=p.length/3;
      cache.set(key,m);
      for(let k=0;k<3;k++){
        p.push((p[3*a+k]+p[3*b+k])*.5);
        n.push((n[3*a+k]+n[3*b+k])*.5);
      }
    }
    triangle(a,m,c);
    triangle(m,b,c);
  }
  const idx=g.index.array;
  for(let i=0;i<idx.length;i+=3)triangle(idx[i],idx[i+1],idx[i+2]);
  g.setAttribute('position',new T.Float32BufferAttribute(p,3));
  g.setAttribute('normal',new T.Float32BufferAttribute(n,3));
  g.setIndex(ix);
  return g;
}
async function exportModel(name,suv,police) {
  build(suv,police);
  const scene=new T.Group();
  let count=0;
  for(const [key,parts] of bins){
    const geometry=mergeGeometries(parts.map(splitFascia));
    // Bend the entire fascia together, keeping the lamp fittings and the
    // panels flush with each other. Transform normals by inverse transpose.
    const pos=geometry.attributes.position,nor=geometry.attributes.normal;
    function form(x,y,z) {
      const f=Math.max(0,Math.min((Math.abs(x)-(suv?1.93:1.827))/.432,1));
      const a=f*f*(3-2*f);
      const q=Math.max(0,(Math.abs(z)-.22)/.661);
      const curve=a*(.142*q*q+.036*q);
      const lift=a*.027*q*(x>0?1:-.61);
      return new T.Vector3(x-Math.sign(x)*curve,y+lift,z);
    }
    const m=new T.Matrix3(),j=new T.Matrix4();
    for(let i=0;i<pos.count;i++){
      const x=pos.getX(i),y=pos.getY(i),z=pos.getZ(i);
      if(Math.abs(x)<1.82)continue;
      const p=form(x,y,z);
      pos.setXYZ(i,p.x,p.y,p.z);
      j.makeBasis(form(x+.0001,y,z).sub(p),form(x,y+.0001,z).sub(p),form(x,y,z+.0001).sub(p));
      const n=new T.Vector3().fromBufferAttribute(nor,i).applyNormalMatrix(m.getNormalMatrix(j));
      nor.setXYZ(i,n.x,n.y,n.z);
    }
    for(const a of Object.values(geometry.attributes))assert(a.array.every(Number.isFinite));
    geometry.computeBoundingBox();
    const bounds=geometry.boundingBox;
    assert(bounds.min.y>-.01&&bounds.max.y<2.4&&bounds.max.length()<4&&bounds.min.length()<4,key+JSON.stringify(bounds));
    count+=geometry.index.count/3;
    const [color,roughness,metalness=0,emissive=0]=palette[key];
    const mat=new T.MeshStandardMaterial({name:key,color,roughness,metalness,emissive});
    if(key==='Tint')Object.assign(mat,{transparent:true,opacity:.71});
    const mesh=new T.Mesh(geometry,mat);
    mesh.name=key;
    scene.add(mesh);
  }
  const data=await new GLTFExporter().parseAsync(scene,{binary:true});
  await writeFile(new URL(name+'.glb',out),Buffer.from(data));
  console.log(name,count,'triangles;',bins.size,'materials;',data.byteLength,'bytes');
  bins.clear();
}
await exportModel('patrol',true,true);
await exportModel('sedan',false,false);
await exportModel('crossover',true,false);

// Rumpled basement textiles, relaxed with a small position-based cloth solver.
// node tools/den_cloth.mjs <three r180 package directory>
// quilt, sheet: local origin on the floor. throw: over the near seat. cushion: floral scatter pillow.
import {writeFile} from 'node:fs/promises';
import {pathToFileURL} from 'node:url';
import {resolve} from 'node:path';
const pkg=pathToFileURL(resolve(process.argv[2]||'node_modules/three')+'/');
const T=await import(new URL('build/three.module.js',pkg));
const {GLTFExporter}=await import(new URL('examples/jsm/exporters/GLTFExporter.js',pkg));
globalThis.FileReader=class{async readAsArrayBuffer(b){this.result=await b.arrayBuffer();this.onloadend();}};
let seed=11;
const rnd=()=>((seed=(Math.imul(seed,1664525)+1013904223)>>>0)/4294967296);

function cloth({w,h,step,start,handles=[],move=.55,steps=420,thick=.012,bend=.06,floor=true,boxes=[],damp=.985,grav=9.8}){
  const nx=Math.round(w/step)+1,ny=Math.round(h/step)+1,n=nx*ny;
  const p=new Float64Array(n*3),v=new Float64Array(n*3),q=new Float64Array(n*3);
  for(let j=0;j<ny;j++)for(let i=0;i<nx;i++){
    const [x,y,z]=start((i/(nx-1)-.5)*w,(j/(ny-1)-.5)*h),k=3*(i+j*nx);
    p[k]=x+(rnd()-.5)*.004;p[k+1]=y+(rnd()-.5)*.008;p[k+2]=z+(rnd()-.5)*.004;
  }
  const C=[];
  const link=(i,j,a,b,s)=>{const x=i+a,y=j+b;if(x>=0&&x<nx&&y>=0&&y<ny)C.push([3*(i+j*nx),3*(x+y*nx),Math.hypot(a*w/(nx-1),b*h/(ny-1)),s]);};
  for(let j=0;j<ny;j++)for(let i=0;i<nx;i++){link(i,j,1,0,1);link(i,j,0,1,1);link(i,j,1,1,.35);link(i,j,-1,1,.35);
    link(i,j,3,0,bend);link(i,j,0,3,bend);link(i,j,2,2,bend*.6);link(i,j,-2,2,bend*.6);}
  const H=handles.map(o=>{let best=0,d=1e9;for(let k=0;k<n;k++){const e=Math.hypot(p[3*k]-o.at[0],p[3*k+2]-o.at[1]);if(e<d){d=e;best=k;}}
    const i=best%nx,j=(best-i)/nx,set=[];for(let a=-2;a<=2;a++)for(let b=-2;b<=2;b++)if(i+a>=0&&i+a<nx&&j+b>=0&&j+b<ny)set.push(3*(i+a+(j+b)*nx));
    return {set,o,from:set.map(k=>[p[k],p[k+1],p[k+2]])};});
  const dt=1/110,cell=thick*1.6,grid=new Map();
  for(let s=0;s<steps;s++){
    const t=s/steps;
    for(let k=0;k<n*3;k+=3){v[k]*=damp;v[k+1]=(v[k+1]-grav*dt)*damp;v[k+2]*=damp;
      for(let c=0;c<3;c++)q[k+c]=p[k+c]+Math.max(-2.2,Math.min(2.2,v[k+c]))*dt;}
    if(s%2===0){
      grid.clear();
      for(let k=0;k<n;k++){const a=3*k,key=Math.floor(q[a]/cell)*73856093^Math.floor(q[a+1]/cell)*19349663^Math.floor(q[a+2]/cell)*83492791;
        const e=grid.get(key);if(e)e.push(k);else grid.set(key,[k]);}
    }
    for(let it=0;it<14;it++){
      const back=it&1;
      for(let c=0;c<C.length;c++){
        const [a,b,L,st]=C[back?C.length-1-c:c];
        const dx=q[b]-q[a],dy=q[b+1]-q[a+1],dz=q[b+2]-q[a+2],l=Math.sqrt(dx*dx+dy*dy+dz*dz)||1e-9;
        const f=.5*st*(l-L)/l;q[a]+=dx*f;q[a+1]+=dy*f;q[a+2]+=dz*f;q[b]-=dx*f;q[b+1]-=dy*f;q[b+2]-=dz*f;
      }
      if(it%5===4){
        for(let k=0;k<n;k++){const a=3*k,X=Math.floor(q[a]/cell),Y=Math.floor(q[a+1]/cell),Z=Math.floor(q[a+2]/cell),i=k%nx,j=(k-i)/nx;
          for(let x=X-1;x<=X+1;x++)for(let y=Y-1;y<=Y+1;y++)for(let z=Z-1;z<=Z+1;z++){
            const e=grid.get(x*73856093^y*19349663^z*83492791);if(!e)continue;
            for(const m of e){if(m<=k)continue;const mi=m%nx,mj=(m-mi)/nx;if(Math.abs(mi-i)<2&&Math.abs(mj-j)<2)continue;
              const b=3*m,dx=q[b]-q[a],dy=q[b+1]-q[a+1],dz=q[b+2]-q[a+2],l=Math.sqrt(dx*dx+dy*dy+dz*dz);
              if(l<thick&&l>1e-7){const f=.5*(thick-l)/l;q[a]-=dx*f;q[a+1]-=dy*f;q[a+2]-=dz*f;q[b]+=dx*f;q[b+1]+=dy*f;q[b+2]+=dz*f;}
            }}
        }
      }
      for(let k=0;k<n*3;k+=3){
        for(const o of boxes){ // rounded box colliders: centre, half, radius
          const dx=q[k]-o.c[0],dy=q[k+1]-o.c[1],dz=q[k+2]-o.c[2],r=o.r;
          const ax=Math.max(-o.h[0]+r,Math.min(o.h[0]-r,dx)),ay=Math.max(-o.h[1]+r,Math.min(o.h[1]-r,dy)),az=Math.max(-o.h[2]+r,Math.min(o.h[2]-r,dz));
          let ex=dx-ax,ey=dy-ay,ez=dz-az,l=Math.sqrt(ex*ex+ey*ey+ez*ez);const R=r+thick*.55;
          if(l<R){if(l<1e-6){ey=1;l=1;q[k+1]=o.c[1]+o.h[1]+thick*.55;}else{const f=(R-l)/l;q[k]+=ex*f;q[k+1]+=ey*f;q[k+2]+=ez*f;}
            const g=.55;q[k]+=(p[k]-q[k])*g;q[k+2]+=(p[k+2]-q[k+2])*g;}
        }
        if(floor&&q[k+1]<thick*.5){q[k+1]=thick*.5;q[k]+=(p[k]-q[k])*.35;q[k+2]+=(p[k+2]-q[k+2])*.35;}
      }
      for(const g of H){if(t>(g.o.until??move))continue;const u=Math.min(1,t/((g.o.until??move)*.9)),e=u*u*(3-2*u);
        g.set.forEach((k,i)=>{const [x,y,z]=g.from[i];q[k]=x+g.o.by[0]*e;q[k+1]=y+(g.o.by[1])*e;q[k+2]=z+g.o.by[2]*e;});}
    }
    for(let k=0;k<n*3;k++){v[k]=(q[k]-p[k])/dt;p[k]=q[k];}
  }
  // One smoothing pass removes solver chatter, never the folds.
  for(let pass=0;pass<2;pass++){q.set(p);
    for(let j=1;j<ny-1;j++)for(let i=1;i<nx-1;i++){const k=3*(i+j*nx);for(let c=0;c<3;c++)
      p[k+c]=q[k+c]*.5+.125*(q[k+c-3]+q[k+c+3]+q[k+c-3*nx]+q[k+c+3*nx]);}}
  return {p,nx,ny,w,h};
}

// Split thick cloth into both faces with a rolled hem, metres in UV and distance to the edge in UV2.
function mesh(name,{p,nx,ny,w,h},thickness){
  const g=new T.BufferGeometry(),pos=[],uv=[],uv2=[],idx=[],nor=[];
  const N=[];
  for(let j=0;j<ny;j++)for(let i=0;i<nx;i++){
    const at=(a,b)=>{const k=3*(Math.max(0,Math.min(nx-1,a))+nx*Math.max(0,Math.min(ny-1,b)));return new T.Vector3(p[k],p[k+1],p[k+2]);};
    N.push(at(i,j+1).sub(at(i,j-1)).cross(at(i+1,j).sub(at(i-1,j))).normalize());
  }
  for(const s of [1,-1])for(let j=0;j<ny;j++)for(let i=0;i<nx;i++){
    const k=i+j*nx,m=N[k],e=Math.min(i*w/(nx-1),(nx-1-i)*w/(nx-1),j*h/(ny-1),(ny-1-j)*h/(ny-1));
    const t=thickness*.5*(e<1e-6?.35:e<.012?1.5:1);
    pos.push(p[3*k]+m.x*t*s,p[3*k+1]+m.y*t*s,p[3*k+2]+m.z*t*s);nor.push(m.x*s,m.y*s,m.z*s);
    uv.push(i*w/(nx-1),j*h/(ny-1));uv2.push(s>0?0:1,e);
  }
  const n=nx*ny,quad=(a,b,c,d)=>idx.push(a,b,c,a,c,d);
  for(let j=0;j<ny-1;j++)for(let i=0;i<nx-1;i++){const k=i+j*nx;quad(k,k+nx,k+nx+1,k+1);quad(n+k,n+k+1,n+k+nx+1,n+k+nx);}
  const rim=[];for(let i=0;i<nx;i++)rim.push(i);for(let j=1;j<ny;j++)rim.push(j*nx+nx-1);for(let i=nx-2;i>=0;i--)rim.push(i+(ny-1)*nx);for(let j=ny-2;j>0;j--)rim.push(j*nx);
  rim.forEach((a,i)=>{const b=rim[(i+1)%rim.length];quad(a,b,b+n,a+n);});
  g.setAttribute('position',new T.Float32BufferAttribute(pos,3));g.setAttribute('normal',new T.Float32BufferAttribute(nor,3));
  g.setAttribute('uv',new T.Float32BufferAttribute(uv,2));g.setAttribute('uv1',new T.Float32BufferAttribute(uv2,2));g.setIndex(idx);
  const o=new T.Mesh(g,new T.MeshStandardMaterial({name}));o.name=name;
  g.computeBoundingBox();console.log(name,idx.length/3,'triangles',g.boundingBox.min.toArray().map(x=>x.toFixed(3)).join(' '),'|',g.boundingBox.max.toArray().map(x=>x.toFixed(3)).join(' '));
  return o;
}

function pillow(name,w,h,res){ // two sheets sewn at the edge, inflated and dented
  const nx=res+1,ny=res+1,n=nx*ny,P=[],id=(s,i,j)=>s*n+i+j*nx;
  for(let s=0;s<2;s++)for(let j=0;j<ny;j++)for(let i=0;i<nx;i++)P.push([(i/res-.5)*w,(s?-1:1)*(.004+.012*rnd()),(j/res-.5)*h]);
  const same=new Map();for(let j=0;j<ny;j++)for(let i=0;i<nx;i++)if(!i||!j||i===res||j===res)same.set(id(1,i,j),id(0,i,j));
  const m=k=>same.get(k)??k,C=[];
  for(let s=0;s<2;s++)for(let j=0;j<ny;j++)for(let i=0;i<nx;i++)for(const [a,b,st] of [[1,0,1],[0,1,1],[1,1,.4],[-1,1,.4],[2,0,.05],[0,2,.05]]){
    const x=i+a,y=j+b;if(x<0||x>res||y>res)continue;C.push([m(id(s,i,j)),m(id(s,x,y)),Math.hypot(a*w/res,b*h/res),st]);}
  const V=P.map(()=>[0,0,0]);
  for(let it=0;it<420;it++){
    const push=.00042*Math.min(1,it/90);
    for(let s=0;s<2;s++)for(let j=1;j<res;j++)for(let i=1;i<res;i++){const k=id(s,i,j),a=P[m(id(s,i+1,j))],b=P[m(id(s,i-1,j))],c=P[m(id(s,i,j+1))],d=P[m(id(s,i,j-1))];
      const u=[a[0]-b[0],a[1]-b[1],a[2]-b[2]],v=[c[0]-d[0],c[1]-d[1],c[2]-d[2]];let N=[v[1]*u[2]-v[2]*u[1],v[2]*u[0]-v[0]*u[2],v[0]*u[1]-v[1]*u[0]];const l=Math.hypot(...N)||1,f=(s?-1:1)*push/l;
      for(let q=0;q<3;q++){V[k][q]=V[k][q]*.9+N[q]*f;P[k][q]+=V[k][q];}}
    for(let r=0;r<8;r++)for(const [a,b,L,st] of C){const A=P[a],B=P[b],dx=B[0]-A[0],dy=B[1]-A[1],dz=B[2]-A[2],l=Math.hypot(dx,dy,dz)||1e-9,f=.5*st*(l-L)/l;
      A[0]+=dx*f;A[1]+=dy*f;A[2]+=dz*f;B[0]-=dx*f;B[1]-=dy*f;B[2]-=dz*f;}
  }
  const g=new T.BufferGeometry(),pos=[],uv=[],uv2=[],idx=[];
  for(let s=0;s<2;s++)for(let j=0;j<ny;j++)for(let i=0;i<nx;i++){const q=P[m(id(s,i,j))];pos.push(...q);uv.push(i*w/res,j*h/res);uv2.push(s,Math.min(i,res-i,j,res-j)*w/res);}
  for(let s=0;s<2;s++)for(let j=0;j<res;j++)for(let i=0;i<res;i++){const a=id(s,i,j),b=id(s,i,j+1),c=id(s,i+1,j+1),d=id(s,i+1,j);s?idx.push(a,c,b,a,d,c):idx.push(a,b,c,a,c,d);}
  g.setAttribute('position',new T.Float32BufferAttribute(pos,3));g.setAttribute('uv',new T.Float32BufferAttribute(uv,2));g.setAttribute('uv1',new T.Float32BufferAttribute(uv2,2));g.setIndex(idx);g.computeVertexNormals();
  g.computeBoundingBox();console.log(name,idx.length/3,g.boundingBox.min.y.toFixed(3),g.boundingBox.max.y.toFixed(3));
  const o=new T.Mesh(g,new T.MeshStandardMaterial({name}));o.name=name;return o;
}

const wave=(a,b,c)=>(x,z)=>[x,a+.05*Math.sin(b*x+c)*Math.cos(b*.8*z),z];
const scene=new T.Group();
seed=11;
scene.add(mesh('quilt',cloth({w:1.32,h:1.72,step:.0185,start:wave(.20,7,.4),steps:380,thick:.017,bend:.10,handles:[
  {at:[-.62,-.82],by:[.42,.03,.52]},{at:[.60,-.74],by:[-.46,.18,.34]},{at:[.10,.05],by:[-.16,.26,-.20],until:.45},
  {at:[-.58,.30],by:[.34,.10,-.10],until:.6},{at:[-.50,.80],by:[.36,.02,-.46]},{at:[.56,.10],by:[-.30,.14,.12],until:.6},{at:[.48,.80],by:[-.22,.04,-.40]}]}),.010));
seed=29;
scene.add(mesh('sheet',cloth({w:1.18,h:1.05,step:.0175,start:wave(.16,8,1.9),steps:340,thick:.012,bend:.05,handles:[
  {at:[-.52,-.44],by:[.26,.02,.26]},{at:[.50,-.40],by:[-.22,.10,.26]},{at:[0,.1],by:[.12,.17,-.10],until:.45},{at:[.36,.44],by:[-.22,.0,-.16]}]}),.004));
seed=5; // seat crown, two arms and the rolled front edge of the near recliner, in seat coordinates
scene.add(mesh('throw',cloth({w:.62,h:1.02,step:.0165,start:(x,z)=>[x*.93+.05,.60+.02*Math.sin(9*x+3*z),z*.86+.24],steps:300,thick:.011,bend:.05,
  boxes:[{c:[0,.26,.13],h:[.41,.258,.43],r:.09},{c:[-.47,.34,.03],h:[.125,.325,.5],r:.09},{c:[.44,.34,.03],h:[.125,.325,.5],r:.09},{c:[0,.62,-.30],h:[.45,.30,.17],r:.09}],
  handles:[{at:[.18,.62],by:[-.10,.03,-.14],until:.35},{at:[-.12,.30],by:[.07,.05,.04],until:.3}]}),.005));
seed=3;
scene.add(pillow('cushion',.44,.44,46));
const out=await new GLTFExporter().parseAsync(scene,{binary:true});
await writeFile(new URL('../assets/lounge/den_cloth.glb',import.meta.url),Buffer.from(out));
console.log(out.byteLength,'bytes');

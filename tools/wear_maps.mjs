// Seamless wear maps, authored for this project. node tools/wear_maps.mjs
// weather.png  R broad staining, G scratches, hairline cracks and pores, B runs of dirty water.
// smudge.png   near-white tint for painted and moulded parts, with specks and handling marks.
// smudge_r.png roughness factor for the same marks. smudge_n.png fine orange-peel relief.
import {crc32, deflateSync} from 'node:zlib';
import {writeFile} from 'node:fs/promises';
const sat=x=>Math.max(0,Math.min(1,x)), sm=x=>x*x*(3-2*x);
let state=238;
const rand=()=>((state=Math.imul(1664525,state)+1013904223>>>0)/4294967296);
function fbm(N,first,gain0,fall){
  const out=new Float32Array(N*N);
  for(let k=first;k<=N;k*=2){
    const oct=Float32Array.from({length:k*k},()=>rand()-.5), f=k/N, g=gain0*Math.pow(k/first,-fall);
    for(let y=0;y<N;y++){
      const v=y*f,y0=k*Math.floor(v),y1=(y0+k)%(k*k),b=sm(v%1);
      for(let x=0;x<N;x++){
        const u=x*f,x0=Math.floor(u),x1=(x0+1)%k,a=sm(u%1);
        out[x+y*N]+=g*((oct[y0+x0]*(1-a)+oct[y0+x1]*a)*(1-b)+(oct[y1+x0]*(1-a)+oct[y1+x1]*a)*b);
      }
    }
  }
  return out;
}
function plot(N,data,x,y,r,w){
  const m=N-1;
  for(let j=Math.floor(y-r);j<=y+r+1;j++)for(let i=Math.floor(x-r);i<=x+r+1;i++){
    const f=sat((r-Math.hypot(x-i,y-j))*1.2+.5), q=(i&m)+N*(j&m);
    if(f>0)data[q]=Math.max(data[q],w*f);
  }
}
async function png(name,N,channels,at){
  const line=N*channels+1, px=Buffer.alloc(line*N);
  for(let i=0;i<N*N;i++){
    const v=at(i),k=1+channels*i+Math.floor(i/N);
    for(let c=0;c<channels;c++)px[k+c]=Math.round(255*sat(v[c]));
  }
  const chunk=(id,d)=>{const b=Buffer.alloc(d.length+12);b.writeUInt32BE(d.length);b.write(id,4);d.copy(b,8);b.writeUInt32BE(crc32(b.subarray(4,-4)),b.length-4);return b;};
  const h=Buffer.alloc(13);h.writeUInt32BE(N);h.writeUInt32BE(N,4);h[8]=8;h[9]=channels===3?2:0;
  const file=Buffer.concat([Buffer.from([137,80,78,71,13,10,26,10]),chunk('IHDR',h),chunk('IDAT',deflateSync(px,{level:9})),chunk('IEND',Buffer.alloc(0))]);
  await writeFile(new URL('../assets/wear/'+name,import.meta.url),file);
  console.log(name,file.length);
}

{ // ---- weather
  const N=2048, stain=fbm(N,4,.46,.30), mark=new Float32Array(N*N), run=new Float32Array(N*N), m=N-1;
  const crack=(x,y,dir,len,w)=>{
    let a=dir;
    for(let i=0;i<len;i++){
      if(i%15===0)a+=(dir-a)*.5+(rand()-.5)*1.1;
      if(len>150&&rand()<.003)crack(x,y,a+(rand()>.5?1:-1),len*(.12+.2*rand()),w*.6);
      const h=a+(rand()-.5)*1.05; x+=Math.cos(h)*.85; y+=Math.sin(h)*.85;
      plot(N,mark,x,y,w*(.4+.6*rand()),.86);
    }
  };
  for(let j=0;j<4;j++)crack(rand()*N,rand()*N,rand()*6.28,420+rand()*760,.85+rand()*.5);
  // Fine drag marks. Mostly short, a few long ones across neighbouring boards.
  for(let j=0;j<1500;j++){
    let x=rand()*N,y=rand()*N; const a=rand()*6.28,len=9+rand()**3*230,bend=(rand()-.5)*.006,w=.16+rand()*.3,op=.13+rand()**2*.55;
    for(let i=0;i<len;i++){const h=a+bend*i;x+=Math.cos(h)*.8;y+=Math.sin(h)*.8;plot(N,mark,x,y,w,op*Math.sin(Math.PI*(i+.5)/len)**.4);}
  }
  for(let j=0;j<26000;j++)plot(N,mark,rand()*N,rand()*N,.35+rand()**9*3.1,.16+rand()*.5);
  for(let j=0;j<26;j++){
    const u=rand()*N,v=rand()*N;
    for(let i=0;i<14;i++){
      const len=40+rand()**2*860,x0=u+(rand()-.5)*260,top=v+rand()*40,t=rand()**2*8+1,op=.26+rand()*.6;let x=x0;
      for(let n=0;n<len;n++){
        x+=(rand()-.5)*.7+(x0-x)*.02; const fade=sat(n*.035)*(1-n/len)**.62;
        for(let w=-26;w<=26;w++){const q=((Math.floor(x)+w)&m)+N*((Math.floor(top)+n)&m);
          run[q]=Math.max(run[q],fade*op/(1+(w/t)**2)*(1+.6*stain[q]));}
      }
    }
  }
  await png('weather.png',N,3,i=>[.5+stain[i],mark[i],run[i]]);
}
{ // ---- smudge
  const N=1024, broad=fbm(N,3*0+4,.42,.42), fine=fbm(N,64,.36,.16), speck=new Float32Array(N*N), wipe=new Float32Array(N*N);
  for(let j=0;j<7000;j++)plot(N,speck,rand()*N,rand()*N,.3+rand()**7*2.3,.2+rand()*.8);
  for(let j=0;j<170;j++){ // curved cloth and hand strokes
    let x=rand()*N,y=rand()*N; const a=rand()*6.28,b=(rand()-.5)*.02,len=60+rand()*230,w=2.5+rand()*11,op=.18+rand()*.55;
    for(let i=0;i<len;i+=2){const h=a+b*i;x+=Math.cos(h)*2;y+=Math.sin(h)*2;
      for(let k=0;k<4;k++)plot(N,wipe,x+(rand()-.5)*w*2,y+(rand()-.5)*w*2,.5+rand()*1.7,op*Math.sin(Math.PI*(i+1)/len));}
  }
  await png('smudge.png',N,3,i=>{const v=.94+.075*broad[i]+.085*fine[i]-.12*speck[i]-.035*wipe[i];return [v,v-.004-.012*speck[i],v-.013-.022*speck[i]];});
  await png('smudge_r.png',N,1,i=>[.80+.33*broad[i]+.21*fine[i]+.13*wipe[i]+.2*speck[i]]);
  const hgt=i=>fine[i]*.75-.42*speck[i];
  await png('smudge_n.png',N,3,i=>{const x=i%N,y=Math.floor(i/N),q=(a,b)=>((a+N)%N)+N*((b+N)%N);
    const dx=hgt(q(x-1,y))-hgt(q(x+1,y)),dy=hgt(q(x,y+1))-hgt(q(x,y-1)),l=Math.hypot(dx*1.25,dy*1.25,1);
    return [.5+.5*dx*1.25/l,.5+.5*dy*1.25/l,.5+.5/l];});
}

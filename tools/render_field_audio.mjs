// Regenerate the five original PCM tracks with node tools/render_field_audio.mjs.
// The source is band-limited noise, oscillators and decaying resonances only.
import {mkdirSync, writeFileSync} from 'node:fs';
const output = new URL('../assets/field_audio/', import.meta.url);
mkdirSync(output, {recursive:true});
const hz = 24000, pi = Math.PI, tau = 2*pi;
let seed = 0x0172026;
function random() {
  seed = (Math.imul(seed,1664525) + 1013904223) >>> 0;
  return seed/2147483648 - 1;
}

// Band-pass gain normalised by the square root of the bandwidth.
function wind(f, Q=.58) {
  const w=tau*f/hz, r=Math.sin(w)/(2*Q);
  const b=r/(1+r), a=2*Math.cos(w)/(1+r), c=(r-1)/(1+r);
  let x0=0,x1=0,y0=0,y1=0;
  const gain = 1/Math.sqrt(b);
  return () => {
    const xn=random(), y=b*(xn-x1)+a*y0+c*y1;
    x1=x0; x0=xn; y1=y0; y0=y;
    return gain*y;
  };
}
const drift = (t,f,p=0)=>Math.sin(t*tau*f+p);
function track(name, seconds, level, channels, looping, sample) {
  const N = Math.round(hz*seconds), pad = looping ? hz : 0;
  const mix = new Float32Array(N*channels);
  let p=0, energy=0;
  for (let i=0; i<N+pad; i++){
    const frame=sample(i/hz);
    for (let ch=0;ch<channels;ch++) {
      const index=(i%N)*channels+ch;
      if(i<N) mix[index]=frame[ch];
      else {
        // Equal-power overlap keeps the room tone continuous on the loop seam.
        const x=pi*.5*(i-N)/pad;
        mix[index]=mix[index]*Math.sin(x)+frame[ch]*Math.cos(x);
      }
    }
  }
  for(const s of mix){ p=Math.max(p,Math.abs(s)); energy+=s*s }
  const rms=Math.sqrt(energy/mix.length), gain=Math.min(.83/p,10**(level/20)/rms);
  const n=mix.length*2, buf=Buffer.alloc(44+n);
  buf.write('RIFF',0);buf.writeUInt32LE(n+36,4);buf.write('WAVEfmt ',8);
  buf.writeUInt32LE(16,16);buf.writeUInt16LE(1,20);buf.writeUInt16LE(channels,22);
  buf.writeUInt32LE(hz,24);buf.writeUInt32LE(hz*channels*2,28);
  buf.writeUInt16LE(channels*2,32);buf.writeUInt16LE(16,34);
  buf.write('data',36);buf.writeUInt32LE(n,40);
  for(let i=0; i<mix.length;i++) buf.writeInt16LE(Math.round(mix[i]*32767*gain),44+2*i);
  writeFileSync(new URL(name+'.wav',output),buf);
  console.log(name,'peak', (20*Math.log10(gain*p)).toFixed(1), 'RMS',(20*Math.log10(gain*rms)).toFixed(1),'dBFS');
}

{
  const buffeting=wind(74,1), eddies=wind(162,.59);
  const sides=[-1,1].map(s=> {
    const air=wind(460), whistle=wind(1150,2.4), swirl=wind(173,1.9);
    return t=>.48*swirl() + (.56+.21*drift(t,.33,s))*air()+.12*whistle();
  });
  track('descent',13,-20,2,true,t=>{
    const gust=.88+.19*drift(t,.25)+.16*drift(t,.45,.72)+.08*drift(t,1.42);
    const mid=(buffeting()+.8*eddies())*gust;
    return sides.map(side=>mid+side(t)*gust);
  });
}
{
  const trees=wind(221,.8), road=wind(97,1.5), distant=wind(448,1.9);
  const sides=[-1,1].map(s=>{
    const windAbi=wind(365,.75), leaf=wind(1740,.76), branch=wind(690,2.1), dry=wind(3900,1.4);
    return (t,gust)=>{
      const rustle=(.6+.3*drift(t,.54,s)+.17*drift(t,1.15,3*s)+.10*drift(t,5.23))*gust;
      return (.43*windAbi()+.13*branch())*gust + (.21*leaf()+.082*dry())*rustle;
    };
  });
  track('birchwood',29,-21,2,true,t=>{
    const gust=.68+.2*drift(t,.137)+.21*drift(t,.237,1.21)+.114*drift(t,.387,.5);
    const mid=.59*road()+.48*trees()*gust+.12*distant();
    return sides.map(side=>mid+side(t,gust));
  });
}
{
  // A single passing vehicle. The scene moves this emitter along the next street.
  const tires=wind(710,.8), rubber=wind(1580,.75), chassis=wind(195,1.6), engine=wind(78,2.6);
  let phase=0;
  track('vehicle',8,-20,1,false,t=>{
    const x=(t-4)*15.2, d=Math.hypot(x,21), radialVelocity=x/d*15.2;
    const gain=(21/d)*Math.sin(pi*t/8)**1.3;
    phase += tau*(75+.85*drift(t,.5))*343/(343+radialVelocity)/hz;
    const motor=.33*Math.sin(phase)+.14*Math.sin(phase*2)+.045*Math.sin(phase*3);
    const tread=.37*tires()+.18*rubber()*(21/d);
    return [(motor+tread+.29*engine()+.23*chassis())*gain];
  });
}
{
  const duct=wind(83,1.65), walls=wind(137,2.6), muffled=wind(220,1.25);
  const sides=[-1,1].map(s=>{
    const fan=wind(331,.9), noise=wind(792,1.2);
    return t=>.21*fan()+.07*noise()+.045*drift(t,120,s*.45);
  });
  track('room',19,-21,2,true,t=>{
    const motor=(.19*drift(t,60)+.12*drift(t,120,.64)+.033*drift(t,180))*(.78+.2*drift(t,.142));
    const mid=motor+.52*duct()+.28*walls()+(.28+.08*drift(t,.34))*muffled();
    return sides.map(side=>mid+side(t));
  });
}
{
  // Latch, mirror, two curtains, spring return. A short diffuse reflection follows.
  const events = [[0,.31,2300,.004],[.009,.76,405,.012],[.014,.55,875,.009],
    [.026,.22,2040,.004],[.073,.48,1700,.005],[.086,1,305,.016],[.091,.38,740,.012],
    [.116,.18,1540,.006],[.151,.07,2280,.005]];
  const tick=wind(3350,1.24), body=wind(942,1.19), spring=wind(1840,2.5);
  const delay=new Float32Array(700);
  let i=0;
  track('shutter',.38,-24,1,false,t=>{
    let hit=0;
    const noise=.58*tick()+.57*body()+.21*spring();
    for(const [start,amp,f,decay] of events){
      const dt=t-start;
      if(dt<0 || dt>decay*10) continue;
      const env=amp*Math.exp(-dt/decay)*(1-Math.exp(-dt*13000));
      hit += env*(noise+.47*drift(dt,f)+.23*drift(dt,f*2.38)+.15*drift(dt,f*4.67));
    }
    hit += .11*delay[(i+407)%700]-.08*delay[(i+247)%700]+.055*delay[(i+61)%700];
    delay[i]=hit;i=(i+1)%700;
    return [hit];
  });
}

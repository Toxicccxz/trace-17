// Run node tools/ohio.mjs to fetch missing public-domain orthoimages for the
// fictional approach. No GPS address is used after the cloud transition.
// Source and acknowledgment in CREDITS.md. No runtime network dependency.
import {readFile, writeFile} from 'node:fs/promises';
import {execFile} from 'node:child_process';
import {promisify} from 'node:util';
const request=promisify(execFile);
const root='https://basemap.nationalmap.gov/arcgis/rest/services/USGSImageryOnly/MapServer/export';
const lat=40.0417*Math.PI/180, lon=-83.1373*Math.PI/180;
const radius=6378137, x=lon*radius, y=Math.asinh(Math.tan(lat))*radius;
function check(bytes){
  return bytes.length>15000 && bytes[0]===255 && bytes[1]===216 &&
         bytes.at(-2)===255 && bytes.at(-1)===217;
}
async function get(level){
  const width=5000*2**(16-level), h=width/2;
  const box=[x-h,y-h,x+h,y+h].map(v=>v.toFixed(4)).join(',');
  const url=root+'?bbox='+box+'&bboxSR=3857&imageSR=3857&size=2048,2048&format=jpg&f=image';
  const out=new URL('../assets/earth/ohio_'+level+'.jpg',import.meta.url);
  const prior=await readFile(out).catch(e=>{if(e.code!=='ENOENT')throw e});
  if(prior){if(!check(prior))throw Error('Unexpected file, check '+out); return;}
  const {stdout}=await request('curl',['--max-time','90','--retry','2','--fail','-sS',url],{encoding:'buffer',maxBuffer:16*1024*1024});
  if(!check(stdout))throw Error('Bad USGS response '+level+' '+stdout.length+' '+stdout.subarray(0,80).toString());
  await writeFile(out,stdout,{flag:'wx'});
  console.log(level, width+' EPSG:3857 m',stdout.length+' bytes');
}
for(const pair of [[8,10],[12,14],[16]])await Promise.all(pair.map(get));

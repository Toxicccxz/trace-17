// node tools/markham.mjs    (Node 22 and curl)
// Restore missing map sheets only. The playable game never contacts these services.
// Source metadata and required credits are in CREDITS.md.
import {execFile} from 'node:child_process';
import {readFile, writeFile} from 'node:fs/promises';
import {promisify} from 'node:util';

const get = promisify(execFile);
const lat = 43.855372 * Math.PI / 180;
const lon = -79.298963 * Math.PI / 180;
const radius = 6378137;
const east = radius * lon;
const north = radius * Math.asinh(Math.tan(lat));
const eox = 'https://tiles.maps.eox.at/wms';
const orthos = 'https://ws.geoservices.lrc.gov.on.ca/arcgis5/rest/services/AerialImagery/GEO_Imagery_Data_Service_2023to2027/ImageServer/exportImage';
const province = 'https://ws.lioservices.lrc.gov.on.ca/arcgis2/rest/services/LIO_Imagery/Ontario_Imagery_Web_Map_Service/MapServer/export';

function requestURL(level, size) {
  // Half width in Web Mercator metres. Widths match shaders/earth.gdshader.
  const d = 2500 * 2 ** (16 - level);
  const bbox = [east - d, north - d, east + d, north + d].map(x => x.toFixed(4)).join(',');
  if (level <= 12) {
    // s2cloudless_3857 is the original CC BY 4.0 layer (2016).
    return eox + '?service=WMS&version=1.1.1&request=GetMap&layers=s2cloudless_3857' +
      '&styles=&srs=EPSG:3857&bbox=' + bbox + '&width=' + size + '&height=' + size + '&format=image/jpeg';
  }
  const window = '?bbox=' + bbox + '&bboxSR=3857&imageSR=3857&format=jpg&size=' + size + ',' + size;
  if (level === 14) {
    return orthos + window + '&bandIds=0,1,2&interpolation=RSP_BilinearInterpolation&compressionQuality=94&f=image';
  }
  return province + window + '&f=image';
}

function validJpeg(b, size) {
  // Both WMS and ArcGIS may return an error page or a small error tile with HTTP 200.
  // ArcGIS ImageServer may append a validity mask after the JPEG end marker.
  if (b.length < 50000 || b.readUInt16BE() !== 0xffd8 ||
      b.lastIndexOf(Buffer.from([0xff, 0xd9])) < b.length - 4096) return false;
  for (let p = 2; p + 10 < b.length && b[p] === 0xff;) {
    const marker = b[p + 1];
    if (marker === 0xc0 || marker === 0xc2 || marker === 0xc1) {
      return b.readUInt16BE(p + 5) === size && b.readUInt16BE(p + 7) === size;
    }
    if (marker === 0xda) break;
    p += 2 + b.readUInt16BE(p + 2);
  }
  return false;
}

for (const level of [8, 10, 12, 14, 16]) {
  const file = new URL('../assets/earth/markham_' + level + '.jpg', import.meta.url);
  const size = level === 16 ? 4096 : 2048;
  const saved = await readFile(file).catch(e => {
    if (e.code !== 'ENOENT') throw e;
  });
  if (saved && !validJpeg(saved, size)) throw Error('Check existing image: ' + file);
  if (!saved) {
    const {stdout} = await get('curl', [
      '--fail', '--silent', '--show-error', '--location', '--max-time', '150',
      '--retry', '2', requestURL(level, size)
    ], {encoding: 'buffer', maxBuffer: 32 * 1024 * 1024, windowsHide: true});
    if (!validJpeg(stdout, size)) throw Error('Unexpected map response at level ' + level);
    await writeFile(file, stdout, {flag: 'wx'});
  }
  console.log('markham_' + level + '.jpg', size + ' px', saved ? 'verified' : 'restored');
}

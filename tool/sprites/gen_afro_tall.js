// Uso (desde la raíz del repo):
//   node tool/sprites/gen_afro_tall.js assets/avatar/hair/afro assets/avatar/hair/afro_tall
// Vista previa del resultado: tool/sprites/afro_tall_preview.png
// Genera assets/avatar/hair/afro_tall/*.png: afro rectangular y alto,
// a partir de la silueta del afro original (misma alineación con la cabeza).
const fs=require('fs'),path=require('path');const {decode,encode}=require('./png.js');
const SRC=process.argv[2], DST=process.argv[3];
fs.mkdirSync(DST,{recursive:true});
const CELL=64, TOP=2;
const hash=(x,y)=>{let h=(x*374761393+y*668265263)>>>0;h=((h^(h>>>13))*1274126177)>>>0;return ((h^(h>>>16))>>>0)/4294967296;};

// Paleta por letra a partir de black.png (frente, fila 2): posiciones de ejemplo.
const ref=decode(path.join(SRC,'black.png'));
const px=(im,x,y)=>{const j=(y*im.w+x)*4;return [im.rgba[j],im.rgba[j+1],im.rgba[j+2],im.rgba[j+3]];};
// Clasifico los 6 colores de black por luminancia: A(más oscuro, contorno)... E(más claro)
const lum=c=>c[0]*0.3+c[1]*0.59+c[2]*0.11;
const refColors=new Map();
for(let y=0;y<ref.h;y++)for(let x=0;x<ref.w;x++){const c=px(ref,x,y);if(c[3])refColors.set(c.join(','),[x,y,c]);}
const ordered=[...refColors.values()].sort((a,b)=>lum(a[2])-lum(b[2])); // 0 = más oscuro
if(ordered.length!==6) throw new Error('esperaba 6 colores, hay '+ordered.length);
// niveles: 0 contorno, 1 muy oscuro, 2 oscuro, 3 medio, 4 claro, 5 brillo
const samplePos=ordered.map(o=>[o[0],o[1]]);

function buildCell(src,cx,cy){
  const ox=cx*CELL, oy=cy*CELL;
  const a=(x,y)=>x>=0&&y>=0&&x<CELL&&y<CELL&&src.rgba[((oy+y)*src.w+ox+x)*4+3]>0;
  // silueta original por columna
  const first={},last={};let xL=99,xR=-1;
  for(let x=0;x<CELL;x++)for(let y=0;y<CELL;y++)if(a(x,y)){if(first[x]===undefined)first[x]=y;last[x]=y;xL=Math.min(xL,x);xR=Math.max(xR,x);}
  if(xR<0) return null;
  // tope plano y alto, con esquinas apenas redondeadas y algún bulto de pelo
  const top=x=>{
    if(x===xL||x===xR) return TOP+3;
    if(x===xL+1||x===xR-1) return TOP+1;
    const k=Math.floor((x-xL)/4); return TOP+((k%3===1&&hash(k,7)<0.6)?1:0);
  };
  const m=(x,y)=>{
    if(x<0||y<0||x>=CELL||y>=CELL) return false;
    if(a(x,y)) return true;
    if(first[x]===undefined) return false;
    return y>=top(x)&&y<first[x];
  };
  // también relleno los costados para que sean verticales: si la columna vecina
  // interior está ocupada a esa altura y estamos por encima del borde original
  const mask=[];for(let y=0;y<CELL;y++){mask.push([]);for(let x=0;x<CELL;x++)mask[y].push(m(x,y));}
  const isOn=(x,y)=>x>=0&&y>=0&&x<CELL&&y<CELL&&mask[y][x];
  // distancia al borde (4-vecinos), con BFS
  const dist=[];for(let y=0;y<CELL;y++)dist.push(new Array(CELL).fill(0));
  const q=[];
  for(let y=0;y<CELL;y++)for(let x=0;x<CELL;x++)if(isOn(x,y)){
    if(!isOn(x-1,y)||!isOn(x+1,y)||!isOn(x,y-1)||!isOn(x,y+1)){dist[y][x]=1;q.push([x,y]);}
  }
  for(let i=0;i<q.length;i++){const [x,y]=q[i];for(const [dx,dy] of [[1,0],[-1,0],[0,1],[0,-1]]){const nx=x+dx,ny=y+dy;if(isOn(nx,ny)&&!dist[ny][nx]){dist[ny][nx]=dist[y][x]+1;q.push([nx,ny]);}}}
  let yMax=0;for(let y=0;y<CELL;y++)for(let x=0;x<CELL;x++)if(mask[y][x])yMax=Math.max(yMax,y);
  const out=[];
  for(let y=0;y<CELL;y++){out.push(new Array(CELL).fill(-1));for(let x=0;x<CELL;x++){if(!mask[y][x])continue;
    const d=dist[y][x];const u=(x-xL)/Math.max(1,xR-xL), v=(y-TOP)/Math.max(1,yMax-TOP);const h=hash(x,y);
    let lvl;
    if(d===1) lvl=0;
    else if(d===2) lvl=(u>0.65||v>0.8)?1:2;
    else {
      lvl = v<0.72?4:(v<0.9?3:2);
      if(u>0.78) lvl=Math.max(2,lvl-1);
      if(u<0.2&&v<0.72) lvl=4;
      // textura de rulos
      if(lvl===4){ if(h<0.1) lvl=5; else if(h>0.9) lvl=3; }
      else if(lvl===3){ if(h<0.1) lvl=4; else if(h>0.9) lvl=2; }
      else if(lvl===2){ if(h<0.12) lvl=3; }
    }
    out[y][x]=lvl;}}
  return out;
}

const cache={};
function cellsFor(src){const key='k';if(cache[key])return cache[key];const res={};
  for(let cy=0;cy<src.h/CELL;cy++)for(let cx=0;cx<src.w/CELL;cx++)res[cx+','+cy]=buildCell(src,cx,cy);
  return cache[key]=res;}

const files=fs.readdirSync(SRC).filter(f=>f.endsWith('.png'));
const cells=cellsFor(ref); // misma silueta en todos los colores
for(const f of files){
  const src=decode(path.join(SRC,f));
  const pal=samplePos.map(([x,y])=>px(src,x,y));
  const rgba=Buffer.alloc(src.w*src.h*4);
  for(const k in cells){const c=cells[k];if(!c)continue;const [cx,cy]=k.split(',').map(Number);
    for(let y=0;y<CELL;y++)for(let x=0;x<CELL;x++){const l=c[y][x];if(l<0)continue;const col=pal[l];
      const j=((cy*CELL+y)*src.w+cx*CELL+x)*4;rgba[j]=col[0];rgba[j+1]=col[1];rgba[j+2]=col[2];rgba[j+3]=255;}}
  fs.writeFileSync(path.join(DST,f),encode(src.w,src.h,rgba));
}
console.log('ok',files.length,'files');

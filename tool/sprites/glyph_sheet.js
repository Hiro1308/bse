// Hoja de muestra de todos los PixelGlyphs.
// Uso: node tool/sprites/glyph_sheet.js lib/shared/widgets/pixel/pixel_glyph.dart tool/sprites/glyphs_preview.png
const fs=require('fs');const {encode}=require('./png.js');
const src=fs.readFileSync(process.argv[2],'utf8');
const re=/static const (\w+) = \[([\s\S]*?)\];/g;let m;const glyphs=[];
while((m=re.exec(src))){const rows=[...m[2].matchAll(/'([.#]*)'/g)].map(x=>x[1]);glyphs.push([m[1],rows]);}
const S=6,cell=16*S,pad=12,cols=6,rowsN=Math.ceil(glyphs.length/cols);
const W=cols*(cell+pad)+pad,H=rowsN*(cell+pad)+pad;const out=Buffer.alloc(W*H*4);
const bg=[59,35,20],box=[241,223,180],ink=[42,26,14];
for(let i=0;i<W*H;i++){out[i*4]=bg[0];out[i*4+1]=bg[1];out[i*4+2]=bg[2];out[i*4+3]=255;}
const rect=(x,y,w,h,c)=>{for(let yy=y;yy<y+h;yy++)for(let xx=x;xx<x+w;xx++){const o=(yy*W+xx)*4;out[o]=c[0];out[o+1]=c[1];out[o+2]=c[2];}};
glyphs.forEach(([name,rows],k)=>{const gx=pad+(k%cols)*(cell+pad),gy=pad+Math.floor(k/cols)*(cell+pad);rect(gx,gy,cell,cell,box);
 const w=Math.max(...rows.map(r=>r.length)),h=rows.length,n=Math.max(w,h),u=Math.floor((cell-2*S)/n);
 const ox=gx+Math.floor((cell-w*u)/2),oy=gy+Math.floor((cell-h*u)/2);
 rows.forEach((r,y)=>[...r].forEach((ch,x)=>{if(ch==='#')rect(ox+x*u,oy+y*u,u,u,name==='crown'?[232,184,74]:ink);}));});
fs.writeFileSync(process.argv[3],encode(W,H,out));console.log(glyphs.map(g=>g[0]).join(' '));

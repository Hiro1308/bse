const fs=require('fs'),zlib=require('zlib');
function decode(p){const b=fs.readFileSync(p);let o=8,w,h,bd,ct,idat=[],plte,trns;
while(o<b.length){const len=b.readUInt32BE(o),t=b.toString('ascii',o+4,o+8),d=b.slice(o+8,o+8+len);
if(t==='IHDR'){w=d.readUInt32BE(0);h=d.readUInt32BE(4);bd=d[8];ct=d[9];}
else if(t==='IDAT')idat.push(d);else if(t==='PLTE')plte=d;else if(t==='tRNS')trns=d;o+=12+len;}
const ch={6:4,2:3,3:1,4:2,0:1}[ct];const bpp=Math.max(1,(ch*bd)>>3);const raw=zlib.inflateSync(Buffer.concat(idat));
const stride=Math.ceil(w*ch*bd/8),out=Buffer.alloc(h*stride);let prev=Buffer.alloc(stride);
for(let y=0;y<h;y++){const f=raw[y*(stride+1)],line=raw.slice(y*(stride+1)+1,(y+1)*(stride+1)),cur=Buffer.alloc(stride);
for(let i=0;i<stride;i++){const a=i>=bpp?cur[i-bpp]:0,up=prev[i],c=i>=bpp?prev[i-bpp]:0;let v=line[i];
if(f===1)v+=a;else if(f===2)v+=up;else if(f===3)v+=(a+up)>>1;else if(f===4){const pp=a+up-c,pa=Math.abs(pp-a),pb=Math.abs(pp-up),pc=Math.abs(pp-c);v+=(pa<=pb&&pa<=pc)?a:(pb<=pc?up:c);}cur[i]=v&255;}
cur.copy(out,y*stride);prev=cur;}
// to RGBA
const rgba=Buffer.alloc(w*h*4);
for(let y=0;y<h;y++)for(let x=0;x<w;x++){let r,g,bb,a=255;
 if(ct===3){const bitpos=x*bd,byte=out[y*stride+(bitpos>>3)],sh=8-bd-(bitpos&7),idx=(byte>>sh)&((1<<bd)-1);r=plte[idx*3];g=plte[idx*3+1];bb=plte[idx*3+2];a=trns&&idx<trns.length?trns[idx]:255;}
 else if(ct===6){const i=y*stride+x*4;r=out[i];g=out[i+1];bb=out[i+2];a=out[i+3];}
 else if(ct===2){const i=y*stride+x*3;r=out[i];g=out[i+1];bb=out[i+2];}
 else if(ct===4){const i=y*stride+x*2;r=g=bb=out[i];a=out[i+1];} else {r=g=bb=out[y*stride+x];}
 const j=(y*w+x)*4;rgba[j]=r;rgba[j+1]=g;rgba[j+2]=bb;rgba[j+3]=a;}
return {w,h,rgba};}
function crc32(buf){let c,crc=0xffffffff;for(let n=0;n<buf.length;n++){c=(crc^buf[n])&0xff;for(let k=0;k<8;k++)c=c&1?0xedb88320^(c>>>1):c>>>1;crc=(crc>>>8)^c;}return (crc^0xffffffff)>>>0;}
function encode(w,h,rgba){const raw=Buffer.alloc(h*(w*4+1));for(let y=0;y<h;y++){raw[y*(w*4+1)]=0;rgba.copy(raw,y*(w*4+1)+1,y*w*4,(y+1)*w*4);}
const chunk=(t,d)=>{const l=Buffer.alloc(4);l.writeUInt32BE(d.length);const td=Buffer.concat([Buffer.from(t),d]);const c=Buffer.alloc(4);c.writeUInt32BE(crc32(td));return Buffer.concat([l,td,c]);};
const ih=Buffer.alloc(13);ih.writeUInt32BE(w,0);ih.writeUInt32BE(h,4);ih[8]=8;ih[9]=6;
return Buffer.concat([Buffer.from([137,80,78,71,13,10,26,10]),chunk('IHDR',ih),chunk('IDAT',zlib.deflateSync(raw,{level:9})),chunk('IEND',Buffer.alloc(0))]);}
module.exports={decode,encode};

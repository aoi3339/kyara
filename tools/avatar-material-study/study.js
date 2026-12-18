'use strict';
// Local, deterministic pixel separation of approved design 01. No image generation.
// These are visible-pixel partitions, not production-ready interchangeable parts.
const W=1024,H=1536;
const layerNames=['body','face','hair','eyes','brows','ornament'];
const canvases={}, masks={}, statistics={};
let original, pixels, baseBody, owner, exportsByName={},ready=false;
function canvas(){const c=document.createElement('canvas');c.width=W;c.height=H;return c;}
function ellipse(x,y,cx,cy,rx,ry){return ((x-cx)/rx)**2+((y-cy)/ry)**2<=1;}
function inPolygon(x,y,p){let inside=false;for(let i=0,j=p.length-1;i<p.length;j=i++){if((p[i][1]>y)!==(p[j][1]>y)&&x<(p[j][0]-p[i][0])*(y-p[i][1])/(p[j][1]-p[i][1])+p[i][0])inside=!inside;}return inside;}
const ornamentOutline=[[712,207],[790,218],[807,278],[791,358],[797,411],[787,505],[749,544],[709,539],[710,455],[715,387],[674,346],[658,303],[680,268]];
function classify(x,y,r,g,b){
  if(inPolygon(x,y,ornamentOutline))return 5;
  if(ellipse(x,y,434,416,48,37)||ellipse(x,y,600,414,49,37))return 3;
  if((x>370&&x<482&&y>315&&y<360)||(x>539&&x<650&&y>310&&y<356))return 4;
  // Avoid recoloring blue irises or the blue brooch as hair.
  if((y<548||(y<615&&(x<392||x>648)))&&b-r>9&&b-g>4)return 2;
  if(y<548)return 1;
  return 0;
}
function rgbToHsl(r,g,b){r/=255;g/=255;b/=255;const mx=Math.max(r,g,b),mn=Math.min(r,g,b),d=mx-mn,l=(mx+mn)/2;let h=0,s=0;if(d){s=d/(1-Math.abs(2*l-1));switch(mx){case r:h=((g-b)/d+6)%6;break;case g:h=(b-r)/d+2;break;default:h=(r-g)/d+4;}h/=6;}return[h,s,l];}
function hslToRgb(h,s,l){const a=s*Math.min(l,1-l);return[0,8,4].map(n=>{const k=(n+h*12)%12;return Math.round(255*(l-a*Math.max(-1,Math.min(k-3,9-k,1))));});}
const palette={hair:{original:null,silver:[.72,.13,.78],black:[.62,.13,.20]},iris:{original:null,jade:[.34,.48,.48],amber:[.10,.65,.50]},cloth:{original:null,charcoal:[.67,.06,.27],rose:[.96,.25,.56]}};
function recolor(kind,id){const choice=palette[kind][id],out=new Uint8ClampedArray(pixels);if(!choice)return out;const m=masks[kind].getContext('2d').getImageData(0,0,W,H).data;
  const ref={hair:.74,iris:.64,cloth:.36}[kind];
  for(let i=0;i<out.length;i+=4){if(!m[i+3])continue;const [h,s,l]=rgbToHsl(out[i],out[i+1],out[i+2]);const targetL=Math.max(.025,Math.min(.975,l+(choice[2]-ref)*.8));const rgb=hslToRgb(choice[0],choice[1]*Math.min(1,s*2+.25),targetL);const weight=m[i+3]/255;for(let k=0;k<3;k++)out[i+k]=Math.round(out[i+k]*(1-weight)+rgb[k]*weight);}
  return out;
}
function maskFromPredicate(name,predicate){const c=canvas(),im=c.getContext('2d').createImageData(W,H);let count=0;for(let y=0;y<H;y++)for(let x=0;x<W;x++){const i=(y*W+x)*4;if(pixels[i+3]&&predicate(x,y,pixels[i],pixels[i+1],pixels[i+2],owner[y*W+x])){im.data[i]=im.data[i+1]=im.data[i+2]=255;im.data[i+3]=255;count++;}}c.getContext('2d').putImageData(im,0,0);masks[name]=c;statistics[name+'MaskPixels']=count;exportsByName['mask_'+name]=c.toDataURL('image/png');}
function draw(){if(!ready)return;const c=document.querySelector('#preview'),ctx=c.getContext('2d');ctx.clearRect(0,0,W,H);const h=document.querySelector('#hair').value,i=document.querySelector('#iris').value,g=document.querySelector('#cloth').value;let colors=new Uint8ClampedArray(pixels);
  // Apply independently, preserving original alpha and all pixels outside masks.
  for(const [kind,id] of [['hair',h],['iris',i],['cloth',g]]){if(id==='original')continue;const changed=recolor(kind,id),mask=masks[kind].getContext('2d').getImageData(0,0,W,H).data;for(let p=0;p<colors.length;p+=4)if(mask[p+3])for(let k=0;k<3;k++)colors[p+k]=changed[p+k];}
  const showHair=document.querySelector('#show-hair').checked,showOrnament=document.querySelector('#show-ornament').checked,swapBody=document.querySelector('#body').value==='base';
  for(let p=0;p<owner.length;p++)if((!showHair&&owner[p]===2)||(!showOrnament&&owner[p]===5)||(swapBody&&owner[p]===0))colors[p*4+3]=0;
  if(swapBody)ctx.drawImage(baseBody,0,0);
  const tmp=canvas();tmp.getContext('2d').putImageData(new ImageData(colors,W,H),0,0);ctx.drawImage(tmp,0,0);
  document.querySelector('#stage').dataset.bg=document.querySelector('#background').value;
  document.querySelector('#stage').classList.toggle('face-zoom',document.querySelector('#zoom').checked);
  document.querySelector('#warning').hidden=showHair&&showOrnament&&!swapBody;
}
function load(src){return new Promise((resolve,reject)=>{const im=new Image();im.onload=()=>resolve(im);im.onerror=()=>reject(new Error('Image failed: '+src));im.src=src;});}
window.study={get ready(){return ready;},draw,canvas,statistics,exportsByName};
(async()=>{try{
  original=canvas();const [im,b]=await Promise.all([load('../../assets/avatars/designs/kyara_01_cute_b_iceblue.png'),load('../../assets/avatars/base/cute_b_base.png')]);original.getContext('2d').drawImage(im,0,0);pixels=original.getContext('2d').getImageData(0,0,W,H).data;
  baseBody=canvas();baseBody.getContext('2d').drawImage(b,0,0);baseBody.getContext('2d').clearRect(0,0,W,548);
  owner=new Uint8Array(W*H);const images=layerNames.map(()=>new ImageData(W,H));let visible=0,semi=0;
  for(let y=0;y<H;y++)for(let x=0;x<W;x++){const p=y*W+x,i=p*4;if(!pixels[i+3])continue;visible++;if(pixels[i+3]<250)semi++;const k=classify(x,y,pixels[i],pixels[i+1],pixels[i+2]);owner[p]=k;images[k].data.set(pixels.subarray(i,i+4),i);}
  for(let k=0;k<layerNames.length;k++){const c=canvas();c.getContext('2d').putImageData(images[k],0,0);canvases[layerNames[k]]=c;exportsByName['layer_'+layerNames[k]]=c.toDataURL('image/png');}
  // A brow/ornament extraction rectangle must not leave blue stripes in hair tint.
  // Keep the iris patches and dark-blue tassels protected, including at the neck.
  maskFromPredicate('hair',(x,y,r,g,b,k)=>y<615&&b-r>9&&b-g>4&&k!==3&&(k!==5||r>165)&&(y<548||r>130));
  maskFromPredicate('iris',(x,y,r,g,b,k)=>k===3&&(ellipse(x,y,435,416,30,25)||ellipse(x,y,599,414,30,25))&&b-r>8&&b-g>2);
  maskFromPredicate('cloth',(x,y,r,g,b,k)=>k===0&&y>555&&y<1180&&x>240&&x<790&&r<164&&b-r>4&&b-g>1);
  const reconstructed=canvas();for(const name of layerNames)reconstructed.getContext('2d').drawImage(canvases[name],0,0);const rd=reconstructed.getContext('2d').getImageData(0,0,W,H).data;let max=0,errors=0;
  for(let p=0;p<pixels.length;p+=4){if(!pixels[p+3]&&!rd[p+3])continue;let d=0;for(let k=0;k<4;k++)d=Math.max(d,Math.abs(pixels[p+k]-rd[p+k]));max=Math.max(max,d);if(d>1)errors++;}
  statistics.reconstructionMaxChannelError=max;statistics.reconstructionPixelsOverTolerance=errors;statistics.visiblePixels=visible;statistics.semitransparentPixels=semi;statistics.extractedVisibleLayers=6;statistics.colorMasks=3;statistics.reconstructionPass=errors===0;
  // Mask isolation checks: no eye-color pixels can affect hair/skin/clothing outside selected iris.
  for(const kind of ['hair','iris','cloth']){const id={hair:'silver',iris:'jade',cloth:'rose'}[kind],tinted=recolor(kind,id),md=masks[kind].getContext('2d').getImageData(0,0,W,H).data;let outside=0,alpha=0,changed=0;for(let p=0;p<pixels.length;p+=4){if(tinted[p+3]!==pixels[p+3])alpha++;if(tinted[p]!==pixels[p]||tinted[p+1]!==pixels[p+1]||tinted[p+2]!==pixels[p+2]){changed++;if(!md[p+3])outside++;}}statistics[kind+'OutsideMaskChanges']=outside;statistics[kind+'AlphaChanges']=alpha;statistics[kind+'ChangedPixels']=changed;}
  statistics.interchangeableHairPass=false;statistics.interchangeableOrnamentPass=false;statistics.fullOutfitSwapPass=false;statistics.storeMotionCompatibilityPass=false;
  statistics.interchangeReason='Visible partitions do not contain the hidden scalp/face/hair/shoulder pixels; crop partition is not a clean interchangeable part.';
  const rows=document.querySelector('#layers');for(const name of layerNames){const li=document.createElement('li');li.textContent=name+'：可視画素の分離（隠れた部分は含まない）';rows.append(li);}
  ready=true;draw();document.querySelector('#status').textContent='検証準備完了：追加生成なし／本番アプリへの反映なし';
  document.querySelectorAll('select,input').forEach(el=>el.addEventListener('change',draw));
}catch(error){document.querySelector('#status').textContent=error.message;window.studyError=error.message;}})();

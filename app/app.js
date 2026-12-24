/* KYARA: 外部通信・依存ライブラリのない、ブラウザ内だけのデモ。 */
'use strict';
const STORAGE_KEY = 'kyara-demo-v1';
const choices = {
  ...KyaraMake.options,
  avatarStatus: [['draft','未完成'],['created','完成']],
  avatarType: [['cute_a','CUTE A'],['cute_b','CUTE B']],
  expression: [['base','おだやか'],['mouth_soft_smile','微笑み'],['mouth_smile','笑顔'],['eyes_closed','目を閉じる']],
  pose: [['base','いつもの姿'],['hold_perfume','香水瓶を持つ'],['enjoy_fragrance','香りを楽しむ']],
  hair: [['bob','ボブ'],['long','ロング'],['short','ショート']],
  hairColor: [['brown','ブラウン'],['black','ブラック'],['sand','サンド']],
  skin: [['peach','ピーチ'],['beige','ベージュ'],['umber','アンバー']],
  face: [['calm','おだやか'],['smile','にこやか']],
  outfit: [['sage','セージ'],['rose','ローズ'],['ink','チャコール']],
  accessory: [['none','なし'],['earrings','イヤリング'],['ribbon','リボン']],
  wall: [['linen','リネン'],['sage','セージ'],['rose','ローズ']],
  furniture: [['olive','オリーブ'],['sand','サンド'],['charcoal','チャコール']],
  decor: [['plant','植物'],['bottle','ボトル'],['both','植物とボトル']],
  bottle: [['pearl','パール'],['drop','しずく'],['forest','深緑'],['basic','ベーシック'],['heart','ハート'],['star','星'],['leaf','リーフ']]
};
const labels = {hair:'髪型',hairColor:'髪の色',skin:'肌の色',face:'表情',outfit:'衣装の色',accessory:'アクセサリー',wall:'壁の色',furniture:'家具の色',decor:'小物',bottle:'ボトル'};
Object.assign(labels,{avatarType:'キャラクタータイプ',expression:'表情',pose:'ポーズ'});
const scents=Object.fromEntries(KyaraFragrance.recipes.map(recipe=>[recipe.id,recipe]));
const notes=KyaraFragrance.notes;
const defaults = {...KyaraMake.defaults,avatarStatus:'draft',avatarType:'cute_a',expression:'base',pose:'base',hair:'bob',hairColor:'brown',skin:'peach',face:'calm',outfit:'sage',accessory:'none',wall:'linen',furniture:'olive',decor:'plant',bottle:'pearl',scent:null,notes:[],gift:false};
let state = {...defaults,notes:[]};
let sampleRoom = false;
let previewMode = 'full';
let reviewEditSnapshot = null;
let bookingDraft = null;
let makeDraft;
let makeStep=1;
let makeFurthestStep=1;
let makeBuiltStep=-1;
let makeAdvanceTimer=null;
let hairBrowseLength=null;
let makeDraftsByType={};
const appearanceFields=['avatarType',...KyaraMake.fields];
// 未実装の組み合わせは、対応素材と選択肢が揃うまで判定しない。
const rareDesigns=[
  {id:'01',match:{avatarType:'cute_b',eyeShape:'almond',irisColor:'blue',eyebrow:'arch',hairStyle:'wave',makeHairColor:'iceblue',outfitStyle:'layered',garmentColor:'indigo',ornament:'flower'}},
  ...['02','03','04','09','10','11'].map(id=>({id,match:null}))
];
function findRareDesign(selection){return rareDesigns.find(item=>item.match&&Object.entries(item.match).every(([key,value])=>selection[key]===value))||null;}
let rareIntroTimer=null;
const $ = (selector) => document.querySelector(selector);
const all = (selector) => [...document.querySelectorAll(selector)];
function initCatalog(){
  const list=$('#make-catalog-list');
  const catalog=KyaraCatalog.filter(item=>item.style==='CUTE'&&/^\d{2}$/.test(item.id)&&/^kyara_[a-z0-9_]+\.png$/.test(item.file));
  if(!catalog.length)return;
  let index=0;
  const card=document.createElement('article');card.className='catalog-card';
  const title=document.createElement('h3');
  const image=document.createElement('img');image.width=1024;image.height=1536;
  const description=document.createElement('p');description.className='fine';
  const availability=document.createElement('p');availability.className='catalog-availability';
  card.append(title,image,description,availability);
  const nav=document.createElement('div');nav.className='catalog-navigation';
  const previous=document.createElement('button');previous.type='button';previous.className='choice';previous.textContent='← 前の子';
  const count=document.createElement('span');count.className='catalog-count';count.setAttribute('aria-live','polite');count.setAttribute('aria-atomic','true');
  const next=document.createElement('button');next.type='button';next.className='choice';next.textContent='次の子 →';
  nav.append(previous,count,next);list.append(card,nav);
  function show(){
    const item=catalog[index];
    title.textContent=`${item.type.toUpperCase()} × ${item.hairColor}の髪 × ${item.outfitColor}の衣装`;
    image.src=`../assets/avatars/designs/${item.file}`;image.alt=`${title.textContent}の完成例`;
    description.textContent=`髪：${item.hair}／目：${item.eyes}・${item.iris}／眉：${item.eyebrows}／衣装：${item.outfit}／飾り：${item.accessory}`;
    availability.textContent=item.id==='01'?'作り方：Type B・クール・青・アーチ眉・編み込みミディアムウェーブ・アイスブルー・花刺繍の和洋レイヤード・藍・花飾り':'この完成例を選択画面で再現する機能は準備中です。';
    count.textContent=`${index+1} / ${catalog.length}`;
    previous.disabled=index===0;next.disabled=index===catalog.length-1;
  }
  previous.addEventListener('click',()=>{if(index>0){index--;show();}});
  next.addEventListener('click',()=>{if(index<catalog.length-1){index++;show();}});
  $('.make-catalog').addEventListener('toggle',event=>{if(event.currentTarget.open){index=0;show();}});
  show();
}
initCatalog();
function initHeroShowcase(){
  const images=[...document.querySelectorAll('.hero-showcase-image')];
  const toggle=$('#hero-slideshow-toggle');
  const designs=KyaraCatalog.filter(item=>item.style==='CUTE'&&/^kyara_[a-z0-9_]+\.png$/.test(item.file));
  if(images.length!==2||designs.length<2){toggle.hidden=true;return;}
  const reduced=window.matchMedia('(prefers-reduced-motion: reduce)');
  let paused=false,index=0,visible=0,loading=false;
  function updateToggle(){toggle.hidden=reduced.matches;toggle.textContent=paused?'切り替えを再開する':'切り替えを止める';toggle.setAttribute('aria-pressed',String(paused));}
  toggle.addEventListener('click',()=>{paused=!paused;updateToggle();});
  reduced.addEventListener('change',updateToggle);updateToggle();
  window.setInterval(async()=>{
    if(paused||reduced.matches||document.hidden||location.hash&&location.hash!=='#home'||loading)return;
    loading=true;
    const next=(index+1)%designs.length,back=1-visible,img=images[back];
    img.src=`../assets/avatars/designs/${designs[next].file}`;
    try{await img.decode();}catch{loading=false;return;}
    if(!paused&&!reduced.matches&&!document.hidden&&(!location.hash||location.hash==='#home')){
      img.classList.add('is-visible');images[visible].classList.remove('is-visible');visible=back;index=next;
    }
    loading=false;
  },4500);
}
initHeroShowcase();
function validateState(data) {
  const safe = {...defaults,notes:[]};
  if (!data || typeof data !== 'object' || Array.isArray(data)) return safe;
  Object.keys(choices).forEach(key => {if (choices[key].some(([id]) => id === data[key])) safe[key] = data[key];});
  // Keep the closest type for old ANIME drafts, but require a new completion.
  if(data.avatarType==='anime_a'||data.avatarType==='anime_b'){
    safe.avatarType=data.avatarType==='anime_b'?'cute_b':'cute_a';safe.avatarStatus='draft';
  }
  // Retired colors remain readable in existing saves through the closest new palette entry.
  if(data.makeHairColor==='black')safe.makeHairColor='charcoal';
  if(data.makeHairColor==='silver')safe.makeHairColor='lavender';
  KyaraMake.fields.forEach(key=>{if(!KyaraMake.supported(key,safe[key],safe))safe[key]=KyaraMake.defaults[key];});
  const bound=Array.isArray(data.scentAvatar) && data.scentAvatar.length===appearanceFields.length && appearanceFields.every((key,index)=>safe[key]===data.scentAvatar[index]);
  if(safe.avatarStatus==='created' && data.scentModel===KyaraFragrance.version && bound && Object.hasOwn(scents,data.scent))safe.scent=data.scent;
  if (Array.isArray(data.notes)) safe.notes = [...new Set(data.notes.filter(id => notes.some(note => note[0] === id)))].slice(0,4);
  safe.gift = data.gift === true || data.gift === 'shown';
  return safe;
}
try {
  const stored=JSON.parse(localStorage.getItem(STORAGE_KEY));state=validateState(stored);
  if(stored && state.avatarStatus!=='created')$('#save-status').textContent='以前の外見の選択は保持しています。MAKEの完成確認で保存すると、この子から香りを提案できます。';
}
catch {$('#save-status').textContent = '保存データを読み込めませんでした。この画面では初期状態で体験できます。';}
makeDraft={...state};
function save() {
  const stored={...Object.fromEntries(Object.keys(choices).map(key=>[key,state[key]])),notes:state.notes,gift:state.gift?'shown':'hidden'};
  if(state.scent){stored.scent=state.scent;stored.scentModel=KyaraFragrance.version;stored.scentAvatar=appearanceFields.map(key=>state[key]);}
  try {localStorage.setItem(STORAGE_KEY,JSON.stringify(stored));$('#save-status').textContent='選択をこのブラウザに保存しました。';return true;}
  catch {$('#save-status').textContent='ブラウザへの保存が利用できません。この画面内の体験は続けられます。';return false;}
}
function choiceGroup(key,container) {
  const group=document.createElement('fieldset');
  const legend=document.createElement('legend');legend.textContent=labels[key];group.append(legend);
  const row=document.createElement('div');row.className='choices';
  choices[key].filter(([id])=>key!=='bottle'||['pearl','drop','forest'].includes(id)).forEach(([id,label]) => {
    const button=document.createElement('button');button.type='button';button.className='choice';button.textContent=label;button.dataset.key=key;button.dataset.value=id;
    if(key==='avatarType'){
      row.classList.add('character-choices');
      const image=document.createElement('img');image.src=`../assets/avatars/base/${id}_base.png`;image.alt='';image.width=1024;image.height=1536;image.loading='lazy';button.prepend(image);
    }
    button.addEventListener('click',()=>{state[key]=id;sampleRoom=false;save();render();});row.append(button);
  });group.append(row);container.append(group);
}
function makeOptions(key){
  if(key==='style')return [['cute','CUTE / 3頭身']];
  if(key==='type')return [['a','Type A'],['b','Type B']];
  if(key==='hairStyle'&&makeDraft.avatarType==='cute_a')return KyaraMake.options.hairStyle.filter(([id])=>id!=='long').map(([id,label])=>[id,id==='long_straight'?'基本のロング':label]);
  if(key==='ornament'&&makeDraft.avatarType==='cute_a')return KyaraMake.options.ornament.filter(([id])=>['none','pin','cord','feather'].includes(id));
  if(key==='ornament'&&makeDraft.avatarType==='cute_b')return KyaraMake.options.ornament.filter(([id])=>['none','flower','cord','pearl'].includes(id));
  return KyaraMake.options[key]||[];
}
function makeValue(key){
  if(key==='style')return makeDraft.avatarType.split('_')[0];
  if(key==='type')return makeDraft.avatarType.split('_')[1];
  return makeDraft[key];
}
// Preserve previously saved choices, while preventing new selections with visible color artifacts.
function makeOptionAvailable(key,id,draft){
  if(key==='makeHairColor'&&draft.avatarType==='cute_b'&&draft.hairStyle==='wave')return id==='iceblue'||id===draft.makeHairColor;
  return KyaraMake.supported(key,id,draft);
}
function hairSampleMask(type,hairStyle){
  const paths={
    cute_a:'M550 275 C580 276 610 294 622 318 C635 339 639 365 644 391 L655 421 C665 411 686 414 695 429 C708 450 691 484 673 486 C646 525 594 552 515 558 C436 552 391 525 372 487 C348 489 331 467 331 444 C330 426 343 411 358 417 C366 397 375 382 392 370 C414 358 444 367 465 378 C489 398 514 403 527 385 C542 361 548 320 550 275 Z',
    cute_b:'M575 242 C585 265 615 290 630 320 C646 350 653 382 655 419 C671 406 694 410 707 429 C720 449 706 481 680 489 C649 525 593 547 515 553 C439 547 386 523 371 489 C345 491 325 466 329 445 C330 425 341 409 359 414 C367 397 376 383 389 373 C408 363 435 361 458 367 C485 374 505 365 519 345 C541 315 561 275 575 242 Z',
    anime_a:'M526 138 C547 140 562 156 568 180 L576 207 C584 201 592 208 591 220 C590 232 581 240 573 240 C567 264 548 286 516 294 C483 286 464 266 458 242 C447 244 438 233 439 219 C439 209 446 201 456 204 C459 190 466 181 477 178 C489 175 499 187 505 190 C517 184 523 158 526 138 Z',
    anime_b:'M529 132 C551 135 567 153 573 179 L581 211 C590 207 596 216 594 228 C593 241 584 248 575 248 C566 272 546 294 515 301 C483 293 463 273 455 249 C443 250 435 240 437 226 C438 215 445 209 455 212 C458 197 465 184 477 181 C488 179 500 191 506 194 C518 188 526 157 529 132 Z'
  };
  const longer=(type==='cute_a'&&['medium_straight','long_straight'].includes(hairStyle))||(type==='cute_b'&&['long','long_straight'].includes(hairStyle));
  const facePath=longer&&type==='cute_a'?paths.cute_a.replace('C646 525 594 552 515 558 C436 552 391 525 372 487','C650 510 610 535 555 545 C530 552 500 552 475 545 C430 535 390 510 372 487'):longer&&type==='cute_b'?paths.cute_b.replace('C649 525 593 547 515 553 C439 547 386 523 371 489','C650 511 600 543 515 553 C430 543 382 511 371 489'):paths[type];
  const bottom=longer?(hairStyle==='medium_straight'?650:975):type==='cute_a'?525:type==='cute_b'?570:type==='anime_a'?280:320;
  const clothing=longer?['M466 546 L557 546 L570 579 L614 600 L634 610 L644 630 L644 650 L664 680 L674 700 L684 730 L714 760 L772 818 C788 845 788 865 774 882 L740 904 L700 901 L672 877 L650 847 L650 975 L374 975 L374 847 L350 877 L324 901 L284 904 L250 882 C236 865 236 845 252 818 L310 760 L340 730 L350 700 L360 680 L380 650 L380 630 L390 610 L410 600 L454 579 Z','M165 875 H330 V990 H165 Z','M694 875 H859 V990 H694 Z']:[];
  if(longer)clothing.push('M310 760 L290 780 L270 800 L260 830 L260 880 L280 895 L330 900 L350 880 L370 850 L390 800 L390 760 Z','M714 760 L734 780 L754 800 L764 830 L764 880 L744 895 L694 900 L674 880 L654 850 L634 800 L634 760 Z');
  if(type==='cute_b'&&!longer)clothing.push('M465 535 L559 535 L570 570 L454 570 Z');
  if(type.startsWith('anime_'))clothing.push('M430 238 H600 V350 H430 Z');
  const fringe=type==='cute_a'&&['original','short_sidebraid'].includes(hairStyle)?'<path d="M466 360 C475 382 488 408 510 421 L541 435 C521 418 532 393 539 369 L535 355 Z" fill="white"/>':'';
  const svg=`<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1536"><mask id="m"><rect width="1024" height="${bottom}" fill="white"/><path d="${facePath}" fill="black"/>${fringe}${clothing.map(d=>`<path d="${d}" fill="black"/>`).join('')}</mask><rect width="1024" height="1536" fill="white" mask="url(#m)"/></svg>`;
  return `url("data:image/svg+xml,${encodeURIComponent(svg)}")`;
}
function sparkleMakeSelection(target){
  if(!target||window.matchMedia('(prefers-reduced-motion: reduce)').matches)return;
  target.querySelector('.selection-sparkle')?.remove();
  const sparkle=document.createElement('span');sparkle.className='selection-sparkle';sparkle.setAttribute('aria-hidden','true');
  sparkle.textContent='✦';target.append(sparkle);
  sparkle.addEventListener('animationend',()=>sparkle.remove(),{once:true});
}
function renderMake(){
  const [key,label]=KyaraMake.steps[makeStep];
  const showEyes=['eyeShape','irisColor','eyebrow'].includes(key);
  const showHair=['hairStyle','makeHairColor','ornament'].includes(key);
  const showOutfit=['outfitStyle','garmentColor'].includes(key);
  $('#eye-selection-sample')?.remove();
  $('#appearance-selection-sample')?.remove();
  $('#review-display-control')?.remove();
  if(showEyes||showHair||showOutfit){
    const sample=document.createElement('div');sample.id='eye-selection-sample';sample.className='eye-selection-sample';
    if(!showEyes){sample.id='appearance-selection-sample';sample.className=`appearance-selection-sample ${showHair?'hair-sample':'outfit-sample'}`;}
    sample.dataset.type=makeDraft.avatarType.startsWith('cute_')?'cute':'anime';
    sample.dataset.avatarType=makeDraft.avatarType;
    sample.dataset.hairStyle=makeDraft.hairStyle;
    sample.setAttribute('role','img');sample.setAttribute('aria-label',showEyes?'選択中の目の形・瞳の色・眉のプレビュー':showHair?'選択中の髪型と髪色・飾りのプレビュー':'選択中の衣装と衣装色のプレビュー');
    let frame;
    if(showEyes){
      const preview=document.createElement('div');
      renderAvatar(preview,{...makeDraft,hairStyle:'original',makeHairColor:'brown',outfitStyle:'original',garmentColor:'original',ornament:'none'});
      frame=preview.querySelector('.avatar-stack');
    }else if(key==='hairStyle'){
      const preview=document.createElement('div');
      renderAvatar(preview,{...makeDraft,makeHairColor:'brown'});
      frame=preview.querySelector('.avatar-stack');
    }else frame=$('#character-preview .avatar-stack').cloneNode(true);
    frame.setAttribute('aria-hidden','true');
    if(showHair&&['original','short_sidebraid'].includes(makeDraft.hairStyle)){
      const filter=frame.querySelector('[data-color-layer="makeHairColor"]')?.style.filter||'none';
      const ornament=frame.querySelector('img[src*="ornament"]')?.cloneNode(true);
      const image=document.createElement('img');image.src=makeDraft.avatarType==='cute_a'&&makeDraft.hairStyle==='short_sidebraid'?'../assets/avatars/parts/cute_a_short_sidebraid_sample.png':`../assets/avatars/parts/${makeDraft.avatarType}_short_hair_sample.png`;image.alt='';image.className='hair-only-image';image.style.filter=filter;
      frame.classList.add('hair-only-short');frame.replaceChildren(image);
      if(ornament){ornament.classList.add('hair-only-ornament');frame.append(ornament);}
    }
    if(showHair&&makeDraft.avatarType==='cute_b'&&['long','long_straight'].includes(makeDraft.hairStyle)){
      const filter=frame.querySelector('[data-color-layer="makeHairColor"]')?.style.filter||'none';
      const ornament=frame.querySelector('img[src*="ornament"]')?.cloneNode(true);
      const image=document.createElement('img');image.src=`../assets/avatars/parts/cute_b_long_${makeDraft.hairStyle==='long'?'basic':'straight'}_sample.png`;image.alt='';image.width=1024;image.height=1536;image.style.filter=filter;
      frame.replaceChildren(image);if(ornament)frame.append(ornament);
    }
    if(showHair&&makeDraft.avatarType==='cute_b'&&!['original','long','long_straight'].includes(makeDraft.hairStyle)){
      frame.querySelectorAll('.avatar-body-cover').forEach(layer=>layer.remove());
      const mask=makeDraft.hairStyle==='wave'?`url("${KyaraBlueMasks.hair}")`:makeDraft.hairStyle==='long_straight'?hairSampleMask('cute_b','long_straight'):`url("${KyaraHairMasks[makeDraft.hairStyle==='medium'?'medium':'original']}")`;
      const base=frame.querySelector('.avatar-art:not(.avatar-tint)');
      base.style.maskImage=mask;base.style.webkitMaskImage=mask;
      base.style.maskSize='100% 100%';base.style.webkitMaskSize='100% 100%';
      if(makeDraft.hairStyle==='wave'){
        const cleanup='<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1536"><mask id="m"><rect width="1024" height="1536" fill="white"/><ellipse cx="463" cy="600" rx="6" ry="13" fill="black"/><ellipse cx="576" cy="600" rx="6" ry="13" fill="black"/><ellipse cx="430" cy="594" rx="4" ry="6" fill="black"/></mask><rect width="1024" height="1536" fill="white" mask="url(#m)"/></svg>';
        frame.style.maskImage=`url("data:image/svg+xml,${encodeURIComponent(cleanup)}")`;frame.style.webkitMaskImage=frame.style.maskImage;frame.style.maskSize='100% 100%';frame.style.webkitMaskSize='100% 100%';
      }
      if(makeDraft.hairStyle==='wave'&&(key==='hairStyle'||makeDraft.makeHairColor==='brown')){
        base.style.filter=KyaraMake.sampleHairBrownFilter();
        frame.querySelector('[data-color-layer="makeHairColor"]')?.remove();
      }
      frame.querySelectorAll('.avatar-tint:not([data-color-layer="makeHairColor"])').forEach(layer=>layer.remove());
      frame.querySelectorAll('.avatar-art img[src*="eyes_"],.avatar-art img[src*="brows_"]').forEach(layer=>layer.remove());
    }
    if(showHair){
      frame.querySelectorAll('.avatar-tint:not([data-color-layer="makeHairColor"]),[data-eye-shape],[data-eyebrow]').forEach(layer=>layer.remove());
      if(makeDraft.avatarType!=='cute_b'&&!['original','short_sidebraid'].includes(makeDraft.hairStyle)){
        const mask=hairSampleMask(makeDraft.avatarType,makeDraft.hairStyle);
        frame.style.maskImage=mask;frame.style.webkitMaskImage=mask;frame.style.maskSize='100% 100%';frame.style.webkitMaskSize='100% 100%';
      }
    }
    sample.append(frame);
    $('#make-controls').before(sample);
  }
  $('#make-step-title').textContent=label;
  $('#make-progress').max=KyaraMake.steps.length-1;
  $('#make-progress').value=makeStep;
  $('#make-progress-text').textContent=`${makeStep} / ${KyaraMake.steps.length-1}　${label}`;
  const stepList=$('#make-step-list');stepList.replaceChildren();
  KyaraMake.steps.forEach(([id,title],index)=>{
    if(index===0||id==='review')return;
    const button=document.createElement('button');button.type='button';button.textContent=title;
    button.disabled=index>makeFurthestStep||(!!reviewEditSnapshot&&index!==makeStep);
    if(index===makeStep)button.setAttribute('aria-current','step');
    if(index>makeFurthestStep)button.title='まだ到達していない項目です';
    button.addEventListener('click',()=>{if(index===makeStep){$('#make-step-menu').open=false;$('#make-progress-text').focus();return;}reviewEditSnapshot={draft:{...makeDraft},byType:structuredClone(makeDraftsByType),returnStep:makeStep};goMakeStep(index);});
    stepList.append(button);
  });
  $('#make-back').disabled=makeStep===1&&!reviewEditSnapshot;
  $('#make-back').textContent=reviewEditSnapshot?'キャンセル':'戻る';
  $('#make-next').hidden=key==='review';
  $('#make-next').textContent=reviewEditSnapshot?(reviewEditSnapshot.returnStep===KyaraMake.steps.length-1?'この内容で変更する →':'変更して元の項目へ戻る →'):`${label}を決定して次へ →`;
  $('#make-next').disabled=key==='hairStyle'&&hairBrowseLength!==KyaraMake.hairLengths[makeDraft.hairStyle];
  $('#make-finish').hidden=key!=='review';
  $('#make-options-note').textContent=key==='review'?'保存すると、香りの提案に進めます。':reviewEditSnapshot?(reviewEditSnapshot.returnStep===KyaraMake.steps.length-1?'変更後、完成確認に戻ります。':'変更後、元の項目に戻ります。'):key==='type'?'青髪の子を作るときはType Bを選んでね。':'';
  if(key==='hairStyle')$('#make-options-note').textContent=hairBrowseLength!==KyaraMake.hairLengths[makeDraft.hairStyle]?'この長さの髪型を選ぶか、選択中の長さへ戻ってください。':makeDraft.hairStyle==='medium'?'以前選んだミディアムを保持しています。変更する場合は新しい髪型を選んでください。':'髪型のサンプルは長さの目安です。完成したアバターの髪型は、組み合わせによって異なります。';
  if(key==='makeHairColor'&&makeDraft.avatarType==='cute_b'&&makeDraft.hairStyle==='wave')$('#make-options-note').textContent='この髪型はアイスブルー以外を調整中です。保存済みの色は保持します。';
  if(makeBuiltStep!==makeStep){
    makeBuiltStep=makeStep;const container=$('#make-controls');container.replaceChildren();
    if(key==='review'){
      const list=document.createElement('dl');list.className='make-review';
      KyaraMake.steps.filter(([id])=>id!=='review').forEach(([id,title])=>{
        const term=document.createElement('dt');term.textContent=title;
        const detail=document.createElement('dd');detail.textContent=makeOptions(id).find(([value])=>value===makeValue(id))?.[1]||'基本';
        const edit=document.createElement('button');edit.type='button';edit.className='reset';edit.dataset.reviewEdit=id;edit.textContent='変更';edit.setAttribute('aria-label',`${title}を変更`);edit.addEventListener('click',()=>{reviewEditSnapshot={draft:{...makeDraft},byType:structuredClone(makeDraftsByType),returnStep:makeStep};goMakeStep(KyaraMake.steps.findIndex(([value])=>value===id));});
        detail.append(edit);list.append(term,detail);
      });container.append(list);
    }else{
      const group=document.createElement('fieldset');const legend=document.createElement('legend');legend.textContent=label;group.append(legend);
      if(key==='hairStyle'){
        const heading=document.createElement('p');heading.className='hair-length-label';heading.textContent='長さ';group.append(heading);
        const lengths=document.createElement('div');lengths.className='choices hair-length-choices';lengths.setAttribute('role','group');lengths.setAttribute('aria-label','髪の長さ');
        [['short','ショート'],['medium','ミディアム'],['long','ロング']].forEach(([id,name])=>{
          const button=document.createElement('button');button.type='button';button.className='choice';button.dataset.hairLength=id;button.textContent=name;
          button.addEventListener('click',()=>{hairBrowseLength=id;render();});lengths.append(button);
        });group.append(lengths);
        const styleHeading=document.createElement('p');styleHeading.className='hair-length-label';styleHeading.textContent='スタイル';group.append(styleHeading);
      }
      const row=document.createElement('div');row.className='choices make-step-choices';
      if(key==='style'||key==='type')row.classList.add('style-choices');
      if(['irisColor','makeHairColor','garmentColor'].includes(key))row.classList.add('color-choices');
      makeOptions(key).forEach(([id,name])=>{
        if(key==='hairStyle'&&id==='medium')return; // 保存済みの旧素材は保持し、新しい選択肢には表示しない。
        const button=document.createElement('button');button.type='button';button.className='choice';button.dataset.makeKey=key;button.dataset.makeValue=id;button.textContent=name;
        if(key==='style'||key==='type'){
          const image=document.createElement('img');image.alt='';image.width=1024;image.height=1536;image.src=`../assets/avatars/base/${key==='style'?id:makeValue('style')}_${key==='type'?id:makeValue('type')}_base.png`;button.prepend(image);
        }
        if(key==='style'||key==='type'){
          button.setAttribute('aria-label',name);
          button.lastChild.remove();
        }
        button.disabled=!makeOptionAvailable(key,id,makeDraft);
        if(button.disabled){const status=document.createElement('span');status.className='fine';status.dataset.availability='pending';status.textContent='素材検証待ち';button.append(status);}
        button.addEventListener('click',()=>{
          if(!makeOptionAvailable(key,id,makeDraft))return;
          if(key==='style'||key==='type'){
            const nextType=key==='style'?`${id}_${makeValue('type')}`:`${makeValue('style')}_${id}`;
            makeDraftsByType[makeDraft.avatarType]=Object.fromEntries(KyaraMake.fields.map(field=>[field,makeDraft[field]]));
            makeDraft={...makeDraft,...KyaraMake.defaults,...makeDraftsByType[nextType],avatarType:nextType};
          }else {const previous=makeDraft[key];makeDraft[key]=id;if(key==='outfitStyle'&&id==='coat')makeDraft.garmentColor='original';if(key==='hairStyle'&&id==='wave'&&previous!=='wave'&&makeDraft.avatarType==='cute_b')makeDraft.makeHairColor='iceblue';}
          $('#make-complete').hidden=true;render();sparkleMakeSelection(button);sparkleMakeSelection(document.querySelector('#eye-selection-sample,#appearance-selection-sample')); 
        });
        if(key==='style'||key==='type'){
          const card=document.createElement('div');card.className='style-choice';
          const caption=document.createElement('span');caption.className='style-choice-label';caption.textContent=name;caption.setAttribute('aria-hidden','true');
          caption.addEventListener('click',()=>button.click());
          card.append(button,caption);row.append(card);
        }else row.append(button);
      });group.append(row);container.append(group);
    }
  }
  all('[data-make-key]').forEach(button=>{
    const enabled=makeOptionAvailable(button.dataset.makeKey,button.dataset.makeValue,makeDraft);
    button.disabled=!enabled;
    const status=button.querySelector('[data-availability]');
    if(enabled)status?.remove();
    else if(!status){const pending=document.createElement('span');pending.className='fine';pending.dataset.availability='pending';pending.textContent='素材検証待ち';button.append(pending);}
    button.setAttribute('aria-pressed',String(makeValue(button.dataset.makeKey)===button.dataset.makeValue));
    if(button.dataset.makeKey==='hairStyle')button.hidden=KyaraMake.hairLengths[button.dataset.makeValue]!==hairBrowseLength;
  });
  all('[data-hair-length]').forEach(button=>button.setAttribute('aria-pressed',String(button.dataset.hairLength===hairBrowseLength)));
}
$('#make-preview-open').addEventListener('click',()=>{const dialog=$('#make-preview-dialog');renderAvatar($('#make-preview-avatar'),makeDraft);dialog.showModal();});
$('#make-preview-close').addEventListener('click',()=>$('#make-preview-dialog').close());
document.addEventListener('click',event=>{const menu=$('#make-step-menu');if(menu.open&&!menu.contains(event.target))menu.open=false;});
document.addEventListener('keydown',event=>{const menu=$('#make-step-menu');if(event.key==='Escape'&&menu.open){menu.open=false;$('#make-progress-text').focus();}});
function goMakeStep(index){
  if(makeAdvanceTimer!==null){clearTimeout(makeAdvanceTimer);makeAdvanceTimer=null;}
  if($('#birth-dialog').open)$('#birth-dialog').close();
  makeStep=Math.max(1,Math.min(KyaraMake.steps.length-1,index));
  if(!reviewEditSnapshot)makeFurthestStep=Math.max(makeFurthestStep,makeStep);
  $('#make-step-menu').open=false;
  if(KyaraMake.steps[makeStep][0]==='hairStyle')hairBrowseLength=KyaraMake.hairLengths[makeDraft.hairStyle];
  previewMode=['eyeShape','irisColor','eyebrow'].includes(KyaraMake.steps[makeStep][0])?'face':'full';
  $('#make-scroll').scrollTop=0;
  render();
  const title=$('#make-step-title');
  title.focus({preventScroll:true});
  const editor=$('.make-editor');
  editor.classList.remove('review-arrival');
  if(KyaraMake.steps[makeStep][0]==='review'){
    editor.scrollIntoView({block:'start',inline:'nearest'});
    if(!window.matchMedia('(prefers-reduced-motion: reduce)').matches){
      requestAnimationFrame(()=>{if(KyaraMake.steps[makeStep][0]==='review')editor.classList.add('review-arrival');});
    }
  }else title.scrollIntoView({block:'start',inline:'nearest'});
}
$('#make-back').addEventListener('click',()=>{if(reviewEditSnapshot){makeDraft=reviewEditSnapshot.draft;makeDraftsByType=reviewEditSnapshot.byType;const returnStep=reviewEditSnapshot.returnStep;reviewEditSnapshot=null;goMakeStep(returnStep);}else goMakeStep(makeStep-1);});
$('#make-next').addEventListener('click',()=>{
  if(makeAdvanceTimer!==null)return;
  const finish=()=>{makeAdvanceTimer=null;if(reviewEditSnapshot){const returnStep=reviewEditSnapshot.returnStep;reviewEditSnapshot=null;goMakeStep(returnStep);}else goMakeStep(makeStep+1);};
  if(window.matchMedia('(prefers-reduced-motion: reduce)').matches){finish();return;}
  sparkleMakeSelection($('#make-next'));
  makeAdvanceTimer=setTimeout(finish,500);
});
$('#make-reset').addEventListener('click',()=>{if(!window.confirm('作成中の外見をすべて初期状態に戻しますか？ 保存済みの外見は変わりません。'))return;makeDraft={...makeDraft,...KyaraMake.defaults,avatarType:defaults.avatarType};makeDraftsByType={};reviewEditSnapshot=null;makeFurthestStep=1;hairBrowseLength=null;$('#make-complete').hidden=true;makeBuiltStep=-1;goMakeStep(1);});
$('#make-finish').addEventListener('click',()=>{
  const wasCreated=state.avatarStatus==='created';
  const appearanceChanged=appearanceFields.some(key=>state[key]!==makeDraft[key]);
  if(appearanceChanged){state.scent=null;bookingStart();}
  appearanceFields.forEach(key=>state[key]=makeDraft[key]);
  state.avatarStatus='created';
  state.expression='base';state.pose='base';sampleRoom=false;const saved=save();render();
  $('#make-complete p').textContent=appearanceChanged?'外見を保存しました。以前の香り候補は解除し、この外見から新しい候補を提案します。店頭で試したい香料の選択は保持しています。':'外見を保存しました。この子に似合う香りを見つけましょう。';
  $('#make-complete').hidden=false;
  renderAvatar($('#birth-avatar'),state);
  const firstScent=KyaraFragrance.recommend(state)[0].recipe;
  $('#birth-scent-title').textContent=firstScent.name;
  $('#birth-scent-notes').textContent=firstScent.notes.map(id=>KyaraFragrance.notes.find(note=>note[0]===id)[1]).join(' ・ ');
  const mode=!wasCreated?'birth':appearanceChanged?'update':'unchanged';
  const rare=(mode==='unchanged')?null:findRareDesign(state);
  $('#birth-title').textContent=mode==='birth'?'この子が、誕生しました！':mode==='update'?'この子の装いを更新しました':'この子の外見を確認しました';
  $('#birth-message').textContent=saved?(mode==='birth'?'ここから、この子との時間が始まります。':mode==='update'?'新しい装いのこの子と、また一緒に。':'今の外見を保存しました。'):'保存は利用できないため、この画面内でお楽しみください。';
  if(rare){$('#birth-title').textContent='特別な組み合わせを見つけました！';$('#birth-message').textContent=saved?'この子との出会いを、楽しんでね。':'この子との出会いを、この画面で楽しんでね。';}
  const dialog=$('#birth-dialog');if(dialog.open)dialog.close();
  clearRareIntro();dialog.dataset.rare=rare?.id||'';
  window.scrollTo({top:0,behavior:'instant'});
  dialog.dataset.celebration=rare?'birth':mode;dialog.showModal();
  $('#birth-title').focus({preventScroll:true});dialog.scrollTop=0;
  if(rare)startRareIntro(rare);
});
function clearRareIntro(){if(rareIntroTimer!==null){clearTimeout(rareIntroTimer);rareIntroTimer=null;}$('#rare-intro').hidden=true;}
function revealRare(){clearRareIntro();const dialog=$('#birth-dialog');if(!dialog.open)return;dialog.dataset.celebration='replay-reset';void dialog.offsetWidth;dialog.dataset.celebration='birth';$('#birth-title').focus({preventScroll:true});}
function startRareIntro(rare){
  const intro=$('#rare-intro');const item=KyaraCatalog.find(entry=>entry.style==='CUTE'&&entry.id===rare.id&&/^kyara_[a-z0-9_]+\.png$/.test(entry.file));
  if(!item||window.matchMedia('(prefers-reduced-motion: reduce)').matches)return;
  $('#rare-intro-image').src=`../assets/avatars/designs/${item.file}`;intro.hidden=false;$('#rare-skip').focus({preventScroll:true});rareIntroTimer=setTimeout(revealRare,2200);
}
$('#rare-skip').addEventListener('click',revealRare);
$('#birth-dialog').addEventListener('close',()=>{if(!$('#birth-dialog').open)clearRareIntro();});
$('#birth-close').addEventListener('click',()=>$('#birth-dialog').close());

$('#birth-scent-link').addEventListener('click',()=>$('#birth-dialog').close());
$('#birth-atelier-link').addEventListener('click',()=>$('#birth-dialog').close());
$('#birth-replay').addEventListener('click',()=>{
  const dialog=$('#birth-dialog');
  clearRareIntro();
  dialog.dataset.celebration='replay-reset';
  dialog.scrollTop=0;
  void dialog.offsetWidth;
  $('#birth-title').textContent=dialog.dataset.rare?'特別な組み合わせを見つけました！':'この子の誕生を、もう一度！';
  $('#birth-message').textContent=dialog.dataset.rare?'この子との出会いを、楽しんでね。':'誕生の演出を再生しています。';
  dialog.dataset.celebration='birth';
  if(dialog.dataset.rare)startRareIntro({id:dialog.dataset.rare});
});
['wall','furniture','decor'].forEach(key=>choiceGroup(key,$('#room-controls')));
choiceGroup('bottle',$('#bottle-options'));
all('[data-preview-mode]').forEach(button=>button.addEventListener('click',()=>{
  previewMode=button.dataset.previewMode==='face'?'face':'full';
  renderPreview();
}));
function renderPreview(){
  const preview=$('#character-preview');
  const selectionOnly=KyaraMake.steps[makeStep][0]!=='review';
  preview.hidden=selectionOnly;
  preview.closest('.make-editor').dataset.selectionOnly=String(selectionOnly);
  preview.dataset.mode=previewMode;
  preview.dataset.type=makeDraft.avatarType.startsWith('cute_')?'cute':'anime';
  const silhouette=KyaraMake.steps[makeStep][0]!=='review'&&!['style','type'].includes(KyaraMake.steps[makeStep][0]);
  preview.dataset.silhouette=String(silhouette);
  const showEyes=['eyeShape','irisColor','eyebrow'].includes(KyaraMake.steps[makeStep][0]);
  preview.dataset.focus=showEyes?'eyes':'none';
  preview.querySelector('.preview-hint').textContent=showEyes?'目・瞳・眉を一緒に確認できます。':silhouette?'選択中はシルエットを表示します。色や顔は完成確認で見られます。':'「全身」「顔アップ」を切り替えて確認できます。';
  all('[data-preview-mode]').forEach(button=>button.setAttribute('aria-pressed',String(button.dataset.previewMode===previewMode)));
}
function memo() {
  const selected=notes.filter(n=>state.notes.includes(n[0])).map(n=>n[1]);
  const recipe=state.scent?scents[state.scent]:null;
  const proposed=recipe?recipe.notes.map(id=>notes.find(note=>note[0]===id)[1]).join('・'):'未選択';
  return `この子の香り候補：${recipe?recipe.name:'まだ保存していません'}。提案の4香料：${proposed}。店頭で試したい香料：${selected.length?selected.join('・'):'未選択'}。ボトル：${choices.bottle.find(x=>x[0]===state.bottle)[1]}。公式レシピではなく、店頭で試して調整するための候補です。`;
}
// ファイル名は許可済みIDからのみ作成。表情PNGは全身画像に重ねる差分素材。
function renderAvatar(container, selection) {
  const safe=validateState(selection);
  const frame=document.createElement('div');frame.className='avatar avatar-stack';
  const image=document.createElement('img');
  image.src=`../assets/avatars/base/${safe.avatarType}_base.png`;
  if(safe.avatarType==='cute_a'&&['medium_straight','long_straight'].includes(safe.hairStyle)){
    image.src=`../assets/avatars/parts/cute_a_${safe.hairStyle==='medium_straight'?'medium':'long'}_straight_base.png`;
  }
  image.width=1024;image.height=1536;image.alt='';
  const type=choices.avatarType.find(([id])=>id===safe.avatarType)[1];
  frame.setAttribute('role','img');
  frame.setAttribute('aria-label',`${type}・基本表情・基本ポーズ`);
  const blueDesign=rareDesigns[0].match;
  const inMake=!!container.closest('[data-view="make"]');
  const showApproved=(!inMake||KyaraMake.steps[makeStep][0]==='review')&&Object.entries(blueDesign).every(([key,value])=>safe[key]===value);
  if(showApproved){
    image.src='../assets/avatars/designs/kyara_01_cute_b_iceblue.png';image.dataset.approvedDesign='01';frame.append(image);
  }else if(safe.avatarType==='cute_b'){
    const art=KyaraMake.makeArt(safe);frame.append(art);
    KyaraMake.addColorLayers(frame,safe,art);KyaraMake.addOrnament(frame,safe);
  }else{
    if(safe.avatarType==='cute_a'&&['modern','layered','coat'].includes(safe.outfitStyle)){
      if(!['original','short_sidebraid'].includes(safe.hairStyle)){
        const backHair=image.cloneNode(true),mask=hairSampleMask(safe.avatarType,safe.hairStyle);
        backHair.style.maskImage=mask;backHair.style.webkitMaskImage=mask;backHair.style.maskSize='100% 100%';backHair.style.webkitMaskSize='100% 100%';frame.append(backHair);
      }
      image.style.clipPath='inset(0 0 64.5% 0)';
    }
    frame.append(image);
    let braid=null;
    if(safe.avatarType==='cute_a'&&safe.hairStyle==='short_sidebraid'){
      braid=document.createElement('img');braid.alt='';braid.width=1024;braid.height=1536;braid.src='../assets/avatars/studies/cute_a_short_sidebraid_compatible_trial.png';braid.dataset.hairDetail='sidebraid';
      braid.style.maskImage='radial-gradient(ellipse 8% 7% at 68% 20%, black 45%, transparent 100%)';braid.style.webkitMaskImage=braid.style.maskImage;frame.append(braid);
    }
    if(safe.avatarType==='cute_a'&&['droop','almond'].includes(safe.eyeShape)){
      const eyes=document.createElement('img');eyes.alt='';eyes.width=1024;eyes.height=1536;
      eyes.src=`../assets/avatars/parts/cute_a_eyes_${safe.eyeShape==='almond'?'cool':'droop'}.png`;
      eyes.dataset.eyeShape=safe.eyeShape;frame.append(eyes);
    }
    if(safe.avatarType==='cute_a'){
      const brows=document.createElement('img');brows.alt='';brows.width=1024;brows.height=1536;
      brows.src=`../assets/avatars/parts/cute_a_brows_${safe.eyebrow==='flat'?'flat':safe.eyebrow==='arch'?'arch':'basic'}.png`;
      brows.dataset.eyebrow=safe.eyebrow;frame.append(brows);
    }
    if(safe.avatarType==='cute_a'&&['modern','layered','coat'].includes(safe.outfitStyle)){
      const outfit=document.createElement('img');outfit.src=safe.outfitStyle==='modern'?'../assets/avatars/designs/kyara_09_cute_a_charcoal.png':safe.outfitStyle==='coat'?'../assets/avatars/studies/cute_a_long_coat_trial.png':'../assets/avatars/studies/cute_a_02_layered_outfit_clean.png';outfit.alt='';outfit.width=1024;outfit.height=1536;outfit.style.clipPath='polygon(40% 35.5%,60% 35.5%,60% 39.5%,100% 39.5%,100% 100%,0 100%,0 39.5%,40% 39.5%)';outfit.dataset.outfitStyle=safe.outfitStyle;frame.append(outfit);
    }
    KyaraMake.addCuteAIris(frame,safe);
    const hairColorSource=image.cloneNode(true);hairColorSource.style.clipPath='';
    KyaraMake.addBaseHairColor(frame,safe,hairColorSource,hairSampleMask(safe.avatarType,safe.hairStyle));
    if(braid){const color=frame.querySelector('[data-color-layer="makeHairColor"]');if(color){const coloredBraid=braid.cloneNode(true);coloredBraid.style.filter=color.style.filter;frame.append(coloredBraid);}}
    KyaraMake.addOrnament(frame,safe);
  }
  container.replaceChildren(frame);
}
function render() {
  all('[data-avatar]').forEach(el=>renderAvatar(el,el.closest('[data-view="make"]')?makeDraft:state));
  renderPreview();
  renderMake();
  $('#atelier-empty').hidden=state.avatarStatus==='created';
  $('#atelier-experience').hidden=state.avatarStatus!=='created';
  all('[data-key]').forEach(el=>el.setAttribute('aria-pressed',String(state[el.dataset.key]===el.dataset.value)));
  const room=sampleRoom?{wall:'rose',furniture:'sand',decor:'both',gift:true}:state;
  $('#room-preview').style.setProperty('--wall',{linen:'#e6e3d9',sage:'#dce3d6',rose:'#ebdcd6'}[room.wall]);
  $('#room-preview .furniture').style.background={olive:'#75816c',sand:'#b49b7b',charcoal:'#535958'}[room.furniture];
  $('#room-preview .plant').hidden=room.decor==='bottle';
  $('#room-preview .bottle').hidden=!(room.gift || room.decor==='bottle' || room.decor==='both');
  $('#room-preview .scent-glow').hidden=!room.gift;
  $('#room-preview .scent-glow').style.background=`radial-gradient(ellipse at center,${state.scent?scents[state.scent].color:'#decdb8'}88,transparent 70%)`;
  $('#room-scent').textContent=sampleRoom?'サンプルルームを表示中。あなたの部屋の保存内容は維持されます。':`この子の香り候補：${state.scent?scents[state.scent].name:'まだ保存していません'}`;
  $('#return-room').hidden=!sampleRoom;
  $('#bottle-demo').textContent=state.gift?'来店特典の演出をしまう':'来店特典の演出を試す';
  const workshopNotes=notes.filter(n=>state.notes.includes(n[0])).map(n=>n[1]);
  const atelierHasScent=state.avatarStatus==='created'&&!!state.scent;
  $('#atelier-scent-empty').hidden=atelierHasScent;
  $('#atelier-scent-saved').hidden=!atelierHasScent;
  $('#atelier-scent-saved').dataset.scent=atelierHasScent?state.scent:'';
  $('#atelier-scent-name').textContent=atelierHasScent?scents[state.scent].name:'';
  $('#atelier-scent-notes').textContent=atelierHasScent?(workshopNotes.length?workshopNotes.join(' ・ '):'香料は選択されていません。'):'';
  $('#workshop-memo').textContent=`香り：${state.scent?scents[state.scent].name:'未選択'} ／ 試したい香料：${workshopNotes.length?workshopNotes.join('・'):'未選択'}`;
  const legacyBottle=!['pearl','drop','forest'].includes(state.bottle);
  $('#bottle-legacy').hidden=!legacyBottle;
  $('#bottle-legacy').textContent=legacyBottle?`以前選んだ「${choices.bottle.find(item=>item[0]===state.bottle)[1]}」を保持しています。変更する場合は新しいボトルを選んでください。`:'';
  $('#notes-count').textContent=`香料候補 ${state.notes.length} / 4 選択中`;
  all('[data-note]').forEach(el=>el.setAttribute('aria-pressed',String(state.notes.includes(el.dataset.note))));
  renderFragrance();
}
function textElement(tag,text,className){const element=document.createElement(tag);element.textContent=text;if(className)element.className=className;return element;}
function renderFragrance(){
  const created=state.avatarStatus==='created';
  $('#diagnosis-empty').hidden=created;$('#diagnosis-experience').hidden=!created;$('#scent-note-section').hidden=!created||!state.scent;
  $('#scent-continue').hidden=!state.scent;
  const list=$('#fragrance-candidates');list.replaceChildren();
  $('#diagnosis-result').hidden=!state.scent;
  $('#diagnosis-result').textContent=state.scent?`保存した候補：${scents[state.scent].name}。下の香料欄で、店頭で試したいものを選び直せます。`:'';
  if(!created)return;
  KyaraFragrance.recommend(state).forEach(({recipe,evidence,score},index)=>{
    const card=document.createElement('article');card.className='fragrance-card';card.style.setProperty('--scent-color',recipe.color);card.dataset.recipe=recipe.id;
    card.append(textElement('p',index===0?'この子への第一候補':'別の雰囲気も楽しむ','eyebrow'),textElement('h2',recipe.name),textElement('p',recipe.description));
    const reason=evidence.slice(0,2).map(item=>`「${item.label}」`).join('と');
    const detail=document.createElement('details');detail.className='fragrance-detail';const summary=textElement('summary','香りの詳しい内容を見る');detail.append(summary);
    detail.append(textElement('p',score>0?`選んだ${reason}の見た目の印象から、この組み合わせを提案します。`:'別の雰囲気を試すための候補です。アバターとの対応による加点はありません。','fragrance-reason'));
    const pyramid=document.createElement('dl');pyramid.className='note-pyramid';
    for(const group of ['トップ','ミドル','ラスト']){
      pyramid.append(textElement('dt',group),textElement('dd',recipe.notes.map(id=>notes.find(note=>note[0]===id)).filter(note=>note[2]===group).map(note=>note[1]).join('・')));
    }
    const selected=state.scent===recipe.id;
    function selectRecipe(){if(state.scent!==recipe.id){state.scent=recipe.id;state.notes=[...recipe.notes];bookingStart();}save();render();}
    const button=textElement('button','この香りを選んで、店舗体験へ →','button');button.type='button';button.dataset.selectRecipe=recipe.id;button.setAttribute('aria-pressed',String(selected));
    button.addEventListener('click',()=>{selectRecipe();location.hash='#workshop';});
    const adjust=textElement('button','この香りの香料を選び直す','fragrance-adjust-link');adjust.type='button';adjust.dataset.adjustRecipe=recipe.id;
    adjust.addEventListener('click',()=>{selectRecipe();const details=$('.scent-adjust');details.open=true;details.scrollIntoView({block:'start'});details.querySelector('summary').focus({preventScroll:true});});
    const notesLine=textElement('p',recipe.notes.map(id=>notes.find(note=>note[0]===id)[1]).join(' ・ '),'fragrance-notes');
    detail.append(pyramid);card.append(notesLine,detail,button,adjust);list.append(card);
  });
}
notes.forEach(([id,name,description])=>{const button=document.createElement('button');button.type='button';button.className='choice';button.dataset.note=id;button.textContent=name;const sub=document.createElement('span');sub.textContent=description;button.append(sub);button.addEventListener('click',()=>{if(state.notes.includes(id))state.notes=state.notes.filter(n=>n!==id);else if(state.notes.length<4)state.notes.push(id);else{$('#notes-count').textContent='選べる候補は4つまでです。選択中の香料をもう一度押して外してください。';return;}save();render();});$('#scent-options').append(button);});
$('#visit-demo').addEventListener('click',()=>{sampleRoom=true;render();});
$('#return-room').addEventListener('click',()=>{sampleRoom=false;render();});
$('#bottle-demo').addEventListener('click',()=>{sampleRoom=false;state.gift=!state.gift;save();render();});
function localDate(date){return `${date.getFullYear()}-${String(date.getMonth()+1).padStart(2,'0')}-${String(date.getDate()).padStart(2,'0')}`;}
function dateLimits(){const now=new Date();const end=new Date(now);end.setDate(end.getDate()+90);$('#booking-date').min=localDate(now);$('#booking-date').max=localDate(end);}
function bookingStart(){bookingDraft=null;$('#booking-form').hidden=false;$('#booking-review').hidden=true;$('#booking-complete').hidden=true;}
$('#booking-go-form').addEventListener('click',()=>{$('#booking-date').focus({preventScroll:true});$('#booking-date').scrollIntoView({block:'center'});});
$('#booking-form').addEventListener('submit',e=>{
  e.preventDefault();dateLimits();if(!e.currentTarget.reportValidity())return;
  bookingDraft={date:$('#booking-date').value,time:$('#booking-time').value,people:$('#booking-people').value,memo:memo()};
  $('#review-content').replaceChildren();[`${bookingDraft.date} / ${bookingDraft.time} / ${bookingDraft.people}人（すべてデモ）`,bookingDraft.memo].forEach(text=>{const p=document.createElement('p');p.textContent=text;$('#review-content').append(p);});
  $('#booking-form').hidden=true;$('#booking-review').hidden=false;$('#booking-review').focus();
});
$('#edit-booking').addEventListener('click',()=>{bookingStart();$('#booking-date').focus();});
$('#finish-booking').addEventListener('click',()=>{if(!bookingDraft)return;$('#booking-review').hidden=true;$('#booking-complete').hidden=false;bookingDraft=null;$('#booking-complete').focus();});
$('#new-booking').addEventListener('click',()=>{$('#booking-form').reset();bookingStart();$('#booking-date').focus();});
$('#reset-demo').addEventListener('click',()=>$('#reset-dialog').showModal());
$('#cancel-reset').addEventListener('click',()=>$('#reset-dialog').close());
$('#confirm-reset').addEventListener('click',()=>{state={...defaults,notes:[]};makeDraft={...state};makeStep=1;makeFurthestStep=1;reviewEditSnapshot=null;makeBuiltStep=-1;$('#make-complete').hidden=true;sampleRoom=false;try{localStorage.removeItem(STORAGE_KEY);$('#save-status').textContent='保存データを初期化しました。';}catch{$('#save-status').textContent='画面内の選択を初期化しました。ブラウザ保存の削除は利用できません。';}$('#booking-form').reset();bookingStart();render();$('#reset-dialog').close();});
function route(focus=true){if(makeAdvanceTimer!==null){clearTimeout(makeAdvanceTimer);makeAdvanceTimer=null;}let name=location.hash.slice(1);if(!['home','make','atelier','diagnosis','workshop','booking'].includes(name))name='home';all('[data-view]').forEach(view=>view.hidden=view.dataset.view!==name);all('.nav a').forEach(a=>{if(a.hash===`#${name}`)a.setAttribute('aria-current','page');else a.removeAttribute('aria-current');});document.title=`${({home:'あなただけの存在に、唯一の香りを。',make:'KYARA MAKE',atelier:'お店を散策',room:'KYARA ROOM',diagnosis:'香り診断',workshop:'香りづくり',booking:'デモ予約'})[name]}｜KYARA`;if(name==='booking'){dateLimits();bookingStart();}if(focus){$('#main').focus({preventScroll:true});window.scrollTo(0,0);}render();}
const atelierMotion=window.matchMedia('(prefers-reduced-motion: reduce)');
function syncAtelierMotion(){
  const toggle=$('#atelier-motion-toggle');
  toggle.hidden=atelierMotion.matches;
  if(atelierMotion.matches){$('.atelier-stage').classList.remove('is-paused');toggle.setAttribute('aria-pressed','false');toggle.textContent='動きを止める';}
}
$('#atelier-motion-toggle').addEventListener('click',()=>{
  const paused=$('.atelier-stage').classList.toggle('is-paused');
  $('#atelier-motion-toggle').setAttribute('aria-pressed',String(paused));
  $('#atelier-motion-toggle').textContent=paused?'動きを再開する':'動きを止める';
});
atelierMotion.addEventListener('change',syncAtelierMotion);syncAtelierMotion();
window.addEventListener('hashchange',()=>route());
// 明示的なURLは尊重し、URLに画面指定がない再訪時だけ保存済みの子のページを開く。
if(!location.hash&&state.avatarStatus==='created')history.replaceState(null,'','#atelier');
dateLimits();route(false);

// 画面に現れたときだけ、保存した香りのカードに花や葉を降らせる。
function initScentPetals(){
  const card=$('#atelier-scent-saved'),layer=card.querySelector('.scent-petals');
  for(let i=0;i<48;i++){
    const petal=document.createElement('span');petal.className=`scent-petal scent-petal-${i%3}`;
    petal.style.setProperty('--petal-x',`${3+(i*37)%94}%`);
    petal.style.setProperty('--petal-delay',`${(i%12)*0.11}s`);
    petal.style.setProperty('--petal-duration',`${2.8+(i%5)*0.25}s`);
    petal.style.setProperty('--petal-drift',`${(i%2?1:-1)*(12+(i%4)*8)}px`);
    petal.style.setProperty('--petal-size',`${12+(i%4)*3}px`);
    layer.append(petal);
  }
  if(!('IntersectionObserver' in window))return;
  new IntersectionObserver(entries=>entries.forEach(entry=>{
    card.classList.toggle('petals-falling',entry.isIntersecting&&!card.hidden);
  }),{threshold:.25}).observe(card);
}
initScentPetals();

// Reveal home-page introductions once, when they enter the viewport.
function initHomeReveals(){
  if(!('IntersectionObserver' in window)||window.matchMedia('(prefers-reduced-motion: reduce)').matches)return;
  const observer=new IntersectionObserver(entries=>{
    entries.forEach(entry=>{
      if(!entry.isIntersecting)return;
      entry.target.classList.add('home-revealed');
      observer.unobserve(entry.target);
    });
  },{threshold:.12});
  document.querySelectorAll('[data-view="home"] .section-heading, [data-view="home"] .home-step, [data-view="home"] .callout').forEach(element=>observer.observe(element));
}
initHomeReveals();

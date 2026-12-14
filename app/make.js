/* MAKE先行検証。外見の選択と、完成後の表情・ポーズを分離する。 */
'use strict';
window.KyaraMake = (() => {
  const colors = {
    irisColor: [['brown','ブラウン','none'],['amber','琥珀','sepia(.5) saturate(1.8) hue-rotate(5deg)'],['jade','緑','hue-rotate(65deg)'],['blue','青','hue-rotate(170deg)'],['violet','紫','hue-rotate(240deg)'],['gray','灰','grayscale(1)']],
    makeHairColor: [['brown','ブラウン','none'],['black','黒','grayscale(.9) brightness(.48)'],['charcoal','墨灰','grayscale(1) brightness(.7)'],['flax','亜麻','sepia(.3) brightness(1.3) saturate(.7)'],['auburn','赤茶','hue-rotate(-15deg) saturate(1.25)'],['silver','淡い銀','grayscale(1) brightness(1.65)']],
    garmentColor: [['original','元の配色','none'],['sage','セージ','hue-rotate(55deg) saturate(.65)'],['indigo','藍','hue-rotate(180deg) saturate(.7)'],['rose','灰桜','hue-rotate(-35deg) saturate(.65)'],['charcoal','墨','grayscale(1) brightness(.55)'],['sand','砂','sepia(.25) brightness(1.18)']]
  };
  const options = {
    eyeShape:[['round','丸目'],['droop','たれ目'],['almond','切れ長']],
    eyebrow:[['original','基本の眉'],['arch','アーチ眉'],['up','上がり眉']],
    hairStyle:[['original','基本の髪型'],['medium','ミディアム（候補）'],['long','ロング（候補）'],['wave','ウェーブ（候補）']],
    outfitStyle:[['original','基本の衣装'],['layered','和の重ね着（候補）'],['modern','ジャケット（候補）'],['coat','長丈の装い（候補）']],
    ornament:[['none','なし'],['flower','花飾り（候補）'],['cord','組紐（候補）'],['pin','髪飾り（候補）'],['ear','耳飾り（候補）']]
  };
  Object.entries(colors).forEach(([key,values])=>options[key]=values.map(([id,label])=>[id,label]));
  const defaults={eyeShape:'round',irisColor:'brown',eyebrow:'original',hairStyle:'original',makeHairColor:'brown',outfitStyle:'original',garmentColor:'original',ornament:'none'};
  const fields=Object.keys(defaults);
  const steps=[['style','基本スタイル'],['type','キャラクタータイプ'],['eyeShape','目の形'],['irisColor','瞳の色'],['eyebrow','眉毛'],['hairStyle','髪型'],['makeHairColor','髪色'],['outfitStyle','衣装'],['garmentColor','衣装の色'],['ornament','アクセサリー'],['review','完成確認']];
  function supported(key,id,draft){
    if(key==='style'||key==='type')return true;
    if(colors[key])return draft.avatarType==='cute_b'||id===defaults[key];
    if(draft.avatarType==='cute_b'&&key==='eyeShape'&&id==='almond')return true;
    if(draft.avatarType==='cute_b'&&({eyeShape:'droop',eyebrow:'arch',hairStyle:'medium',outfitStyle:'modern',ornament:'flower'})[key]===id)return true;
    return id===defaults[key];
  }
  function part(name){
    const image=document.createElement('img');image.src=`../assets/avatars/prototype/cute_b_${name}.png`;
    image.alt='';image.width=1024;image.height=1536;return image;
  }
  function makeArt(draft,pose='base',reaction='base'){
    if(pose!=='base'&&draft.outfitStyle!=='original')return null;
    const art=document.createElement('div');art.className='avatar-art';
    art.dataset.body=pose==='base'?`body_${draft.outfitStyle==='modern'?'modern':'original'}`:'body_hold_original';
    art.append(part(`head_${draft.hairStyle==='medium'?'medium':'original'}`));
    art.append(part(art.dataset.body));
    if(draft.eyeShape==='droop'||draft.eyeShape==='almond')art.append(part(`eyes_${draft.eyeShape}`));
    if(draft.eyebrow==='arch')art.append(part('brows_arch'));
    if(reaction==='smile'||reaction==='enjoy'){
      const mouth=document.createElement('img');mouth.alt='';mouth.width=1024;mouth.height=1536;mouth.src=`../assets/avatars/cute_b_${reaction==='smile'?'mouth_smile':'mouth_soft_smile'}.png`;art.append(mouth);
    }
    if(reaction==='enjoy'){
      const eyes=document.createElement('img');eyes.alt='';eyes.width=1024;eyes.height=1536;eyes.src='../assets/avatars/cute_b_eyes_closed.png';art.append(eyes);
    }
    return art;
  }
  function addOrnament(frame,draft){if(draft.avatarType==='cute_b'&&draft.ornament==='flower')frame.append(part('ornament_flower'));}
  // 領域指定による方式検証。最終マスクは境界の品質確認後に確定する。
  function addColorLayers(frame,draft,art){
    if(draft.avatarType!=='cute_b')return;
    Object.entries(colors).forEach(([key,values])=>{
      const option=values.find(([id])=>id===draft[key]);
      if(!option||option[2]==='none')return;
      const layer=art.cloneNode(true);
      layer.className='avatar-art avatar-tint';layer.dataset.colorLayer=key;
      if(key==='irisColor'){
        const mask='radial-gradient(ellipse 2.8% 1.65% at 42.4% 26.7%,#000 80%,transparent 100%),radial-gradient(ellipse 2.8% 1.65% at 58.6% 26.7%,#000 80%,transparent 100%)';
        layer.style.maskImage=mask;layer.style.webkitMaskImage=mask;
      }else if(key==='garmentColor'){
        const mask=`url("${KyaraMakeMasks[draft.outfitStyle==='modern'?'modern':'original']}")`;
        layer.style.maskImage=mask;layer.style.webkitMaskImage=mask;layer.style.maskSize='100% 100%';layer.style.webkitMaskSize='100% 100%';
      }else{
        const path='M180 60H850V675H180Z M489 255Q527 330 600 350Q655 354 698 378L709 448Q704 520 625 555L600 675H430V566L385 536Q335 500 340 430L370 405L450 395Q480 340 489 255Z';
        const mask=`url("data:image/svg+xml,${encodeURIComponent(`<svg xmlns='http://www.w3.org/2000/svg' width='1024' height='1536' viewBox='0 0 1024 1536'><defs><filter id='soft'><feGaussianBlur stdDeviation='1.5'/></filter></defs><path d='${path}' fill-rule='evenodd' fill='white' filter='url(#soft)'/></svg>`)}")`;
        layer.style.maskImage=mask;layer.style.webkitMaskImage=mask;layer.style.maskSize='100% 100%';layer.style.webkitMaskSize='100% 100%';
      }
      layer.style.filter=option[2];frame.append(layer);
      if(key==='makeHairColor')frame.append(part(art.dataset.body));
    });
  }
  return {options,defaults,fields,steps,supported,makeArt,addOrnament,addColorLayers};
})();

/* MAKE先行検証。外見の選択と、完成後の表情・ポーズを分離する。 */
'use strict';
window.KyaraMake = (() => {
  const colors = {
    irisColor: [['brown','ブラウン','none'],['amber','琥珀','iris'],['jade','緑','iris'],['blue','青','iris'],['violet','紫','iris'],['gray','灰','iris']],
    makeHairColor: [['brown','ブラウン','none'],['sage','セージグリーン','grayscale(1) sepia(.35) saturate(1.05) hue-rotate(65deg) brightness(1.23) contrast(.87)'],['charcoal','墨灰','grayscale(1) brightness(.85) contrast(.9)'],['flax','亜麻','sepia(.3) brightness(1.18) saturate(.65)'],['auburn','赤茶','hue-rotate(-20deg) saturate(1.05) brightness(1.05)'],['pink','くすみピンク','grayscale(1) sepia(.32) saturate(1.15) hue-rotate(300deg) brightness(1.27) contrast(.82)'],['iceblue','アイスブルー','grayscale(1) sepia(.3) saturate(1.3) hue-rotate(165deg) brightness(1.25) contrast(.88)'],['lavender','薄紫','grayscale(1) sepia(.42) saturate(1.55) hue-rotate(220deg) brightness(1.25) contrast(.85)']],
    garmentColor: [['original','元の配色','none'],['sage','セージ','hue-rotate(55deg) saturate(.65)'],['indigo','藍','hue-rotate(180deg) saturate(.7)'],['rose','灰桜','hue-rotate(-35deg) saturate(.65)'],['charcoal','墨','grayscale(1) brightness(.55)'],['sand','砂','sepia(.25) brightness(1.18)']]
  };
  const options = {
    eyeShape:[['round','丸目'],['droop','たれ目'],['almond','クール']],
    eyebrow:[['original','基本の眉'],['arch','アーチ眉'],['flat','平行眉']],
    hairStyle:[['original','基本のショート'],['short_sidebraid','横流しショート・サイド編み込み'],['bob_braid','編み込みボブ'],['medium','ミディアム（既存素材）'],['medium_straight','ストレート寄りミディアム'],['medium_wave','ゆるいミディアムウェーブ'],['wave','編み込みミディアムウェーブ'],['long','基本のロング'],['long_straight','ストレートロング'],['long_halfup','ロングウェーブ・ハーフアップ']],
    outfitStyle:[['original','基本の衣装'],['layered','花刺繍の和洋レイヤード'],['modern','和洋ジャケット'],['coat','長丈の装い']],
    ornament:[['none','なし'],['flower','花飾り'],['cord','組紐'],['feather','羽根'],['pin','金の葉っぱ'],['pearl','パールのヘアピン'],['ear','耳飾り（候補）']]
  };
  Object.entries(colors).forEach(([key,values])=>options[key]=values.map(([id,label])=>[id,label]));
  const defaults={eyeShape:'round',irisColor:'brown',eyebrow:'original',hairStyle:'original',makeHairColor:'brown',outfitStyle:'original',garmentColor:'original',ornament:'none'};
  const fields=Object.keys(defaults);
  const hairLengths={original:'short',short_sidebraid:'short',bob_braid:'short',medium:'medium',medium_straight:'medium',medium_wave:'medium',wave:'medium',long:'long',long_straight:'long',long_halfup:'long'};
  // Map iris luminance to explicit pigment colors rather than rotating the source brown hue.
  const irisPalette={brown:[90,65,52],amber:[184,136,53],jade:[95,139,100],blue:[120,145,180],violet:[150,113,182],gray:[135,135,135]};
  function irisFilter(id){
    if(!document.getElementById('kyara-iris-filters')){
      const ns='http://www.w3.org/2000/svg';
      const svg=document.createElementNS(ns,'svg');svg.id='kyara-iris-filters';svg.setAttribute('width','0');svg.setAttribute('height','0');svg.setAttribute('aria-hidden','true');svg.style.position='absolute';
      const defs=document.createElementNS(ns,'defs');svg.append(defs);
      Object.entries(irisPalette).forEach(([color,rgb])=>{
        const filter=document.createElementNS(ns,'filter');filter.id=`kyara-iris-${color}`;filter.setAttribute('color-interpolation-filters','sRGB');
        const matrix=document.createElementNS(ns,'feColorMatrix');matrix.setAttribute('type','matrix');
        matrix.setAttribute('values',[...rgb.flatMap(channel=>[.2126*channel/115,.7152*channel/115,.0722*channel/115,0,0]),0,0,0,1,0].join(' '));
        filter.append(matrix);defs.append(filter);
      });document.body.append(svg);
    }
    return `url("#kyara-iris-${id}")`;
  }
  const steps=[['style','基本スタイル'],['type','キャラクタータイプ'],['eyeShape','目の形'],['irisColor','瞳の色'],['eyebrow','眉毛'],['hairStyle','髪型'],['makeHairColor','髪色'],['outfitStyle','衣装'],['garmentColor','衣装の色'],['ornament','アクセサリー'],['review','完成確認']];
  function supported(key,id,draft){
    if(key==='style'||key==='type')return true;
    if(key==='garmentColor'&&draft.outfitStyle==='coat')return id==='original';
    if(draft.avatarType==='cute_a'&&key==='eyeShape'&&['droop','almond'].includes(id))return true;
    if(draft.avatarType==='cute_a'&&key==='irisColor')return true;
    if(draft.avatarType==='cute_a'&&key==='eyebrow'&&['arch','flat'].includes(id))return true;
    if(draft.avatarType==='cute_a'&&key==='hairStyle'&&['short_sidebraid','medium_straight','long_straight'].includes(id))return true;
    if(draft.avatarType==='cute_a'&&key==='outfitStyle'&&['modern','layered','coat'].includes(id))return true;
    if(draft.avatarType==='cute_a'&&key==='ornament'&&['pin','cord','feather'].includes(id))return true;
    if(draft.avatarType==='cute_b'&&key==='ornament'&&['cord','pearl'].includes(id))return true;
    if(draft.avatarType==='cute_b'&&key==='outfitStyle'&&id==='coat')return true;
    if(draft.avatarType==='cute_b'&&key==='hairStyle'&&['long','long_straight'].includes(id))return true;
    if(key==='makeHairColor')return true;
    if(colors[key])return draft.avatarType==='cute_b'||id===defaults[key];
    if(draft.avatarType==='cute_b'&&((key==='eyeShape'&&id==='almond')||(key==='eyebrow'&&id==='flat')||(key==='hairStyle'&&id==='wave')||(key==='outfitStyle'&&id==='layered')))return true;
    if(draft.avatarType==='cute_b'&&({eyeShape:'droop',eyebrow:'arch',hairStyle:'medium',outfitStyle:'modern',ornament:'flower'})[key]===id)return true;
    return id===defaults[key];
  }
  function part(name){
    const image=document.createElement('img');image.src=`../assets/avatars/parts/cute_b_${name}.png`;
    if(name.startsWith('body_')){
      const mask=`url("${KyaraHairMasks.body}")`;
      image.style.maskImage=mask;image.style.webkitMaskImage=mask;image.style.maskSize='100% 100%';image.style.webkitMaskSize='100% 100%';
    }
    image.alt='';image.width=1024;image.height=1536;return image;
  }
  function bluePart(name){
    const image=document.createElement('img');image.src=`../assets/avatars/parts/cute_b_01_${name}.png`;
    image.alt='';image.width=1024;image.height=1536;return image;
  }
  function coatPart(){
    const image=document.createElement('img');image.src='../assets/avatars/studies/cute_b_long_coat_trial.png';image.alt='';image.width=1024;image.height=1536;
    image.style.clipPath='polygon(40% 35.5%,60% 35.5%,60% 39.5%,100% 39.5%,100% 100%,0 100%,0 39.5%,40% 39.5%)';image.dataset.outfitStyle='coat';return image;
  }
  function makeArt(draft,pose='base',reaction='base'){
    // Blue parts are static MAKE materials; never replace a customized look with a legacy pose.
    if(pose!=='base'&&(draft.hairStyle==='wave'||draft.outfitStyle==='layered'))return null;
    if(pose!=='base'&&draft.outfitStyle!=='original')return null;
    const art=document.createElement('div');art.className='avatar-art';
    art.dataset.body=pose==='base'?`body_${draft.outfitStyle==='modern'?'modern':'original'}`:'body_hold_original';
    const braided=draft.hairStyle==='wave';
    art.dataset.head=braided?'braided':draft.hairStyle;
    if(['long','long_straight'].includes(draft.hairStyle)){
      const image=document.createElement('img');image.src=`../assets/avatars/parts/cute_b_long_${draft.hairStyle==='long'?'basic':'straight'}_base.png`;image.alt='';image.width=1024;image.height=1536;art.append(image);
    }else art.append(braided?bluePart('head_braided'):part(`head_${draft.hairStyle==='medium'?'medium':'original'}`));
    art.append(draft.outfitStyle==='coat'?coatPart():draft.outfitStyle==='layered'?bluePart('body_layered'):part(art.dataset.body));
    if(draft.eyeShape==='droop'||draft.eyeShape==='almond'){
      if(draft.eyeShape==='almond'){
        const eye=document.createElement('img');eye.src='../assets/avatars/studies/cute_b_cool_open_preview.png';eye.alt='';eye.width=1024;eye.height=1536;eye.dataset.eyeShape='almond';
        const eyeMask=`data:image/svg+xml,${encodeURIComponent('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1536"><defs><radialGradient id="g"><stop offset="75%" stop-color="white"/><stop offset="100%" stop-color="white" stop-opacity="0"/></radialGradient></defs><ellipse cx="440" cy="418" rx="95" ry="65" fill="url(#g)"/><ellipse cx="596" cy="418" rx="95" ry="65" fill="url(#g)"/></svg>')}`;
        const mask=`url("${eyeMask}")`;eye.style.maskImage=mask;eye.style.webkitMaskImage=mask;eye.style.maskSize='100% 100%';eye.style.webkitMaskSize='100% 100%';art.append(eye);
      }else art.append(part('eyes_droop'));
    }else if(braided)art.append(bluePart('eyes_round'));
    if(draft.eyebrow==='arch')art.append(bluePart(`brows_arch_${braided?'wave':draft.hairStyle==='medium'?'medium':'original'}`));
    if(draft.eyebrow==='flat')art.append(bluePart(`brows_flat_${braided?'wave':draft.hairStyle==='medium'?'medium':'original'}`));
    if(braided&&draft.eyebrow==='original')art.append(bluePart('brows_original'));
    if(reaction==='smile'||reaction==='enjoy'){
      const mouth=document.createElement('img');mouth.alt='';mouth.width=1024;mouth.height=1536;mouth.src=`../assets/avatars/base/cute_b_${reaction==='smile'?'mouth_smile':'mouth_soft_smile'}.png`;art.append(mouth);
    }
    if(reaction==='enjoy'){
      const eyes=document.createElement('img');eyes.alt='';eyes.width=1024;eyes.height=1536;eyes.src='../assets/avatars/base/cute_b_eyes_closed.png';art.append(eyes);
    }
    return art;
  }
  function addOrnament(frame,draft){
    if(draft.avatarType==='cute_b'&&draft.ornament==='flower')frame.append(draft.hairStyle==='wave'?bluePart('ornament_botanical'):part('ornament_flower'));
    if(draft.avatarType==='cute_b'&&['cord','pearl'].includes(draft.ornament)){
      const image=document.createElement('img');image.src=`../assets/avatars/parts/cute_b_ornament_${draft.ornament}.png`;image.alt='';image.className=`cute-b-${draft.ornament}-ornament`;frame.append(image);
    }
    if(draft.avatarType==='cute_a'&&['pin','cord','feather'].includes(draft.ornament)){
      const file={pin:'gold_leaf',cord:'cord',feather:'feather'}[draft.ornament];
      const image=document.createElement('img');image.src=`../assets/avatars/parts/cute_a_ornament_${file}.png`;image.alt='';image.className=draft.ornament==='pin'?'gold-leaf-ornament':`${draft.ornament}-ornament`;frame.append(image);
    }
  }
  function addCuteAIris(frame,draft){
    if(draft.avatarType!=='cute_a'||draft.irisColor==='brown')return;
    const layer=document.createElement('div');layer.className='avatar-art avatar-tint';layer.dataset.colorLayer='irisColor';
    frame.querySelectorAll(':scope > img').forEach(image=>layer.append(image.cloneNode(true)));
    const mask=`url("${KyaraCuteAEyeMasks[draft.eyeShape]}")`;
    layer.style.maskImage=mask;layer.style.webkitMaskImage=mask;layer.style.maskSize='100% 100%';layer.style.webkitMaskSize='100% 100%';layer.style.filter=irisFilter(draft.irisColor);frame.append(layer);
  }
  function addBaseHairColor(frame,draft,image,mask){
    const option=colors.makeHairColor.find(([id])=>id===draft.makeHairColor);
    if(!option||option[2]==='none')return;
    const layer=document.createElement('div');layer.className='avatar-art avatar-tint';layer.dataset.colorLayer='makeHairColor';
    layer.append(image.cloneNode(true));layer.style.maskImage=mask;layer.style.webkitMaskImage=mask;
    layer.style.maskSize='100% 100%';layer.style.webkitMaskSize='100% 100%';layer.style.filter=option[2];frame.append(layer);
  }
  // Hair masks trace the source's actual fringe and preserve face, ears and collar.
  function addColorLayers(frame,draft,art){
    if(draft.avatarType!=='cute_b')return;
    Object.entries(colors).forEach(([key,values])=>{
      const option=values.find(([id])=>id===draft[key]);
      const braided=draft.hairStyle==='wave',layered=draft.outfitStyle==='layered';
      const native=(key==='makeHairColor'&&braided&&draft[key]==='iceblue')||(key==='garmentColor'&&layered&&['original','indigo'].includes(draft[key]));
      if(!option||native)return;
      let filter=option[2];
      if(key==='irisColor'&&filter==='iris')filter=irisFilter(draft[key]);
      if(key==='garmentColor'&&layered){
        filter={sage:'hue-rotate(-105deg) saturate(.48) brightness(1.2)',rose:'hue-rotate(95deg) saturate(.55) brightness(1.15)',charcoal:'grayscale(1) brightness(.8)',sand:'sepia(.85) saturate(.65) brightness(1.25)'}[draft[key]]||filter;
      }
      if(key==='makeHairColor'&&braided){filter={brown:'grayscale(1) sepia(.65) saturate(1.5) brightness(.67)',sage:'grayscale(1) sepia(.35) saturate(1.05) hue-rotate(65deg) brightness(1) contrast(.87)',charcoal:'grayscale(1) brightness(.7) contrast(.9)',flax:'grayscale(1) sepia(.4) brightness(.96)',auburn:'grayscale(1) sepia(.65) hue-rotate(-20deg) saturate(1.2) brightness(.87)',pink:'grayscale(1) sepia(.32) saturate(1.15) hue-rotate(300deg) brightness(1.04) contrast(.82)',lavender:'grayscale(1) sepia(.42) saturate(1.55) hue-rotate(220deg) brightness(1.02) contrast(.85)'}[draft[key]]||filter;}
      if(key==='makeHairColor'&&braided&&draft[key]==='brown')filter=irisFilter('brown');
      if(filter==='none')return;
      const layer=art.cloneNode(true);
      layer.className='avatar-art avatar-tint';layer.dataset.colorLayer=key;
      if(key==='irisColor'){
        const style=braided?'wave':draft.hairStyle==='medium'?'medium':'original';
        const coolIris=`data:image/svg+xml,${encodeURIComponent('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1536"><ellipse cx="440" cy="415" rx="30" ry="30" fill="white"/><ellipse cx="596" cy="415" rx="30" ry="30" fill="white"/></svg>')}`;
        const mask=`url("${draft.eyeShape==='almond'?coolIris:KyaraEyeMasks[style][draft.eyeShape]}")`;
        layer.style.maskImage=mask;layer.style.webkitMaskImage=mask;
        layer.style.maskSize='100% 100%';layer.style.webkitMaskSize='100% 100%';
      }else if(key==='garmentColor'){
        const body=art.querySelector('img[src*="body_"],img[data-outfit-style="coat"]');
        if(!body)return;
        layer.replaceChildren(body.cloneNode(true));
        const skirtMask=`data:image/svg+xml,${encodeURIComponent('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1536"><mask id="m"><path d="M420 751 L606 751 L795 1098 Q780 1140 707 1156 Q656 1182 605 1183 Q510 1190 417 1183 Q366 1178 317 1156 Q250 1140 225 1098 Z" fill="white"/><path d="M520 750 L650 750 L710 1035 L620 1070 L570 854 L542 847 Z" fill="black"/></mask><rect width="1024" height="1536" fill="white" mask="url(#m)"/></svg>')}`;
        const mask=`url("${layered?KyaraBlueMasks.cloth:draft.outfitStyle==='original'?skirtMask:KyaraMakeMasks.modern}")`;
        layer.style.maskImage=mask;layer.style.webkitMaskImage=mask;layer.style.maskSize='100% 100%';layer.style.webkitMaskSize='100% 100%';
      }else{
        const mask=braided?`url("${KyaraBlueMasks.hair}")`:draft.hairStyle==='medium'?`${hairSampleMask('cute_b',draft.hairStyle)}, url("${KyaraHairMasks.medium}")`:hairSampleMask('cute_b',draft.hairStyle);
        layer.style.maskImage=mask;layer.style.webkitMaskImage=mask;layer.style.maskSize='100% 100%';layer.style.webkitMaskSize='100% 100%';
      }
      layer.style.filter=filter;frame.append(layer);
      if(key==='makeHairColor'&&['long','long_straight'].includes(draft.hairStyle)){
        const cover=document.createElement('div');cover.className='avatar-art avatar-body-cover';
        cover.append(draft.outfitStyle==='coat'?coatPart():layered?bluePart('body_layered'):part(art.dataset.body));frame.append(cover);
      }
    });
  }
  return {options,defaults,fields,steps,supported,makeArt,addOrnament,addColorLayers,addCuteAIris,addBaseHairColor,hairLengths,sampleHairBrownFilter:()=>irisFilter('brown')};
})();

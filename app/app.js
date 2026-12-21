/* KYARA: 外部通信・依存ライブラリのない、ブラウザ内だけのデモ。 */
'use strict';
const STORAGE_KEY = 'kyara-demo-v1';
const choices = {
  ...KyaraMake.options,
  avatarStatus: [['draft','未完成'],['created','完成']],
  avatarType: [['cute_a','CUTE A'],['cute_b','CUTE B'],['anime_a','ANIME A'],['anime_b','ANIME B']],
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
  bottle: [['basic','ベーシック'],['heart','ハート'],['star','星'],['leaf','リーフ']]
};
const labels = {hair:'髪型',hairColor:'髪の色',skin:'肌の色',face:'表情',outfit:'衣装の色',accessory:'アクセサリー',wall:'壁の色',furniture:'家具の色',decor:'小物',bottle:'ボトル'};
Object.assign(labels,{avatarType:'キャラクタータイプ',expression:'表情',pose:'ポーズ'});
const scents=Object.fromEntries(KyaraFragrance.recipes.map(recipe=>[recipe.id,recipe]));
const notes=KyaraFragrance.notes;
const defaults = {...KyaraMake.defaults,avatarStatus:'draft',avatarType:'cute_a',expression:'base',pose:'base',hair:'bob',hairColor:'brown',skin:'peach',face:'calm',outfit:'sage',accessory:'none',wall:'linen',furniture:'olive',decor:'plant',bottle:'basic',scent:null,notes:[],gift:false};
let state = {...defaults,notes:[]};
let sampleRoom = false;
let previewMode = 'full';
let reviewSilhouette = false;
let bookingDraft = null;
let makeDraft;
let makeStep=0;
let makeBuiltStep=-1;
let hairBrowseLength=null;
let makeDraftsByType={};
const appearanceFields=['avatarType',...KyaraMake.fields];
const $ = (selector) => document.querySelector(selector);
const all = (selector) => [...document.querySelectorAll(selector)];
function initCatalog(){
  const list=$('#make-catalog-list');
  KyaraCatalog.forEach(item=>{
    if(!/^\d{2}$/.test(item.id)||!/^kyara_[a-z0-9_]+\.png$/.test(item.file))return;
    const card=document.createElement('article');card.className='catalog-card';
    const title=document.createElement('h3');title.textContent=`${item.style} / ${item.type}　${item.id}`;
    const hint=document.createElement('p');hint.className='catalog-hint';hint.textContent=`ヒント：${item.hairColor}の髪 × ${item.outfitColor}の衣装`;
    const details=document.createElement('details');const summary=document.createElement('summary');summary.textContent='完成例と詳しいイメージを見る';details.append(summary);
    const image=document.createElement('img');image.alt=`${item.style} ${item.type} の完成例 ${item.id}`;image.loading='lazy';image.width=1024;image.height=1536;
    details.addEventListener('toggle',()=>{if(details.open&&!image.isConnected){image.src=`../assets/avatars/designs/${item.file}`;details.insertBefore(image,description);}});
    const description=document.createElement('p');description.className='fine';description.textContent=`髪：${item.hair}／目：${item.eyes}・${item.iris}／眉：${item.eyebrows}／衣装：${item.outfit}／飾り：${item.accessory}`;details.append(description);
    const availability=document.createElement('p');availability.className='catalog-availability';availability.textContent=item.id==='01'?'この子の組み合わせは「青髪の子の作り方」で確認できます。':'この完成例を選択画面で再現する機能は準備中です。';details.append(availability);
    card.append(title,hint,details);list.append(card);
  });
}
initCatalog();
function validateState(data) {
  const safe = {...defaults,notes:[]};
  if (!data || typeof data !== 'object' || Array.isArray(data)) return safe;
  Object.keys(choices).forEach(key => {if (choices[key].some(([id]) => id === data[key])) safe[key] = data[key];});
  KyaraMake.fields.forEach(key=>{if(!KyaraMake.supported(key,safe[key],safe))safe[key]=KyaraMake.defaults[key];});
  const bound=Array.isArray(data.scentAvatar) && data.scentAvatar.length===appearanceFields.length && appearanceFields.every((key,index)=>safe[key]===data.scentAvatar[index]);
  if(safe.avatarStatus==='created' && data.scentModel===KyaraFragrance.version && bound && Object.hasOwn(scents,data.scent))safe.scent=data.scent;
  if (Array.isArray(data.notes)) safe.notes = [...new Set(data.notes.filter(id => notes.some(note => note[0] === id)))].slice(0,4);
  safe.gift = data.gift === true || data.gift === 'shown';
  return safe;
}
try {
  const stored=JSON.parse(localStorage.getItem(STORAGE_KEY));state=validateState(stored);
  if(stored && state.avatarStatus!=='created')$('#save-status').textContent='以前の外見・部屋の選択は保持しています。MAKEの完成確認で保存すると、この子から香りを提案できます。';
}
catch {$('#save-status').textContent = '保存データを読み込めませんでした。この画面では初期状態で体験できます。';}
makeDraft={...state};
function save() {
  const stored={...Object.fromEntries(Object.keys(choices).map(key=>[key,state[key]])),notes:state.notes,gift:state.gift?'shown':'hidden'};
  if(state.scent){stored.scent=state.scent;stored.scentModel=KyaraFragrance.version;stored.scentAvatar=appearanceFields.map(key=>state[key]);}
  try {localStorage.setItem(STORAGE_KEY,JSON.stringify(stored));$('#save-status').textContent='選択をこのブラウザに保存しました。';}
  catch {$('#save-status').textContent='ブラウザへの保存が利用できません。この画面内の体験は続けられます。';}
}
function choiceGroup(key,container) {
  const group=document.createElement('fieldset');
  const legend=document.createElement('legend');legend.textContent=labels[key];group.append(legend);
  const row=document.createElement('div');row.className='choices';
  choices[key].forEach(([id,label]) => {
    const button=document.createElement('button');button.type='button';button.className='choice';button.textContent=label;button.dataset.key=key;button.dataset.value=id;
    if(key==='avatarType'){
      row.classList.add('character-choices');
      const image=document.createElement('img');image.src=`../assets/avatars/base/${id}_base.png`;image.alt='';image.width=1024;image.height=1536;image.loading='lazy';button.prepend(image);
    }
    button.addEventListener('click',()=>{state[key]=id;sampleRoom=false;save();render();});row.append(button);
  });group.append(row);container.append(group);
}
function makeOptions(key){
  if(key==='style')return [['cute','CUTE / 3頭身'],['anime','ANIME / 7頭身']];
  if(key==='type')return [['a','Type A'],['b','Type B']];
  return KyaraMake.options[key]||[];
}
function makeValue(key){
  if(key==='style')return makeDraft.avatarType.split('_')[0];
  if(key==='type')return makeDraft.avatarType.split('_')[1];
  return makeDraft[key];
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
    sample.setAttribute('role','img');sample.setAttribute('aria-label',showEyes?'選択中の目の形・瞳の色・眉のプレビュー':showHair?'選択中の髪型と髪色・飾りのプレビュー':'選択中の衣装と衣装色のプレビュー');
    const frame=$('#character-preview .avatar-stack').cloneNode(true);frame.setAttribute('aria-hidden','true');
    if(showHair&&makeDraft.avatarType==='cute_b'){
      const mask=makeDraft.hairStyle==='wave'?KyaraBlueMasks.hair:KyaraHairMasks[makeDraft.hairStyle==='medium'?'medium':'original'];
      const base=frame.querySelector('.avatar-art:not(.avatar-tint)');
      base.style.maskImage=`url("${mask}")`;base.style.webkitMaskImage=`url("${mask}")`;
      base.style.maskSize='100% 100%';base.style.webkitMaskSize='100% 100%';
      frame.querySelectorAll('.avatar-tint:not([data-color-layer="makeHairColor"])').forEach(layer=>layer.remove());
    }
    if(showHair){
      const silhouette=$('#character-preview .avatar-stack').cloneNode(true);silhouette.classList.add('hair-silhouette');silhouette.setAttribute('aria-hidden','true');sample.append(silhouette);
    }
    sample.append(frame);
    $('#make-controls').before(sample);
  }
  if(key==='review'){
    const control=document.createElement('div');control.id='review-display-control';control.className='review-display-control';
    const caption=document.createElement('span');caption.textContent='完成プレビュー';control.append(caption);
    [['color','カラー'],['silhouette','シルエット']].forEach(([id,name])=>{
      const button=document.createElement('button');button.type='button';button.className='choice';button.textContent=name;button.dataset.reviewDisplay=id;
      button.setAttribute('aria-pressed',String(reviewSilhouette===(id==='silhouette')));
      button.addEventListener('click',()=>{reviewSilhouette=id==='silhouette';renderPreview();control.querySelectorAll('[data-review-display]').forEach(item=>item.setAttribute('aria-pressed',String(reviewSilhouette===(item.dataset.reviewDisplay==='silhouette'))));});control.append(button);
    });
    $('#make-controls').before(control);
  }
  $('#make-step-title').textContent=label;
  $('#make-progress').value=makeStep+1;
  $('#make-progress-text').textContent=`${makeStep+1} / ${KyaraMake.steps.length}　${label}`;
  $('#make-back').disabled=makeStep===0;
  $('#make-next').hidden=key==='review';
  $('#make-next').disabled=key==='hairStyle'&&hairBrowseLength!==KyaraMake.hairLengths[makeDraft.hairStyle];
  $('#make-finish').hidden=key!=='review';
  $('#make-options-note').textContent=key==='review'?'選んだ外見を保存して、マイルームと香りの提案へ進みます。':(key==='style'||key==='type'?'青髪の子を作るときは、CUTE・Type Bを選んでください。':(makeDraft.avatarType==='cute_b'?'採用した青髪の子の髪型・衣装・花飾りを組み合わせられます。「青髪の子の作り方」で選択内容を確認できます。素材検証待ちの候補は、まだ選べません。':'素材検証待ちの候補は、まだ選べません。'));
  if(key==='hairStyle')$('#make-options-note').textContent=hairBrowseLength!==KyaraMake.hairLengths[makeDraft.hairStyle]?'この長さの髪型を選ぶか、現在選択中の長さへ戻ってください。素材検証待ちの候補はまだ選べません。見本は現在選択中の髪型です。':'髪型のサンプルは長さの目安です。完成したアバターの髪型は、組み合わせによって異なります。素材検証待ちの候補は、まだ選べません。';
  if(makeBuiltStep!==makeStep){
    makeBuiltStep=makeStep;const container=$('#make-controls');container.replaceChildren();
    if(key==='review'){
      const list=document.createElement('dl');list.className='make-review';
      KyaraMake.steps.filter(([id])=>id!=='review').forEach(([id,title])=>{
        const term=document.createElement('dt');term.textContent=title;
        const detail=document.createElement('dd');detail.textContent=makeOptions(id).find(([value])=>value===makeValue(id))?.[1]||'基本';
        const edit=document.createElement('button');edit.type='button';edit.className='reset';edit.textContent='変更';edit.setAttribute('aria-label',`${title}を変更`);edit.addEventListener('click',()=>goMakeStep(KyaraMake.steps.findIndex(([value])=>value===id)));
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
      makeOptions(key).forEach(([id,name])=>{
        const button=document.createElement('button');button.type='button';button.className='choice';button.dataset.makeKey=key;button.dataset.makeValue=id;button.textContent=name;
        if(key==='style'||key==='type'){
          const image=document.createElement('img');image.alt='';image.width=1024;image.height=1536;image.src=`../assets/avatars/base/${key==='style'?id:makeValue('style')}_${key==='type'?id:makeValue('type')}_base.png`;button.prepend(image);
        }
        if(key==='style'||key==='type'){
          button.setAttribute('aria-label',name);
          button.lastChild.remove();
        }
        button.disabled=!KyaraMake.supported(key,id,makeDraft);
        if(button.disabled){const status=document.createElement('span');status.className='fine';status.dataset.availability='pending';status.textContent='素材検証待ち';button.append(status);}
        button.addEventListener('click',()=>{
          if(!KyaraMake.supported(key,id,makeDraft))return;
          if(key==='style'||key==='type'){
            const nextType=key==='style'?`${id}_${makeValue('type')}`:`${makeValue('style')}_${id}`;
            makeDraftsByType[makeDraft.avatarType]=Object.fromEntries(KyaraMake.fields.map(field=>[field,makeDraft[field]]));
            makeDraft={...makeDraft,...KyaraMake.defaults,...makeDraftsByType[nextType],avatarType:nextType};
          }else makeDraft[key]=id;
          $('#make-complete').hidden=true;render();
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
    const enabled=KyaraMake.supported(button.dataset.makeKey,button.dataset.makeValue,makeDraft);
    button.disabled=!enabled;
    const status=button.querySelector('[data-availability]');
    if(enabled)status?.remove();
    else if(!status){const pending=document.createElement('span');pending.className='fine';pending.dataset.availability='pending';pending.textContent='素材検証待ち';button.append(pending);}
    button.setAttribute('aria-pressed',String(makeValue(button.dataset.makeKey)===button.dataset.makeValue));
    if(button.dataset.makeKey==='hairStyle')button.hidden=KyaraMake.hairLengths[button.dataset.makeValue]!==hairBrowseLength;
  });
  all('[data-hair-length]').forEach(button=>button.setAttribute('aria-pressed',String(button.dataset.hairLength===hairBrowseLength)));
}
function goMakeStep(index){
  makeStep=Math.max(0,Math.min(KyaraMake.steps.length-1,index));
  if(KyaraMake.steps[makeStep][0]==='hairStyle')hairBrowseLength=KyaraMake.hairLengths[makeDraft.hairStyle];
  previewMode=['eyeShape','irisColor','eyebrow'].includes(KyaraMake.steps[makeStep][0])?'face':'full';
  $('#make-scroll').scrollTop=0;
  render();$('#make-step-title').focus({preventScroll:true});
}
$('#make-back').addEventListener('click',()=>goMakeStep(makeStep-1));
$('#make-next').addEventListener('click',()=>goMakeStep(makeStep+1));
$('#make-finish').addEventListener('click',()=>{
  const appearanceChanged=appearanceFields.some(key=>state[key]!==makeDraft[key]);
  if(appearanceChanged){state.scent=null;bookingStart();}
  appearanceFields.forEach(key=>state[key]=makeDraft[key]);
  state.avatarStatus='created';
  state.expression='base';state.pose='base';sampleRoom=false;save();render();
  $('#make-complete p').textContent=appearanceChanged?'外見を保存しました。以前の香り候補は解除し、この外見から新しい候補を提案します。店頭で試したい香料の選択は保持しています。':'外見を保存しました。マイルームから、この子に似合う香りを見つけましょう。';
  $('#make-complete').hidden=false;$('#make-complete').focus();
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
  const silhouette=KyaraMake.steps[makeStep][0]==='review'?reviewSilhouette:!['style','type'].includes(KyaraMake.steps[makeStep][0]);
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
  image.width=1024;image.height=1536;image.alt='';
  const type=choices.avatarType.find(([id])=>id===safe.avatarType)[1];
  frame.setAttribute('role','img');
  frame.setAttribute('aria-label',`${type}・基本表情・基本ポーズ`);
  const blueDesign={avatarType:'cute_b',eyeShape:'almond',irisColor:'blue',eyebrow:'arch',hairStyle:'wave',makeHairColor:'iceblue',outfitStyle:'layered',garmentColor:'indigo',ornament:'flower'};
  const inMake=!!container.closest('[data-view="make"]');
  const showApproved=(!inMake||KyaraMake.steps[makeStep][0]==='review')&&Object.entries(blueDesign).every(([key,value])=>safe[key]===value);
  if(showApproved){
    image.src='../assets/avatars/designs/kyara_01_cute_b_iceblue.png';image.dataset.approvedDesign='01';frame.append(image);
  }else if(safe.avatarType==='cute_b'){
    const art=KyaraMake.makeArt(safe);frame.append(art);
    KyaraMake.addColorLayers(frame,safe,art);KyaraMake.addOrnament(frame,safe);
  }else{
    frame.append(image);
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
    KyaraMake.addCuteAIris(frame,safe);
  }
  container.replaceChildren(frame);
}
function render() {
  all('[data-avatar]').forEach(el=>renderAvatar(el,el.closest('[data-view="make"]')?makeDraft:state));
  renderPreview();
  renderMake();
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
  $('#workshop-memo').textContent=memo();
  $('#notes-count').textContent=`香料候補 ${state.notes.length} / 4 選択中`;
  all('[data-note]').forEach(el=>el.setAttribute('aria-pressed',String(state.notes.includes(el.dataset.note))));
  renderFragrance();
}
function textElement(tag,text,className){const element=document.createElement(tag);element.textContent=text;if(className)element.className=className;return element;}
function renderFragrance(){
  const created=state.avatarStatus==='created';
  $('#diagnosis-empty').hidden=created;$('#diagnosis-experience').hidden=!created;$('#scent-note-section').hidden=!created;
  $('#scent-continue').hidden=!state.scent;
  const list=$('#fragrance-candidates');list.replaceChildren();
  $('#diagnosis-result').hidden=!state.scent;
  $('#diagnosis-result').textContent=state.scent?`保存した候補：${scents[state.scent].name}。下の香料欄で、店頭で試したいものを選び直せます。`:'';
  if(!created)return;
  KyaraFragrance.recommend(state).forEach(({recipe,evidence,score},index)=>{
    const card=document.createElement('article');card.className='fragrance-card';card.style.setProperty('--scent-color',recipe.color);card.dataset.recipe=recipe.id;
    card.append(textElement('p',index===0?'この子への第一候補':'別の雰囲気も楽しむ','eyebrow'),textElement('h2',recipe.name),textElement('p',recipe.description));
    const reason=evidence.slice(0,2).map(item=>`「${item.label}」`).join('と');
    card.append(textElement('p',score>0?`選んだ${reason}の見た目の印象から、この組み合わせを提案します。`:'別の雰囲気を試すための候補です。アバターとの対応による加点はありません。','fragrance-reason'));
    const pyramid=document.createElement('dl');pyramid.className='note-pyramid';
    for(const group of ['トップ','ミドル','ラスト']){
      pyramid.append(textElement('dt',group),textElement('dd',recipe.notes.map(id=>notes.find(note=>note[0]===id)).filter(note=>note[2]===group).map(note=>note[1]).join('・')));
    }
    const selected=state.scent===recipe.id;
    const button=textElement('button',selected?'この候補を保存しています':'この候補を保存する','button'+(selected?' secondary':''));button.type='button';button.dataset.selectRecipe=recipe.id;button.setAttribute('aria-pressed',String(selected));
    button.addEventListener('click',()=>{state.scent=recipe.id;state.notes=[...recipe.notes];bookingStart();save();render();$('#diagnosis-result').focus({preventScroll:true});$('#diagnosis-result').scrollIntoView({block:'center'});});
    card.append(pyramid,button);list.append(card);
  });
}
notes.forEach(([id,name,description])=>{const button=document.createElement('button');button.type='button';button.className='choice';button.dataset.note=id;button.textContent=name;const sub=document.createElement('span');sub.textContent=description;button.append(sub);button.addEventListener('click',()=>{if(state.notes.includes(id))state.notes=state.notes.filter(n=>n!==id);else if(state.notes.length<4)state.notes.push(id);else{$('#notes-count').textContent='選べる候補は4つまでです。選択中の香料をもう一度押して外してください。';return;}save();render();});$('#scent-options').append(button);});
$('#visit-demo').addEventListener('click',()=>{sampleRoom=true;render();});
$('#return-room').addEventListener('click',()=>{sampleRoom=false;render();});
$('#bottle-demo').addEventListener('click',()=>{sampleRoom=false;state.gift=!state.gift;save();render();});
function localDate(date){return `${date.getFullYear()}-${String(date.getMonth()+1).padStart(2,'0')}-${String(date.getDate()).padStart(2,'0')}`;}
function dateLimits(){const now=new Date();const end=new Date(now);end.setDate(end.getDate()+90);$('#booking-date').min=localDate(now);$('#booking-date').max=localDate(end);}
function bookingStart(){bookingDraft=null;$('#booking-form').hidden=false;$('#booking-review').hidden=true;$('#booking-complete').hidden=true;}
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
$('#confirm-reset').addEventListener('click',()=>{state={...defaults,notes:[]};makeDraft={...state};makeStep=0;makeBuiltStep=-1;$('#make-complete').hidden=true;sampleRoom=false;try{localStorage.removeItem(STORAGE_KEY);$('#save-status').textContent='保存データを初期化しました。';}catch{$('#save-status').textContent='画面内の選択を初期化しました。ブラウザ保存の削除は利用できません。';}$('#booking-form').reset();bookingStart();render();$('#reset-dialog').close();});
function route(focus=true){let name=location.hash.slice(1);if(!['home','make','room','diagnosis','workshop','booking'].includes(name))name='home';all('[data-view]').forEach(view=>view.hidden=view.dataset.view!==name);all('.nav a').forEach(a=>{if(a.hash===`#${name}`)a.setAttribute('aria-current','page');else a.removeAttribute('aria-current');});document.title=`${({home:'あなただけの存在に、唯一の香りを。',make:'KYARA MAKE',room:'KYARA ROOM',diagnosis:'香り診断',workshop:'香りづくり',booking:'デモ予約'})[name]}｜KYARA`;if(name==='booking'){dateLimits();bookingStart();}if(focus){$('#main').focus({preventScroll:true});window.scrollTo(0,0);}render();}
window.addEventListener('hashchange',()=>route());
dateLimits();route(false);

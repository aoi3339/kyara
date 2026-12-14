/* KYARA: 外部通信・依存ライブラリのない、ブラウザ内だけのデモ。 */
'use strict';
const STORAGE_KEY = 'kyara-demo-v1';
const choices = {
  ...KyaraMake.options,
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
const scents = {
  floral:{name:'フローラル',description:'花のように華やかで、優雅なイメージ。',color:'#e1c5ce'},
  citrus:{name:'シトラス',description:'明るく爽やかな、陽ざしのようなイメージ。',color:'#ddce8c'},
  woody:{name:'ウッディ',description:'木々を思わせる、穏やかで自然体のイメージ。',color:'#aab59a'},
  aqua:{name:'アクア',description:'澄んだ水のように、透明感と清涼感のあるイメージ。',color:'#aecbd0'},
  oriental:{name:'オリエンタル',description:'神秘的で、個性のあるイメージ。',color:'#b5a6bd'},
  gourmand:{name:'グルマン',description:'甘く温かい、心ほどけるイメージ。',color:'#cfb298'}
};
// 正式な店舗香料ではなく、画面の操作を試すための仮カタログ。
const notes = [
 ['rose','ローズ','華やかな花'],['jasmine','ジャスミン','豊かな花'],['lavender','ラベンダー','ハーバルな花'],['geranium','ゼラニウム','グリーンな花'],
 ['bergamot','ベルガモット','ほろ苦い柑橘'],['lemon','レモン','きりっとした柑橘'],['orange','オレンジ','明るい柑橘'],['grapefruit','グレープフルーツ','爽やかな柑橘'],
 ['cedar','シダーウッド','乾いた木'],['sandal','サンダルウッド','柔らかな木'],['hinoki','ヒノキ','すっきりした木'],['vetiver','ベチバー','土や根のイメージ'],
 ['marine','マリン','海のイメージ'],['green','グリーン','みずみずしい葉'],['tea','ティー','落ち着いたお茶'],['mint','ミント','清涼感のある葉'],
 ['amber','アンバー','温かなイメージ'],['spice','スパイス','刺激的なイメージ'],['vanilla','バニラ','柔らかな甘さ'],['cacao','カカオ','ほろ苦い甘さ']
];
const defaults = {...KyaraMake.defaults,avatarType:'cute_a',expression:'base',pose:'base',hair:'bob',hairColor:'brown',skin:'peach',face:'calm',outfit:'sage',accessory:'none',wall:'linen',furniture:'olive',decor:'plant',bottle:'basic',scent:null,notes:[],gift:false};
let state = {...defaults,notes:[]};
let sampleRoom = false;
let previewMode = 'full';
let bookingDraft = null;
let makeDraft;
let makeStep=0;
let makeBuiltStep=-1;
let makeDraftsByType={};
const appearanceFields=['avatarType',...KyaraMake.fields];
const $ = (selector) => document.querySelector(selector);
const all = (selector) => [...document.querySelectorAll(selector)];
function validateState(data) {
  const safe = {...defaults,notes:[]};
  if (!data || typeof data !== 'object' || Array.isArray(data)) return safe;
  Object.keys(choices).forEach(key => {if (choices[key].some(([id]) => id === data[key])) safe[key] = data[key];});
  KyaraMake.fields.forEach(key=>{if(!KyaraMake.supported(key,safe[key],safe))safe[key]=KyaraMake.defaults[key];});
  if (Object.hasOwn(scents,data.scent)) safe.scent = data.scent;
  if (Array.isArray(data.notes)) safe.notes = [...new Set(data.notes.filter(id => notes.some(note => note[0] === id)))].slice(0,4);
  safe.gift = data.gift === true || data.gift === 'shown';
  return safe;
}
try {state = validateState(JSON.parse(localStorage.getItem(STORAGE_KEY)));}
catch {$('#save-status').textContent = '保存データを読み込めませんでした。この画面では初期状態で体験できます。';}
makeDraft={...state};
function save() {
  const stored={...Object.fromEntries(Object.keys(choices).map(key=>[key,state[key]])),notes:state.notes,gift:state.gift?'shown':'hidden'};
  if(state.scent)stored.scent=state.scent;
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
      const image=document.createElement('img');image.src=`../assets/avatars/${id}_base.png`;image.alt='';image.width=1024;image.height=1536;image.loading='lazy';button.prepend(image);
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
  $('#make-step-title').textContent=label;
  $('#make-progress').value=makeStep+1;
  $('#make-progress-text').textContent=`${makeStep+1} / ${KyaraMake.steps.length}　${label}`;
  $('#make-back').disabled=makeStep===0;
  $('#make-next').hidden=key==='review';
  $('#make-finish').hidden=key!=='review';
  $('#make-options-note').textContent=key==='review'?'現在の選択を確認して保存します。未制作の選択肢は完成扱いにせず、今回の検証結果として記録します。':(key==='style'||key==='type'?'スタイルとタイプを分けて選びます。':`CUTE Bで合成方式を先行検証しています。素材が未制作の候補は表示したまま選択不可としています。機能の削除や完成版の仕様変更ではありません。`);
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
      const row=document.createElement('div');row.className='choices make-step-choices';
      makeOptions(key).forEach(([id,name])=>{
        const button=document.createElement('button');button.type='button';button.className='choice';button.dataset.makeKey=key;button.dataset.makeValue=id;button.textContent=name;
        if(key==='style'||key==='type'){
          const image=document.createElement('img');image.alt='';image.width=1024;image.height=1536;image.src=`../assets/avatars/${key==='style'?id:makeValue('style')}_${key==='type'?id:makeValue('type')}_base.png`;button.prepend(image);
        }
        button.disabled=!KyaraMake.supported(key,id,makeDraft);
        if(button.disabled){const status=document.createElement('span');status.className='fine';status.textContent='素材検証待ち';button.append(status);}
        button.addEventListener('click',()=>{
          if(!KyaraMake.supported(key,id,makeDraft))return;
          if(key==='style'||key==='type'){
            const nextType=key==='style'?`${id}_${makeValue('type')}`:`${makeValue('style')}_${id}`;
            makeDraftsByType[makeDraft.avatarType]=Object.fromEntries(KyaraMake.fields.map(field=>[field,makeDraft[field]]));
            makeDraft={...makeDraft,...KyaraMake.defaults,...makeDraftsByType[nextType],avatarType:nextType};
          }else makeDraft[key]=id;
          $('#make-complete').hidden=true;render();
        });row.append(button);
      });group.append(row);container.append(group);
    }
  }
  all('[data-make-key]').forEach(button=>button.setAttribute('aria-pressed',String(makeValue(button.dataset.makeKey)===button.dataset.makeValue)));
}
function goMakeStep(index){
  makeStep=Math.max(0,Math.min(KyaraMake.steps.length-1,index));
  render();$('#make-step-title').focus({preventScroll:true});
}
$('#make-back').addEventListener('click',()=>goMakeStep(makeStep-1));
$('#make-next').addEventListener('click',()=>goMakeStep(makeStep+1));
$('#make-finish').addEventListener('click',()=>{
  appearanceFields.forEach(key=>state[key]=makeDraft[key]);
  state.expression='base';state.pose='base';sampleRoom=false;save();render();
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
  preview.dataset.mode=previewMode;
  preview.dataset.type=makeDraft.avatarType.startsWith('cute_')?'cute':'anime';
  all('[data-preview-mode]').forEach(button=>button.setAttribute('aria-pressed',String(button.dataset.previewMode===previewMode)));
}
function memo() {
  const selected=notes.filter(n=>state.notes.includes(n[0])).map(n=>n[1]);
  return `香りのイメージ：${state.scent?scents[state.scent].name:'未診断'}。香料候補：${selected.length?selected.join('・'):'未選択'}。ボトル：${choices.bottle.find(x=>x[0]===state.bottle)[1]}。`;
}
// ファイル名は許可済みIDからのみ作成。表情PNGは全身画像に重ねる差分素材。
function renderAvatar(container, selection) {
  const safe=validateState(selection);
  const frame=document.createElement('div');frame.className='avatar avatar-stack';
  const image=document.createElement('img');
  image.src=`../assets/avatars/${safe.avatarType}_base.png`;
  image.width=1024;image.height=1536;image.alt='';
  const type=choices.avatarType.find(([id])=>id===safe.avatarType)[1];
  frame.setAttribute('role','img');
  frame.setAttribute('aria-label',`${type}・基本表情・基本ポーズ`);
  if(safe.avatarType==='cute_b'){
    const art=KyaraMake.makeArt(safe);frame.append(art);
    KyaraMake.addColorLayers(frame,safe,art);KyaraMake.addOrnament(frame,safe);
  }else frame.append(image);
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
  $('#room-scent').textContent=sampleRoom?'サンプルルームを表示中。あなたの部屋の保存内容は維持されます。':`香りのイメージ：${state.scent?scents[state.scent].name:'まだ選ばれていません'}`;
  $('#return-room').hidden=!sampleRoom;
  $('#bottle-demo').textContent=state.gift?'来店特典の演出をしまう':'来店特典の演出を試す';
  $('#workshop-memo').textContent=memo();
  $('#notes-count').textContent=`香料候補 ${state.notes.length} / 4 選択中`;
  all('[data-note]').forEach(el=>el.setAttribute('aria-pressed',String(state.notes.includes(el.dataset.note))));
  if(state.scent){$('#diagnosis-result').hidden=false;$('#diagnosis-result').replaceChildren();const p=document.createElement('p');p.className='eyebrow';p.textContent='YOUR SCENT IMAGE';const h=document.createElement('h2');h.textContent=scents[state.scent].name;const desc=document.createElement('p');desc.textContent=scents[state.scent].description+' 実際の香りは店頭で確かめる想定です。';$('#diagnosis-result').append(p,h,desc);}
  else $('#diagnosis-result').hidden=true;
}
const moods=['華やかで優雅','明るく軽やか','穏やかで自然体','透明感がある','神秘的で個性的','甘く温かい'];
const times=['花を飾る時間','街へ出かける時間','本を読む時間','水辺を歩く時間','創作をする時間','お茶を楽しむ時間'];
function radioOptions(container,name,labels){Object.keys(scents).forEach((key,i)=>{const label=document.createElement('label');const input=document.createElement('input');input.type='radio';input.name=name;input.value=key;input.required=true;label.append(input,document.createTextNode(labels[i]));container.append(label);});}
radioOptions($('#mood-options'),'mood',moods);radioOptions($('#time-options'),'time',times);
$('#diagnosis-form').addEventListener('submit',e=>{e.preventDefault();const data=new FormData(e.currentTarget);const answers=['scene','mood','time'].map(key=>data.get(key));const counts={};answers.forEach(id=>{counts[id]=(counts[id]||0)+1;});state.scent=answers.reduce((best,id)=>counts[id]>counts[best]?id:best,answers[0]);save();render();$('#diagnosis-result').scrollIntoView({block:'center'});});
$('#diagnosis-form').addEventListener('reset',()=>{state.scent=null;save();render();});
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
$('#confirm-reset').addEventListener('click',()=>{state={...defaults,notes:[]};makeDraft={...state};makeStep=0;makeBuiltStep=-1;$('#make-complete').hidden=true;sampleRoom=false;try{localStorage.removeItem(STORAGE_KEY);$('#save-status').textContent='保存データを初期化しました。';}catch{$('#save-status').textContent='画面内の選択を初期化しました。ブラウザ保存の削除は利用できません。';}$('#diagnosis-form').reset();$('#booking-form').reset();bookingStart();render();$('#reset-dialog').close();});
function route(focus=true){let name=location.hash.slice(1);if(!['home','make','room','diagnosis','workshop','booking'].includes(name))name='home';all('[data-view]').forEach(view=>view.hidden=view.dataset.view!==name);all('.nav a').forEach(a=>{if(a.hash===`#${name}`)a.setAttribute('aria-current','page');else a.removeAttribute('aria-current');});document.title=`${({home:'あなただけの存在に、唯一の香りを。',make:'KYARA MAKE',room:'KYARA ROOM',diagnosis:'香り診断',workshop:'香りづくり',booking:'デモ予約'})[name]}｜KYARA`;if(name==='booking'){dateLimits();bookingStart();}if(focus){$('#main').focus({preventScroll:true});window.scrollTo(0,0);}render();}
window.addEventListener('hashchange',()=>route());
dateLimits();route(false);

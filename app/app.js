/* KYARA: 外部通信・依存ライブラリのない、ブラウザ内だけのデモ。 */
'use strict';
const STORAGE_KEY = 'kyara-demo-v1';
const choices = {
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
const defaults = {hair:'bob',hairColor:'brown',skin:'peach',face:'calm',outfit:'sage',accessory:'none',wall:'linen',furniture:'olive',decor:'plant',bottle:'basic',scent:null,notes:[],gift:false};
let state = {...defaults,notes:[]};
let sampleRoom = false;
let bookingDraft = null;
const $ = (selector) => document.querySelector(selector);
const all = (selector) => [...document.querySelectorAll(selector)];
function validateState(data) {
  const safe = {...defaults,notes:[]};
  if (!data || typeof data !== 'object' || Array.isArray(data)) return safe;
  Object.keys(choices).forEach(key => {if (choices[key].some(([id]) => id === data[key])) safe[key] = data[key];});
  if (Object.hasOwn(scents,data.scent)) safe.scent = data.scent;
  if (Array.isArray(data.notes)) safe.notes = [...new Set(data.notes.filter(id => notes.some(note => note[0] === id)))].slice(0,4);
  safe.gift = data.gift === true;
  return safe;
}
try {state = validateState(JSON.parse(localStorage.getItem(STORAGE_KEY)));}
catch {$('#save-status').textContent = '保存データを読み込めませんでした。この画面では初期状態で体験できます。';}
function save() {
  try {localStorage.setItem(STORAGE_KEY,JSON.stringify(state));$('#save-status').textContent='選択をこのブラウザに保存しました。';}
  catch {$('#save-status').textContent='ブラウザへの保存が利用できません。この画面内の体験は続けられます。';}
}
function choiceGroup(key,container) {
  const group=document.createElement('fieldset');
  const legend=document.createElement('legend');legend.textContent=labels[key];group.append(legend);
  const row=document.createElement('div');row.className='choices';
  choices[key].forEach(([id,label]) => {
    const button=document.createElement('button');button.type='button';button.className='choice';button.textContent=label;button.dataset.key=key;button.dataset.value=id;
    button.addEventListener('click',()=>{state[key]=id;sampleRoom=false;save();render();});row.append(button);
  });group.append(row);container.append(group);
}
['hair','hairColor','skin','face','outfit','accessory'].forEach(key=>choiceGroup(key,$('#make-controls')));
['wall','furniture','decor'].forEach(key=>choiceGroup(key,$('#room-controls')));
choiceGroup('bottle',$('#bottle-options'));
// SVGは本プロジェクトで描いたオリジナル。色・形は許可リストの値だけを使用。
function avatarSVG(s) {
  const hair={brown:'#695247',black:'#353838',sand:'#b69c7e'}[s.hairColor];
  const skin={peach:'#eccbb8',beige:'#d5ad8f',umber:'#a87959'}[s.skin];
  const dress={sage:'#7d907c',rose:'#b98680',ink:'#495255'}[s.outfit];
  const back=s.hair==='long'?'<path d="M58 83Q40 150 51 230L165 230Q177 140 158 83Z"/>':s.hair==='bob'?'<path d="M55 82Q44 125 53 155H166Q174 110 159 82Z"/>':'';
  return `<svg class="avatar" viewBox="0 0 220 360" role="img" aria-label="選んだ装いのアバター"><ellipse cx="110" cy="345" rx="65" ry="9" fill="#000" opacity=".08"/><g fill="${hair}">${back}</g><path d="M88 285L85 336H101L108 286M112 286L119 336H135L133 285" fill="${skin}"/><path d="M85 333L78 342Q76 348 86 348H102V333M119 333V348H140Q145 346 139 342L134 333" fill="#554d45"/><path d="M72 165Q53 178 49 248L62 251L82 190M147 165Q165 181 171 248L158 251L139 190" fill="${skin}"/><path d="M89 145V163L74 169L65 203L80 209L72 291Q110 303 149 291L140 209L156 203L145 169L128 163V145" fill="${dress}"/><path d="M91 151Q110 167 129 151V163Q109 188 90 162Z" fill="${skin}"/><path d="M81 201L84 270M139 201L135 270" stroke="#fff" opacity=".2" fill="none"/><ellipse cx="110" cy="105" rx="48" ry="54" fill="${skin}"/><path d="M62 102Q52 45 110 44Q166 46 160 108L146 85Q106 94 86 73Q82 98 62 102Z" fill="${hair}"/><path d="M67 91Q56 113 68 128M153 91Q165 113 153 128" fill="${skin}"/><g stroke="#4b413b" stroke-width="2.5" stroke-linecap="round" fill="none">${s.face==='smile'?'<path d="M84 109Q90 102 96 109M125 109Q131 102 137 109M101 132Q110 142 120 132"/>':'<path d="M87 108V112M131 108V112M104 133Q111 137 118 133"/>'}</g><ellipse cx="84" cy="122" rx="8" ry="4" fill="#c98d7e" opacity=".3"/><ellipse cx="137" cy="122" rx="8" ry="4" fill="#c98d7e" opacity=".3"/>${s.accessory==='earrings'?'<g fill="#b69957"><circle cx="66" cy="131" r="5"/><circle cx="155" cy="131" r="5"/></g>':''}${s.accessory==='ribbon'?'<path d="M138 63L157 52V77L138 66L125 78V52Z" fill="#e1b9b0"/>':''}<path d="M93 175L110 190L128 175" fill="none" stroke="#e3d7bb" stroke-width="1.5"/><circle cx="110" cy="191" r="3" fill="#c8b37d"/></svg>`;
}
function memo() {
  const selected=notes.filter(n=>state.notes.includes(n[0])).map(n=>n[1]);
  return `香りのイメージ：${state.scent?scents[state.scent].name:'未診断'}。香料候補：${selected.length?selected.join('・'):'未選択'}。ボトル：${choices.bottle.find(x=>x[0]===state.bottle)[1]}。`;
}
function render() {
  all('[data-avatar]').forEach(el=>{el.innerHTML=avatarSVG(state);});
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
$('#confirm-reset').addEventListener('click',()=>{state={...defaults,notes:[]};sampleRoom=false;try{localStorage.removeItem(STORAGE_KEY);$('#save-status').textContent='保存データを初期化しました。';}catch{$('#save-status').textContent='画面内の選択を初期化しました。ブラウザ保存の削除は利用できません。';}$('#diagnosis-form').reset();$('#booking-form').reset();bookingStart();render();$('#reset-dialog').close();});
function route(focus=true){let name=location.hash.slice(1);if(!['home','make','room','diagnosis','workshop','booking'].includes(name))name='home';all('[data-view]').forEach(view=>view.hidden=view.dataset.view!==name);all('.nav a').forEach(a=>{if(a.hash===`#${name}`)a.setAttribute('aria-current','page');else a.removeAttribute('aria-current');});document.title=`${({home:'あなただけの存在に、唯一の香りを。',make:'KYARA MAKE',room:'KYARA ROOM',diagnosis:'香り診断',workshop:'香りづくり',booking:'デモ予約'})[name]}｜KYARA`;if(name==='booking'){dateLimits();bookingStart();}if(focus){$('#main').focus({preventScroll:true});window.scrollTo(0,0);}render();}
window.addEventListener('hashchange',()=>route());
dateLimits();route(false);

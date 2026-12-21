/* User-supplied WS list (2026-12-14). Pairings and weights are KYARA hypotheses,
   not validated psychological diagnosis or official INIMU recipes. */
'use strict';
window.KyaraFragrance = (() => {
  const version='avatar-ws-v1';
  const notes=[
    ['bergamot','ベルガモット','トップ'],['lemon','レモン','トップ'],['grapefruit','グレープフルーツ','トップ'],
    ['lavender','ラベンダー','ミドル'],['muguet','ミュゲ（すずらん）','ミドル'],['rose','ダマスクローズ','ミドル'],
    ['assam','アッサムティー','ミドル'],['cassis','カシス','ミドル'],['magnolia','マグノリア','ミドル'],
    ['musk','ムスク','ラスト'],['amber','アンバー','ラスト'],['sandal','サンダルウッド','ラスト']
  ];
  const recipes=[
    {id:'clear-floral',name:'透明感のある花の香り',color:'#d2dce1',notes:['bergamot','muguet','magnolia','musk'],profile:{airy:3,floral:2,bright:1},description:'繊細な花の雰囲気と、柔らかな透明感をイメージした候補。'},
    {id:'calm-fresh',name:'爽やかで落ち着いた香り',color:'#c2ceba',notes:['grapefruit','lavender','assam','sandal'],profile:{natural:3,cool:3,bright:1},description:'すっきりした印象と、落ち着いた余韻をイメージした候補。'},
    {id:'warm-floral',name:'華やかで温かみのある香り',color:'#e0c4bf',notes:['lemon','rose','cassis','amber'],profile:{warm:3,floral:2,bright:1},description:'花や果実の華やかさに、温かみを添えるイメージの候補。'}
  ];
  // Neutral defaults are intentionally not interpreted as an unseen design choice.
  const rules={
    outfitStyle:{weight:3,label:'衣装',options:{layered:['floral'],modern:['natural'],coat:['cool']}},
    garmentColor:{weight:2,label:'衣装色',options:{sage:['natural'],indigo:['cool'],rose:['floral'],charcoal:['cool'],sand:['warm']}},
    ornament:{weight:2,label:'アクセサリー',options:{flower:['floral','airy'],cord:['natural'],pin:['floral'],ear:['airy']}},
    makeHairColor:{weight:2,label:'髪色',options:{brown:['natural'],sage:['natural'],charcoal:['cool'],flax:['bright'],auburn:['warm'],pink:['floral'],iceblue:['airy'],lavender:['airy']}},
    hairStyle:{weight:1,label:'髪型',options:{medium:['warm'],long:['airy'],wave:['floral']}},
    irisColor:{weight:1,label:'瞳の色',options:{brown:['natural'],amber:['warm'],jade:['natural'],blue:['airy'],violet:['cool'],gray:['airy']}},
    eyeShape:{weight:0.5,label:'目の形',options:{round:['airy'],droop:['airy'],almond:['cool']}},
    eyebrow:{weight:0.5,label:'眉毛',options:{arch:['floral']}}
  };
  function recommend(appearance){
    const contributions=Object.entries(rules).flatMap(([key,rule])=>{
      const id=appearance[key];
      if(!Object.hasOwn(rule.options,id))return [];
      const label=KyaraMake.options[key].find(([value])=>value===id)?.[1];
      if(!label)return [];
      return [{key,id,label:label.replace('（候補）',''),weight:rule.weight,tags:rule.options[id]}];
    });
    return recipes.map((recipe,index)=>{
      const evidence=contributions.map(c=>({...c,points:c.tags.reduce((sum,tag)=>sum+(recipe.profile[tag]||0),0)*c.weight/c.tags.length})).filter(c=>c.points>0);
      // Rules order is the declared tie priority: outfit, palette, ornaments, hair, face.
      const vector=contributions.map(c=>evidence.find(e=>e.key===c.key)?.points||0);
      return {recipe,score:evidence.reduce((sum,c)=>sum+c.points,0),evidence:evidence.sort((a,b)=>b.points-a.points),vector,index};
    }).sort((a,b)=>{
      if(a.score!==b.score)return b.score-a.score;
      for(let i=0;i<a.vector.length;i++){if(a.vector[i]!==b.vector[i])return b.vector[i]-a.vector[i];}
      return a.index-b.index;
    });
  }
  return {version,notes,recipes,rules,recommend};
})();

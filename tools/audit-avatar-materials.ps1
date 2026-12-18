$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
Add-Type -AssemblyName System.Drawing
$production=Get-Content (Join-Path $PSScriptRoot 'avatar-design-production.json') -Raw -Encoding UTF8 | ConvertFrom-Json
$records=[Collections.Generic.List[object]]::new()
function Add-Design($number,$file,$settings,$status,$origin){
 $path=Join-Path $root $file
 if(-not(Test-Path -LiteralPath $path)){throw "Missing approved source: $file"}
 $image=[Drawing.Bitmap]::new($path)
 try{$size=@{width=$image.Width;height=$image.Height;corner_alpha=$image.GetPixel(0,0).A}}finally{$image.Dispose()}
 $records.Add([pscustomobject]@{number=$number;file=$file;settings=$settings;approval=$status;origin=$origin;image=$size;sha256=(Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash;usable_parts_verified=$false})
}
$first=$production.designs[0]
Add-Design '01' $first.file $first.selection_labels 'approved' 'new'
foreach($n in 2..17){
 $id='{0:D2}' -f $n
 $record=Get-Content (Join-Path $PSScriptRoot ('avatar-design-'+$id+'-review.json')) -Raw -Encoding UTF8 | ConvertFrom-Json
 $approvedRecord=$record
 if($record.latest_revision_record){$approvedRecord=Get-Content (Join-Path $root $record.latest_revision_record) -Raw -Encoding UTF8 | ConvertFrom-Json}
 if($approvedRecord.status -ne 'user_approved_not_integrated'){throw "Design $id is not approved"}
 Add-Design $id $approvedRecord.file $record.selection_labels 'approved' 'new'
}
foreach($type in @('cute_a','cute_b','anime_a','anime_b')){
 $isCute=$type.StartsWith('cute');$isB=$type.EndsWith('_b')
 $settings=@{style=$(if($isCute){'CUTE'}else{'ANIME'});type=$(if($isB){'Type B'}else{'Type A'});eyes='丸目';iris='茶色';eyebrows='基本の眉';hair=$(if($isB){'編み込みボブ'}else{'横流しショート'});hair_color='茶色';outfit='基本衣装';outfit_color='生成り×トープ×金';accessory='なし'}
 Add-Design ('base_'+$type) ('assets/avatars/base/'+$type+'_base.png') $settings 'existing_approved_base' 'base'
}
$blue=@(
 @('blue_female','cute_female_02.png','Type B','ロングウェーブ・サイド寄せ','花刺繍の和洋レイヤード','花・金枝・タッセルの髪飾り'),
 @('blue_male','cute_male_01.png','Type A','アシンメトリー・片側ロング','刺繍ベストと袴風ボトム','雫のイヤーカフ・チェーン'),
 @('blue_neutral','cute_neutral_03.png','Type A','ロングウェーブ・ハーフアップ','透け袖の和洋ロングレイヤード','耳飾り・腰飾り（分類要確認）')
)
foreach($b in $blue){Add-Design $b[0] ('assets/references/'+$b[1]) @{style='CUTE';type=$b[2];eyes='切れ長目';iris='澄んだ青';eyebrows='ゆるいアーチ';hair=$b[3];hair_color='アイスブルー';outfit=$b[4];outfit_color='藍×生成り×金';accessory=$b[5]} 'existing_adopted_design_type_mapping_proposed' 'blue_existing'}
$groups=@($records|Group-Object {$_.settings.style+' / '+$_.settings.type}|ForEach-Object{[pscustomobject]@{type=$_.Name;designs=$_.Count;hair_labels=@($_.Group.settings.hair|Sort-Object -Unique);outfit_labels=@($_.Group.settings.outfit|Sort-Object -Unique)}})
$audit=[ordered]@{
 status='design_inventory_not_part_coverage';date='2026-12-14';designs=$records.ToArray();by_type=$groups
 counts=@{approved_new_designs=17;existing_bases=4;existing_blue_designs=3;total_designs=24;new_completed_generation_images=19;revision_images_included=2;cancelled_call_usage='unknown';store_images_separate=20;existing_prototype_pngs=@(Get-ChildItem (Join-Path $root 'assets/avatars/parts') -Filter '*.png' -File).Count;new_study_visible_layers=6;new_study_masks=3;new_study_repair_source_pngs=@(Get-ChildItem (Join-Path $root 'assets/avatars/studies') -Filter 'cute_b_01_clean_underlay_review.png' -File).Count;new_study_underlay_composite_pngs=2;new_study_underlay_masks=2;new_study_production_ready_interchangeable_parts=0}
 provisional_targets=@{eye_shapes=3;iris_colors=6;eyebrows=3;hair_per_type=4;hair_colors=6;outfits_per_type=4;garment_colors=6;accessories_excluding_none=4}
 observed_new_design_labels=@{hair_colors=@($records|Where-Object origin -eq 'new'|ForEach-Object{$_.settings.hair_color}|Sort-Object -Unique);iris_colors=@($records.settings.iris|Sort-Object -Unique);hair_labels=@($records.settings.hair|Sort-Object -Unique);outfit_labels=@($records.settings.outfit|Sort-Object -Unique);accessory_labels=@($records.settings.accessory|Sort-Object -Unique)}
 unresolved=@('Hair target 6: current app has brown/black/charcoal/flax/auburn/silver; adding adopted ice-blue while merging silver-white with silver gives 7 unless one old color is replaced. Replacement needs approval.','Hair/outfit labels overlap and exceed 4 in some type groups. Label counts are not proof of distinct usable parts; consolidate only after visual/compatibility review.','Current app four accessory proposals include cord; adopted artwork shows flower,ear,crescent,pearl-ribbon. Final four categories and cord replacement need approval.','Round/droop/almond and brow labels are not consistently achieved in generation. Pixel-level shape verification is still required.','Blue originals have nonstandard canvas sizes and opaque backgrounds; they need separate registration/alpha processing, not blind overlay.','No neutral clean head, clean face without eyes/brows, front/back hair or under-accessory fill has been verified.','Store expressions/poses remain original 20 flattened images; new appearance cannot be preserved by swapping these whole images.')
 }
$jsonPath=Join-Path $PSScriptRoot 'avatar-material-audit.json'
[IO.File]::WriteAllText($jsonPath,($audit|ConvertTo-Json -Depth 14),[Text.UTF8Encoding]::new($false))
function E($text){[Net.WebUtility]::HtmlEncode([string]$text)}
$rows=foreach($r in $records){'<tr><td>'+ (E $r.number)+'</td><td>'+ (E ($r.settings.style+' / '+$r.settings.type))+'</td><td>'+ (E $r.settings.hair)+'</td><td>'+ (E $r.settings.hair_color)+'</td><td>'+ (E $r.settings.outfit)+'</td><td>'+ (E ($r.image.width.ToString()+'×'+$r.image.height))+'</td></tr>'}
$issues=foreach($s in @('髪色：採用済みのアイスブルーと銀白を維持。既存6色へアイスブルーを加えると7枠になるため、6色に収める入替候補は承認待ち。銀白と「淡い銀」は同枠にする推奨。','髪型・衣装：各タイプ4種類を目安に整理する。CUTE Bの髪型は5呼称あり、4枠に収める方法は未確定。ANIME Bの基本衣装は呼び方違いを同じ1種類として数える推奨。似た名前や、基本衣装の呼び方違いを統合する必要がある。デザイン24体＝各選択肢が揃った、ではない。','瞳：茶・琥珀・翡翠・青・藤・灰の6色がデザイン上は登場。別々の色用画像を量産せず、マスク着色を検証する。','眉：基本／アーチ／上がりのラベルが混在。平行眉と基本眉の対応、目の形の見た目は要照合。ラベルだけで3種類達成とは数えない。','装飾：花／耳飾り／三日月／真珠リボンの4系統＋なしを推奨。現アプリ候補の組紐からの変更は未承認。','青髪3体はCUTE Aへ2体、Bへ1体の仮割当で各6体になる。割当と既存装飾の分類は未確定。','既存の店舗用20枚は別管理。全身画像の差し替えではカスタム外見を維持できないため、反応用の顔・手・腕パーツと衣装別の隠れ領域が必要。')){'<li>'+(E $s)+'</li>'}
$html=@"
<!doctype html><html lang="ja"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>KYARA 素材照合結果</title><link rel="stylesheet" href="../../assets/documents.css"><style>body{background:#f8f5ee;color:#303b36;font-family:system-ui,sans-serif;margin:0}main{max-width:1100px;margin:auto;padding:24px}header,footer{padding:12px;background:#e6e8df;text-align:center;font-size:13px}table{border-collapse:collapse;width:100%;font-size:13px}td,th{border:1px solid #ccd1c5;padding:8px;text-align:left}.scroll{overflow:auto}li{margin:12px 0}h1{font-size:26px}</style></head><body><header>架空サービス KYARA：素材の技術検証資料</header><main><h1>24体のデザインと、実装に必要な素材の照合</h1><p>新規17体はすべてデザイン採用済み。既存基本4体＋青髪3体＋新規17体＝24体。店舗用20枚は別。新規シリーズの完成生成画像は修正2枚込み19枚（中断呼出しの消費量は不明）。</p><p><strong>パーツ互換性・全選択肢・店舗モーションの完成は未確認です。</strong> 既存11試作PNG、今回の可視レイヤー6枚＋マスク3枚は、用途と完成度を区別して管理します。</p><h2>選択肢の整理と未確定事項</h2><ul>$($issues -join '')</ul><h2>採用デザイン一覧</h2><p>青髪3体のタイプ割当は推奨案。生成ラベルは視覚的な品質検証の代わりにはなりません。</p><div class="scroll"><table><thead><tr><th>番号</th><th>タイプ</th><th>髪型の呼称</th><th>髪色</th><th>衣装の呼称</th><th>元サイズ</th></tr></thead><tbody>$($rows -join '')</tbody></table></div><h2>次に必要な素材</h2><p>まず01の髪・飾りを外した補完用画像を1枚だけ制作する案を提示します。頭身・顔・衣装・位置は維持し、隠れた頭皮・耳・肩を補完して土台を得ます。新しい完成アバターは作りません。この追加生成は承認後です。</p><p>1体検証用の目標は、土台と衣装2枚、前後髪2枚、飾り1枚、目3枚、眉3枚、色マスク6枚＝17PNGです。画像生成17回という意味ではありません。現在の9試作PNGを二重計上せず、再利用・手加工・追加生成を判定します。全タイプの最終必要枚数ではありません。</p><p>01について、目・眉を分離したクリーンな顔、装飾の下を補完した髪、前髪／後ろ髪、髪の下を補完した衣装・肩を作る必要があります。元画像に隠れた画素は抽出できません。自動抽出できない部分を新規生成や手作業で補完する場合は、対象と枚数を提示して承認を得ます。全組み合わせの完成画像は生成しません。</p><p>色変更は画像全体へのフィルターではなく、瞳・髪・布の領域を限定し、刺繍・金具・肌・白い布を保護するマスク方式を試します。境界品質が不十分な色は合格扱いにしません。</p><p>共通キャンバスは1024×1536、足元基準y1440。レイヤー分け後にCUTE3頭身・ANIME7頭身と顔の位置を計測して揃えます。見た目を壊す一括拡縮・他タイプへの流用は行いません。</p><p><a href="index.html">01の実際の分離・色変更・不合格例を確認する</a></p></main><footer>架空サイト・検証資料。実予約・決済・個人情報の入力はありません。</footer></body></html>
"@
[IO.File]::WriteAllText((Join-Path $PSScriptRoot 'avatar-material-study/audit.html'),$html,[Text.UTF8Encoding]::new($false))
Write-Output ('Audited '+$records.Count+' design files. No source images changed.')

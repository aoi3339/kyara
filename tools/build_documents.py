"""共通のHTML枠に、制作資料の原稿を入れる。外部ライブラリ不要。"""
from pathlib import Path
from html import escape

ROOT = Path(__file__).resolve().parents[1]
ITEMS = [('proposal','企画提案書'),('market-research','マーケットリサーチ'),('persona','ペルソナシート'),('sitemap','サイトマップ'),('wireframe','ワイヤーフレーム'),('design-guideline','デザインガイドライン'),('app','フロントエンド')]

def table(headers, rows):
    return '<div class="table-wrap" tabindex="0" role="region" aria-label="横スクロール可能な比較表"><table><thead><tr>'+''.join('<th scope="col">'+x+'</th>' for x in headers)+'</tr></thead><tbody>'+''.join('<tr>'+''.join(('<th scope="row">'+x+'</th>') if i==0 else '<td>'+x+'</td>' for i,x in enumerate(row))+'</tr>' for row in rows)+'</tbody></table></div>'

def section(number,title,content,id=None):
    return f'<section class="section" id="{id or "section-"+str(number)}"><header><span class="number">{number}</span><h2>{title}</h2></header>{content}</section>'

def flow(items):
    return '<ol class="flow">'+''.join(f'<li><span>{i+1:02d}</span><strong>{title}</strong>{desc}</li>' for i,(title,desc) in enumerate(items))+'</ol>'

def page(folder,title,lead,body,num):
    path=ROOT/folder;path.mkdir(exist_ok=True)
    html=f'''<!doctype html><html lang="ja"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><meta name="robots" content="noindex,nofollow"><title>{title}｜KYARA 制作資料</title><link rel="stylesheet" href="../assets/documents.css"></head><body id="top"><a class="skip" href="#main">本文へ移動</a><div class="shell"><header class="masthead"><a class="brand" href="../index.html">KYARA</a><nav aria-label="資料ナビゲーション"><a href="../index.html">成果物一覧</a><a href="../app/index.html">アプリを体験 ↗</a></nav></header><main id="main"><header class="cover"><p class="eyebrow">DOCUMENT {num} / WEB DESIGN PROJECT</p><h1>{title}</h1><p class="lead">{lead}</p><div class="meta"><span>KYARA｜あなただけの存在に、唯一の香りを。</span><span>2026.12.07 / Ver 1.0</span><span class="badge">職業訓練 制作実習作品</span></div></header>{body}</main><footer class="footer"><div>KYARA / {title}<br>職業訓練の制作実習資料。実在企業の公式資料ではありません。<br>事実・仮説・企画案・試算を区別して記載しています。</div><a href="../index.html">成果物一覧へ戻る →</a></footer></div></body></html>'''
    (path/'index.html').write_text(html,encoding='utf-8')

proposal=[]
proposal.append(section('00','TITLE / 提案タイトル','<p class="key">あなただけの存在に、唯一の香りを。</p><p>アバターと香りを融合した新しい顧客体験の創出。デジタル体験を活用し、ワークショップの予約促進と店舗の目的地化を目指す。</p><p class="notice">学校指定Figmaの8フレームに転記する完成原稿です。Figmaファイルの作成・提出は未完了です。氏名は提出時に本人が記入してください。</p><div class="actions"><a class="button secondary" href="./figma-copy.txt" download>Figma転記用テキストを保存</a></div>'))
proposal.append(section('01','CONCEPT / コンセプト',table(['項目','企画内容'],[
 ['サービス名','KYARA（伽羅）'],['課題・要望','WS予約数の低迷／新しいWeb導線の構築（学校の課題設定）'],['提供する体験','アバターの作成・着せ替え・部屋づくりを通じて愛着を育み、実店舗での香りづくりに興味をつなげる。'],['主対象','アバター・着せ替え・香り・ファッション・インテリアに関心のある20～30代。'],['基本姿勢','大人向けの上品で親しみやすい世界観。一人でも複数人でも楽しめ、交流や競争を主目的にしない。']])+flow([('来店前','アバター → 部屋 → 香り選び → 予約'),('来店時','香りを確かめる → 調香 → ボトルを持ち帰る（企画案）'),('来店後','部屋にボトルを展示 → 着せ替え → 再来店（企画案）')])))
proposal.append(section('02','01 CAUSE / 問題と現状','<p>学校から示された課題は「ワークショップの予約数が低迷」、要望は「新しいWeb導線が欲しい」。旅行計画の段階から訪問先の候補になる、店舗の目的地化を目指す。</p><p>香りをWeb上で直接試せないことを踏まえ、体験前の興味・理解・来店動機を育てる導線を設計する。</p><p class="notice">原企画書に含まれる内部売上・予約実績・客層構成は公開許可未確認のため非掲載。実績による原因の断定や数値目標の正当化は行わない。GA4・顧客アンケート・原価情報も未取得。</p>'))
hypotheses=[
 ['A 認知・顧客接点の不足','香りに関心のある層以外との接点が少ない可能性。','無料アバター体験','作成完了率と利用意欲を操作テスト・質問で確認。'],
 ['B 価格のハードル','体験への支出をためらう可能性。','新規WS・来店還元の企画','価格別の参加意向と原価を確認。料金・還元条件は未確定。'],
 ['C 価値の伝達不足','Webでは香りづくりの楽しさが伝わりにくい可能性。','アバターと香りの連動','利用前後の興味・体験意欲を比較。'],
 ['D ニーズとの不一致','所要時間・内容が合わない可能性。','45分のWS企画','時間・内容の理解度と参加意向を確認。'],
 ['E 外国人への訴求不足','言語や予約手順が障壁になる可能性。','多言語対応（将来）','各言語での理解度・操作性を検証。'],
 ['F 来店動機の不足','独自性が伝わっていない可能性。','来店限定の香り演出・ボトル','特典への関心と来店意欲を確認。'],
 ['G 既存顧客との接点不足','来店後の継続接点が不足する可能性。','メルマガ・限定特典（将来）','配信同意・運用可否と再利用意向を確認。']]
proposal.append(section('03','02 HYPOTHESIS / 原因仮説',table(['原因候補','仮説'],[x[:2] for x in hypotheses])+'<p class="notice">A～Gは確定した原因ではありません。予約低迷との因果関係は未検証です。</p>'))
proposal.append(section('04','03 IDEA / 施策',table(['体験・機能','今回の実装','本番構想・未確定事項'],[
 ['KYARA MAKE','髪型・髪色・肌・表情・衣装色・アクセサリーの選択','豊富な衣装・髪型・顔パーツの追加'],['KYARA ROOM','壁・家具・小物の選択、サンプルルーム訪問','実ユーザー間のルーム訪問・来店認証'],['香りとの連動','3問の簡易診断、6系統の提案、仮の20香料から最大4つを選択','正式香料・容器・ラベル・QRの店頭連携'],['ワークショップ','体験紹介、ボトル選択、日時・人数選択→確認→デモ完了','45分・20種類から4種類・香水1本の企画。料金・容量未定。'],['保存・継続体験','個人情報を含まない選択IDをlocalStorageへ保存','アカウント・端末間同期'],['収益・還元','販売・決済・割引発行は未実装','追加アイテム100～500円・還元上限500円は原企画の暫定案。採算検証が必要。'],['多言語・CRM','日本語のみ。メール収集なし','英語・中国語（簡体／繁体）・韓国語、配信同意を前提としたCRM。']])))
proposal.append(section('05','04 VERIFICATION / 検証',table(['仮説','対応施策','検証方法'],[[x[0],x[2],x[3]] for x in hypotheses])+'<h3 style="margin-top:28px">プロトタイプの評価計画</h3><p>「アバターを作る→部屋を整える→香りを選ぶ→WSを理解する→デモ予約を完了する」を案内なしで試してもらい、迷った箇所・完了可否・来店意欲を記録する。実施結果は未取得。</p><p>本番では作成完了率、部屋利用率、予約画面遷移率、遷移後の予約確定率を測定する計画。実予約・アクセス解析の実装とデータ取得は今回の範囲外。</p>'))
proposal.append(section('06','05 BUDGET / 予算とスケジュール','<p>本番サービスの月間運用予算は原企画書の試算を整理。見積もり・契約金額ではありません。今回の静的プロトタイプとは費用範囲が異なります。</p>'+table(['費目','月間試算','前提'],[['サーバー・データベース','10,000円','小規模運用の仮置き'],['保守・セキュリティ','50,000円','対応時間・保守範囲は要見積もり'],['衣装・家具等の制作','20,000円','月10点 × 2,000円という原企画の仮定'],['ドメイン・メール等','5,000円','配信規模・翻訳・CRM費用は別途確認'],['予備費','15,000円','従量料金・臨時対応の仮置き'],['合計','100,000円／月','上記5項目の合計。年間1,200,000円。']])+'<p class="notice">初期開発費・広告費・決済手数料・顧客対応人件費・WS提供費を含まない。サービスの公開料金を現在の確定額として引用しない。初期開発費は仕様と体制の決定後に見積もる。</p><h3 style="margin:28px 0 16px">制作実習の進行計画</h3><div class="schedule"><div><strong>12月7日～</strong>原資料確認・7成果物の統合・プロトタイプ制作</div><div><strong>～1月4日</strong>本人レビュー・ユーザーテスト・Figma転記・修正</div><div><strong>1月5日</strong>初回提出（2027年）</div><div><strong>～1月7日</strong>指摘反映・中間最終提出（2027年）</div></div><p class="notice">期限は最新指示による。中間工程は今回の制作計画案。元企画書の本番導入スケジュールは末尾欠落のため復元せず、詳細確定を保留。</p>'))
proposal.append(section('07','06 SIMULATION / シミュレーション','<p>原企画書のアプリ経由予約モデルを、条件付きの試算として示す。内部実績を公開せず、回復目標・純増を断定しない。</p><p class="key">2,000人 × 10% × 12% = 24件／月</p>'+table(['条件','意味','確認状況'],[['月間利用者2,000人','予約獲得モデルの入力仮定','集客可能性は未検証'],['予約画面への遷移率10%','2,000人のうち200人が予約画面を見る仮定','本番計測が必要'],['遷移後の確定率12%','200人のうち24人が確定する仮定','実予約環境で検証が必要'],['結果24件','上記の仮定が成立した場合の算出値','実績・予測精度・純増を保証しない']])+'<p>計測値が仮定を下回った段階を特定し、認知・体験・予約手順の順に改善する。収支は予約粗利・課金率・原価が未取得のため算出しない。</p><p class="fine">参照：学校指示書、企画提案書（2026年12月2日）、マーケットリサーチODS（2026年12月3日）、課題解決フロー、8フレームのFigma参考PDF。サービス名は最新指示を優先。</p>'))
page('proposal','企画提案書','アバターへの愛着を、香りづくりの来店動機につなげる。課題・仮説・施策・検証を一つの導線として設計する。',''.join(proposal),'01')

persona=section('01','想定顧客のプロフィール','<div class="grid"><div class="card"><p class="eyebrow">PRIMARY PERSONA / FICTIONAL</p><p class="key">装いにも、空間にも、<br>自分らしさを。</p><p>人物A・28歳・会社員・首都圏在住。休日は雑貨店巡りや友人とのお出かけを楽しむ。</p><p class="notice">人物・年齢・職業・行動はすべて架空の設計仮説です。実在顧客への調査結果ではありません。氏名・写真・年収・家族構成は設定しません。</p></div><dl class="persona-dl"><div><dt>興味</dt><dd>着せ替え・香り・ファッション・インテリア</dd></div><div><dt>価値観</dt><dd>誰かと比べるより、自分の好きな世界を育てたい</dd></div><div><dt>行動</dt><dd>SNSで気になる体験を知り、スマートフォンで内容と手順を確認する想定</dd></div><div><dt>利用場面</dt><dd>短い空き時間にアバターを楽しみ、休日の体験候補を探す想定</dd></div></dl></div>')
persona+=section('02','ニーズと障壁',table(['期待・ニーズ（仮説）','障壁（仮説）','設計上の対応'],[['自分好みの存在や空間をつくりたい','競争や複雑な操作は負担','登録不要・選択式のMAKE／ROOM'],['特別な香りを持ちたい','Webでは実物の香りが分からない','診断はイメージ提案。実物は店頭で確認'],['予定に合う体験を探したい','時間・内容・料金が分からないと判断しにくい','体験内容・企画段階の時間・料金未定を明示'],['作った世界を続けて楽しみたい','再訪のきっかけが少ない','ブラウザ保存・模様替え・ボトル展示のデモ']]))
persona+=section('03','利用動機と体験の流れ',flow([('発見','着せ替えをきっかけにKYARAへ'),('愛着','アバター・部屋に好みを反映'),('興味','この子に似合う香りを知りたくなる'),('行動','WSを理解しデモ予約へ')])+'<p>「自分のため」だけでなく「大切なアバターのために香りをつくる」という動機が来店につながるかを検証する。</p>')
persona+=section('04','検証する問いと根拠','<p>自分らしい見た目をつくれたか。愛着を感じたか。香りづくりを試したくなったか。予約までに迷う箇所はあったか。操作後の質問と行動観察で確認する計画。</p><p class="fine">根拠：企画書「ターゲット」「ユーザーテスト」、ODS「➀3C分析」の顧客仮説、「③STP分析」の主対象。属性の具体化は今回の設計案。実査未実施。</p>')
page('persona','ペルソナシート','20～30代の主対象を、設計判断に使える一人の架空の人物像へ具体化する。',persona,'03')

sitemap=section('01','成果物とアプリの構造','<div class="card"><p class="eyebrow">PROJECT ROOT</p><h3>成果物一覧 / index.html</h3><div class="grid three">'+''.join(f'<div><a href="../{folder}/index.html">{i+1:02d} {title} →</a></div>' for i,(folder,title) in enumerate(ITEMS))+'</div></div>')
sitemap+=section('02','体験から予約への主導線',flow([('HOME','<a href="../app/index.html#home">サービス紹介 →</a>'),('MAKE','<a href="../app/index.html#make">作成・着せ替え →</a>'),('ROOM','<a href="../app/index.html#room">模様替え・保存 →</a>'),('香り診断','<a href="../app/index.html#diagnosis">3問・香料候補 →</a>'),('香りづくり','<a href="../app/index.html#workshop">体験紹介 →</a>'),('デモ予約','<a href="../app/index.html#booking">日時・確認・完了 →</a>')])+'<p>各画面の共通ナビからMAKE／ROOM／診断／体験紹介／デモ予約へ直接移動可能。ロゴはHOMEへ、フッターは成果物一覧へ戻る。</p><p class="fine">アプリは単一HTML内のハッシュ切り替え。URLを直接開いても同じ画面を表示。ブラウザの戻る・進むにも対応。</p>')
sitemap+=section('03','画面と状態の対応',table(['URL（app/index.html内）','画面・次の操作','保持する状態'],[['#home','紹介 → MAKE／香りづくり','アバターの現在の見た目'],['#make','外見選択 → ROOM','髪型・髪色・肌・表情・衣装色・アクセサリー'],['#room','模様替え → 診断／サンプル訪問／特典デモ','壁・家具・小物・特典演出。訪問は一時表示'],['#diagnosis','回答 → 結果／香料候補 → 香りづくり','香りの系統・最大4香料。回答そのものは保存しない'],['#workshop','紹介・ボトル選択 → デモ予約','ボトルの形'],['#booking','入力 → 確認 → デモ完了 → ROOM','日時・人数は画面内のみ。再読込・画面移動で確認状態を解除']]))
sitemap+=section('04','実装範囲','<p>予約の確認・完了は#booking内の状態変化であり、別URLではない。特典演出は来店認証を行わない。ルーム訪問はサンプル表示のみ。課金・アカウント・本番予約・翻訳・CRMは将来構想。</p>')
page('sitemap','サイトマップ','成果物の入口と、デジタル体験からワークショップのデモ予約へ至る画面遷移。',sitemap,'04')

def wire(title,blocks):
    return '<article><h3 style="margin-bottom:16px">'+title+'</h3><div class="wire"><div>架空サイト案内帯</div><div>KYARA / 共通ナビゲーション</div>'+''.join(f'<div class="{kind}">{text}</div>' for kind,text in blocks)+'<div>架空サイト表記 / 資料一覧 / 保存データ初期化</div></div></article>'
wireframe=section('01','PCの主要レイアウト','<div class="grid">'+wire('HOME / #home',[('wire-hero','左：コピー・説明・MAKEのCTA<br>右：アバターとボトルのビジュアル'),('','3つの体験ステップ'),('wire-cta','ROOMへの導線')])+wire('MAKE / #make',[('wire-hero','左：アバタープレビュー<br>右：6種類の外見選択グループ'),('','変更を即時反映・ブラウザ保存'),('wire-cta','マイルームへ')])+'</div>')
wireframe+=section('02','ROOMと香り診断','<div class="grid">'+wire('ROOM / #room',[('wire-hero','左：部屋とアバター<br>右：壁・家具・小物の選択'),('','サンプル訪問 / 自分の部屋へ戻る / 来店特典デモ'),('wire-cta','香り診断へ')])+wire('香り診断 / #diagnosis',[('','3問・各6択 → 結果表示'),('wire-hero','系統・イメージ説明<br>仮の香料候補20種類 / 最大4つ'),('wire-cta','香りづくり体験へ')])+'</div>')
wireframe+=section('03','体験紹介と予約','<div class="grid">'+wire('香りづくり / #workshop',[('wire-hero','左：時間・内容・料金未定<br>右：診断と香料メモ・ボトル選択'),('','体験の3ステップ'),('wire-cta','デモ予約へ')])+wire('デモ予約 / #booking',[('','デモ注意書き・個人情報を入力しない案内'),('wire-hero','日時・人数・同意<br>→ 確認（選び直し可能）<br>→ デモ完了（実予約なし）'),('wire-cta','マイルームへ / もう一度試す')])+'</div>')
wireframe+=section('04','スマートフォンと操作設計',table(['項目','実装するルール'],[['800px以下','ヒーロー・編集画面・体験紹介の2列を1列に。文章・選択肢の順に並べる。'],['420px以下','ヘッダーを縦積み。ナビは折り返し、香料候補は2列。'],['操作','ボタン44px以上、主要CTA48px以上。選択中は色とaria-pressedで表現。'],['キーボード','本文スキップ・フォーカス可視化・ラジオ入力・確認画面へのフォーカス移動。'],['状態通知','保存成功／保存不可・4香料の上限をライブ領域で通知。'],['ページ共通','上部・フッターの架空サイト表示、資料一覧リンク、localStorage初期化。']]))
page('wireframe','ワイヤーフレーム','情報の優先順位と操作導線を図解。実装した6画面の配置と対応させる。',wireframe,'05')

guideline=section('01','ブランドと表現','<p class="key">上品に、親しみやすく。<br>好きな世界を育てる。</p><p>大人向けの穏やかな紙色と深いグリーン。アバターと部屋に視線が集まる余白を取り、診断から体験紹介、デモ予約への行動を明確にする。</p><p class="fine">企画・設計資料は白黒グレー。サービス本体は香りと自己表現に適した独立した配色。外部フォントや写真素材は使用しない。</p>')
swatches=[('#FAF7F2','背景 / --paper'),('#303B35','本文 / --ink'),('#626C64','補足 / --muted'),('#3F5748','操作 / --accent'),('#D6D9CF','境界 / --line'),('#E9D6CF','ローズ / --rose'),('#AE8C55','装飾 / --gold'),('#E9ECE4','案内帯・補足背景')]
guideline+=section('02','配色と香りのイメージ','<div class="swatches">'+''.join(f'<div><div class="swatch" style="--swatch:{color}"></div><strong>{color}</strong><p class="fine">{name}</p></div>' for color,name in swatches)+'</div><h3 style="margin:28px 0 16px">6系統の補助色</h3>'+table(['系統','色','イメージ'],[['フローラル','#E1C5CE','華やか・優雅'],['シトラス','#DDCE8C','明るい・爽やか'],['ウッディ','#AAB59A','穏やか・自然体'],['アクア','#AECBD0','透明感・清涼感'],['オリエンタル','#B5A6BD','神秘的・個性的'],['グルマン','#CFB298','甘い・温かい']])+'<p class="fine">補助色はROOMの特典演出に使用。色だけで診断結果や選択を伝えない。外見の選択は診断結果に制限されない。</p>')
guideline+=section('03','書体・余白・コンポーネント',table(['項目','ルール'],[['見出し','Yu Mincho / Hiragino Mincho ProN / Georgia / serif。H1 32～48px、H2 27～37px。'],['本文','Helvetica Neue / Arial / Yu Gothic / Meiryo / sans-serif。基本16px、行高1.85。補足12～14px。'],['幅・余白','最大1200px。左右40px（800px以下22px、420px以下16px）。主セクション上下52px、要素間12～28px。'],['ボタン','主：深緑＋白文字。副：透明背景＋深緑枠。角丸6px。主要操作48px以上。'],['選択肢','44px以上。未選択は枠、選択時は深緑背景＋白文字。aria-pressedを更新。'],['フォーム','ラベルを常時表示。日付・選択・同意のみ。個人情報の自由入力は設けない。'],['動き','ホームアバターの短いフェードのみ。prefers-reduced-motionに従う。'],['アクセシビリティ','フォーカス枠3px、スキップリンク、fieldset/legend、ライブ通知、画面切替時のフォーカス管理。']]))
guideline+=section('04','素材と実装の対応','<p>アバターは本プロジェクト用に描いたオリジナルSVGをJavaScriptで生成。部屋・家具・ボトルはCSS、グラフは既存のSVG・CSSを利用。画像のダウンロード・学校配布原本の転載・他作品のロゴ利用は行わない。</p><p>実装元：<a href="../app/style.css">app/style.css</a>、<a href="../app/app.js">app/app.js</a>。資料用：<a href="../assets/documents.css">assets/documents.css</a>。本ページの色見本・数値はこれらと対応する。</p>')
page('design-guideline','デザインガイドライン','香り・自己表現・愛着を伝える、KYARAのデザインと実装の共通ルール。',guideline,'06')

# Figmaへ手作業で転記できる、公開可能な原稿だけを生成する。
from html.parser import HTMLParser
class Plain(HTMLParser):
    def __init__(self): super().__init__(); self.parts=[]
    def handle_data(self,data):
        if data.strip(): self.parts.append(data.strip())
out=[]
for fragment in proposal:
    parser=Plain();parser.feed(fragment);out.append('\n'.join(parser.parts))
(ROOT/'proposal/figma-copy.txt').write_text('KYARA 企画提案書 Figma転記用原稿\n2026年12月7日\n学校の8フレームへ順に転記。氏名は本人が入力。Figma提出は未完了。\n\n'+'\n\n' .join(out),encoding='utf-8')

cards=''.join(f'<article class="card"><span class="index">{i+1:02d}</span><h3>{title}</h3><p>{["8フレームへ転記できる完成原稿。Figmaへの配置は未完了。","既存ODSを基にした5分析。未確認の数値は区別。","顧客像・価値観・ニーズを架空の人物で整理。","成果物と6画面の遷移を可視化。","PC・スマートフォンの情報設計。","配色・書体・余白・操作の共通ルール。","アバターから香り選び、デモ予約まで操作可能。"][i]}</p><a href="./{folder}/index.html">{title}を見る →</a></article>' for i,(folder,title) in enumerate(ITEMS))
home=f'''<!doctype html><html lang="ja"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><meta name="robots" content="noindex,nofollow"><title>KYARA｜Web制作総合演習Ⅰ 成果物一覧</title><link rel="stylesheet" href="./assets/documents.css"></head><body><a class="skip" href="#main">本文へ移動</a><div class="shell"><header class="masthead"><a class="brand" href="./index.html">KYARA</a><nav aria-label="成果物ナビゲーション"><a href="#deliverables">制作資料</a><a href="./app/index.html">アプリを体験 ↗</a></nav></header><main id="main"><header class="cover"><p class="eyebrow">WEB DESIGN PROJECT / 2026—2027</p><h1>好きな存在から、<br>香りづくりの体験へ。</h1><p class="lead">KYARA｜あなただけの存在に、唯一の香りを。<br>ワークショップ予約促進に向けた、体験型Webサービスの企画・設計・実装。</p><div class="actions"><a class="button" href="./app/index.html">KYARAを体験する ↗</a><a class="button secondary" href="./proposal/index.html">企画提案書を見る</a></div><div class="meta"><span>Web制作総合演習Ⅰ / 選択課題</span><span>初回提出 2027.01.05 / 中間最終 01.07</span></div><p class="notice">職業訓練の制作実習による架空サイト。実在企業の公式サービスとは関係ありません。実際の予約・決済は行いません。</p></header><section class="section" id="deliverables"><header><span class="number">01—07</span><h2>制作成果物</h2></header><div class="grid">{cards}</div></section><section class="section"><header><span class="number">STATUS</span><h2>提出準備の状況</h2></header>{table(['提出項目','状態'],[['GitHubリポジトリ','接続先は設定済み。<a href="https://github.com/aoi3339/kyara">リポジトリ候補</a>（公開・アクセス可否未確認）。コミット・プッシュ未実施。'],['GitHub Pages','公開未確認。静的ファイルの配置準備済み。公開URLは公開確認後に記入。'],['Figma企画提案書','転記用原稿を準備済み。本人のFigmaへの転記と共有リンクの確認が必要。'],['詳細版Googleスプレッドシート','共有URL・公開範囲未確認のためリンク無効。内部実績を含むODS原本は非公開。']])}</section></main><footer class="footer"><div>KYARA / 職業訓練 制作実習作品<br>HTML・CSS・JavaScript / GitHub Pages向け静的サイト<br>最終整備日：2026年12月7日</div><a href="./README.md">閲覧・提出の手順 →</a></footer></div></body></html>'''
(ROOT/'index.html').write_text(home,encoding='utf-8')
print('Created: index, proposal + Figma text, persona, sitemap, wireframe, design-guideline')

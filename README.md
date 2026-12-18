# KYARA

**あなただけの存在に、唯一の香りを。**

「Web制作総合演習Ⅰ」の選択課題として制作した、架空の体験型Webサービスです。学校の課題「ワークショップ予約数の低迷」「新しいWeb導線」に対し、アバター・部屋づくりへの愛着から香りづくりへの興味を育てる導線を提案しています。実在企業の公式サービスではなく、実予約・決済は扱いません。

## 閲覧する

1. [成果物一覧](index.html)をChromeまたはEdgeで開きます。
2. 制作資料を選ぶか、[アプリ](app/index.html)で操作を試します。
3. アプリの主導線は MAKE → ROOM → 香り診断 → 香りづくり → デモ予約です。体験紹介や予約へ直接移動することもできます。

HTML・CSS・JavaScriptだけで動作し、ビルド・インストール・APIキーは不要です。VS CodeのLive Serverがある場合はHTTP経由でも閲覧できます。保存が制限される環境では画面内の体験を継続します。ローカルファイルの保存動作はブラウザ依存です。

## 提出成果物

| 成果物 | ファイル | 整備内容 |
| --- | --- | --- |
| 企画提案書 | [proposal/index.html](proposal/index.html) | 完成したFigma8枚に合わせ、仮説・検証・予約モデルの前提を同期 |
| Figma本文の控え | [proposal/figma-copy.txt](proposal/figma-copy.txt) | Figma反映済みの本文。HTML再生成時に上書きしない |
| マーケットリサーチ | [market-research/index.html](market-research/index.html) | 3C・SWOT・STP・4P/4C・競合比較、一次資料の確認範囲と未照合を明示 |
| ペルソナシート | [persona/index.html](persona/index.html) | 架空の人物像、ニーズと画面要件、体験の流れ、検証する問い |
| サイトマップ | [sitemap/index.html](sitemap/index.html) | 成果物の構造、実装6画面、分岐、予約の3状態と保存範囲 |
| ワイヤーフレーム | [wireframe/index.html](wireframe/index.html) | PC・スマートフォン各6画面、予約状態、入力・通知の設計 |
| デザインガイドライン | [design-guideline/index.html](design-guideline/index.html) | 配色・書体・寸法・部品の状態・言葉・素材と実装の対応 |
| フロントエンド | [app/index.html](app/index.html) | アバター、部屋、診断、香料候補、ボトル、デモ予約 |

Figma本体の8枚は2026年12月7日に作成と整合性修正を完了しています。レイヤー名の英語化だけは公式MCPの利用上限で未実施です。Figmaの編集内容はGitのプッシュには含まれません。

## 実装と企画の区別

MAKEのCUTE Bでは、切れ長・青い瞳・アーチ眉・編み込みミディアムウェーブ・アイスブルー・花刺繍の和洋レイヤード・藍・花飾りを個別に選んで、採用した青髪01に近い外見を保存できます。現在の合成では元画像の目元などと完全には一致せず、再現は調整中です。選択欄の「青髪の子の作り方」で組み合わせを確認できます。既存の髪色・衣装との組み合わせにも対応し、保存した外見をROOMと香り提案に引き継ぎます。ほかのタイプのパーツ展開、未承認の目元案の統合、店舗内モーションは別工程です。

アバターの髪型・色・肌・表情・衣装色・アクセサリー、部屋の壁・家具色・小物を選択できます。部屋の配置は固定、サンプル訪問は用意した見本です。特典のボトル・光は手動で試せる演出で、来店認証ではありません。

香り提案はMAKEで完成保存したアバターの外見IDを使用し、衣装・配色・装飾を中心とした仮説ルールで3候補を順位づけします。制作時に共有されたINIMUのWS用12香料から各4香料を提案し、保存後は試したい香料を選び直せます。候補と香料はROOM・体験紹介・デモ予約へ引き継ぎます。外見変更の保存時は旧候補を解除します。組み合わせは公式レシピではなく、配合比率・仕上がりは未検証です。好みや効果は保証しません。

予約は日時・人数・同意 → 確認 → デモ完了。氏名・メール・電話番号は収集せず、日時・人数の送信・永続保存も行いません。ブラウザに保存するのはアバター・部屋・香り等の選択状態です。

45分の調香・香水1本の持ち帰りは企画案で、正式香料・料金・容量・還元条件は未確定です。実予約・決済・アカウント・同期・実ユーザー訪問・QR発行・多言語・CRM・課金は未実装です。

## 資料と検証の管理

- 資料の本文：[tools/document-content.json](tools/document-content.json)
- 資料の共通枠：[tools/document-layout.template](tools/document-layout.template)
- 資料の共通スタイル：[assets/documents.css](assets/documents.css)
- アプリのスタイル・挙動：[app/style.css](app/style.css)、[app/app.js](app/app.js)
- 作業記録・残作業：[WORKLOG.md](WORKLOG.md)

資料の修正はJSONの本文を編集して再生成します。閲覧だけなら実行不要です。どちらの再生成方法もアプリとFigma本文の控えには触れません。

~~~powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools/build-documents.ps1
# Pythonが利用可能なら: python tools/build_documents.py
powershell -NoProfile -ExecutionPolicy Bypass -File tools/verify-public.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File tools/check-submission.ps1
~~~

2026年12月8日の確認結果：8HTML・138ローカルリンクの静的検査に合格。独立した非表示Chromeで98項目に合格しました。1440px・390px・320pxの表示、6ハッシュ画面、診断、香料上限、デモ予約の確認・編集・完了を確認。JavaScript例外・公開ページからの外部通信は0件でした。結果とスクリーンショットはGit除外の qa-output/ に保存します。通常のブラウザやFigmaには接続しません。iPhone/Safari・Android実機と実ユーザーのテストは未実施です。

## 原資料と調査

reference/ は学校配布原本・内部確認資料のためGit管理対象外です。旧 C:\project\kyara は変更していません。公開用HTMLから原本・内部実績・個人情報へリンクしません。

市場調査は2026年12月8日に一次資料を再確認しました。照合できなかったフレグランス市場規模・成長率・2024年の年代別アバター率は公開図表から外しています。原資料自体は変更していません。競合は公式サイトで確認できた表示と、設計上の解釈を分けて記載しています。実際の会員登録・予約・購入や素材転載は行っていません。

## 提出前に行うこと

1. 成果物一覧から全資料とアプリを本人が確認します。
2. 未確定の料金・容量・香料・還元条件は、未定のまま提出するか関係者に確認します。
3. 今回の変更を確認し、reference/ と qa-output/ が対象に入っていない状態でコミット・プッシュします。
4. GitHubの公開範囲とPages設定を確認し、実際に開けた公開URLを取得します。現在のPages公開状態・URLは未確認です。
5. Figmaは完成済み8枚を確認し、学校指定の閲覧権限で共有リンクを取得します。
6. LMSへGitHubリポジトリ・実アクセスできたPages・Figmaの3リンクを提出します。初回2027年1月5日、中間最終1月7日です。

GitHub接続先は既存の origin（git@github.com:aoi3339/kyara.git）を維持しています。ブラウザ用は [aoi3339/kyara](https://github.com/aoi3339/kyara) です。公開・共有設定の変更、コミット・プッシュは本人の最終確認後に行います。

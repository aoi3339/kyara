# KYARA

**あなただけの存在に、唯一の香りを。**

アバターへの愛着から香りづくりに興味をつなぐ、架空の体験型Webサービスの企画・デモです。実在企業の公式サービスではなく、実予約・決済・個人情報の収集は行いません。

## 閲覧する

1. [成果物一覧](index.html)または[アプリ](app/index.html)をChromeやEdgeで開きます。
2. 主導線は HOME → MAKE → お店を散策 → 香り診断 → 香りづくり → デモ予約です。香りづくりやデモ予約へ直接移動することもできます。
3. HTML・CSS・JavaScriptの静的サイトで、ビルド・外部APIは不要です。ローカルファイルでの保存可否はブラウザに依存します。

## 成果物

| 資料 | 内容 |
| --- | --- |
| [企画提案書](proposal/index.html) | 企画・仮説・検証・費用・試算 |
| [マーケットリサーチ](market-research/index.html) | 分析・競合・仮説と出典の確認範囲 |
| [ペルソナ](persona/index.html) | 仮想の人物像・ニーズ・体験の流れ |
| [サイトマップ](sitemap/index.html) | 6画面の構造・導線・状態 |
| [ワイヤーフレーム](wireframe/index.html) | PC・スマートフォンの画面構造 |
| [デザインガイドライン](design-guideline/index.html) | 色・書体・部品・動き |
| [フロントサイト](app/index.html) | アバター・香り提案・ボトル・デモ予約 |
| [要件定義](docs/specification.md) | 現行仕様と将来構想 |

Figma企画書は現行サイトに合わせて一部更新済みです。Figma側の変更はGitのコミット・プッシュには含まれません。共有権限は提出時に確認します。

## 実装と将来構想

CUTE Type A・Bの目・眉・髪・衣装・アクセサリーを選び、完成確認後に保存できます。一部の髪型・色の組み合わせは素材調整中です。採用したデザインの組み合わせは作成画面のヒントから確認できます。

保存した外見から3つの香り候補を提案し、共有された12香料から最大4つを選び直せます。香り・香料・ボトルは体験紹介とデモ予約へ引き継がれます。提案は公式レシピではなく、配合比率や仕上がりは未検証です。

保存したアバターがお店のイメージの中を自動で移動する散策画面は試作です。実店舗の内装ではなく、歩行用の画像は未実装です。

マイルームは将来構想として残し、現在の画面・導線からは一旦外しています。素材・コードと既存の選択データは保持しています。ANIME素材もアーカイブに保持しています。

予約は日時・人数・同意の選択、確認、デモ完了までの体験です。日時・人数を送信・永続保存せず、実予約・決済を行いません。実予約、会員機能、端末間同期、来店認証は未実装です。

## フォルダの役割

- `app/`：サイト本体のHTML・CSS・JavaScript。
- `assets/`：サイトで使う画像・フォントと制作素材。`assets/avatars/studies/` にも実際に使用中の画像があります。
- `proposal/`・`market-research/`・`persona/`・`sitemap/`・`wireframe/`・`design-guideline/`：提出資料。
- [tools/](tools/README.md)：素材の制作記録・検証スクリプト。
- `reference/`・`qa-output/`：ローカルの原資料・検証出力。Git管理の対象外です。

GitHubでリポジトリを公開すると、Git管理対象のファイルと過去の履歴を閲覧できます。

## 資料と検証

共通の資料スタイルは `assets/documents.css`、アプリは `app/style.css` と `app/app.js` を使用します。検証スクリプトは `tools/`、実施結果と残作業は [WORKLOG.md](WORKLOG.md) を参照してください。原資料は変更しません。

代表的なブラウザ点検：

~~~powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools/check-submission.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File tools/check-avatar-fragrance.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File tools/check-diagnosis-flow.ps1
~~~

PC・スマートフォン幅のブラウザ表示を確認しています。実スマートフォン・スクリーンリーダー・実利用者による検証は未実施です。実際の条件・素材の権利・公開範囲は共有前に確認してください。
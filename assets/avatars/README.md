# アバター素材

フォルダは次の4つにまとめ、下位フォルダは作りません。

| フォルダ | 内容 |
| --- | --- |
| `base/` | 基本4体と店舗内体験用20点。管理情報は `manifest.json`。 |
| `designs/` | 採用済みの新規デザイン17体。 |
| `parts/` | 現在アプリで使用している合成パーツ、色変更用マスク、関連データ。 |
| `studies/` | 分離・合成の技術検証、確認用画像。ファイル名で対象と用途を区別。 |

保存済み・デザイン採用済み・アプリ反映済みは別の状態です。`studies/` の素材を本番用の完成パーツとして扱わないでください。目元の確認案の採用状況は `tools/avatar-material-study/face-preview-inventory.json` に記録しています。

既存の青髪3体は `assets/references/` に保持しています。今回の整理では画像の画素・圧縮・サイズを変更していません。移動前後の画像対応とSHA256は `tools/avatar-image-inventory.json`、確認は `tools/check-avatar-folders.ps1` を使用します。

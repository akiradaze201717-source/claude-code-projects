# coin_bank 作業ルール (Antigravity / Claude Code 共通)
- 目的: 日本円6種を投入口1つで自動仕分けし、種類別に取り出せる3Dプリント貯金箱。OpenSCAD。
- ファイル: `common.scad`(寸法・共通) / `coin_bank.scad`(本体=標準セット) / `attachment.scad`(増設: riser, ring_*)。
- 寸法は `common.scad` のパラメータで管理(数値の直書き禁止)。`-D` の上書きはそのファイルだけに効く点に注意。
- 段と引き出し+リングの高さは同じ `riser_h`。増設は縦の継ぎ足しのみ(何段でも)。
- 変更後は `./export_stl.sh` を実行し、ERROR/WARNING が無いことを確認。ベッド上限(既定 220x220mm)を超えないこと。
- `stl/` は生成物なのでコミットしない。
- 有料ツールや追加購入が必要な提案は、必ず先に質問する。

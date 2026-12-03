# coin_bank 作業ルール (Antigravity / Claude Code 共通)
- 目的: 日本円6種を種類別に取り出せる3Dプリント貯金箱。設計は `coin_bank.scad` のみ(OpenSCAD)。
- 寸法はファイル先頭のパラメータ(`coins`, `clear`, `fit`, `drawer_h` など)で管理。数値の直書き禁止。
- 変更後は `./export_stl.sh` を実行し、ERROR/WARNING が無いことと `Simple: yes` を確認。
- プリンターのベッド上限(既定 220x220mm)を超えないこと。`echo` の本体サイズで確認。
- `stl/` は生成物なのでコミットしない。
- 有料ツールや追加購入が必要な提案は、必ず先に質問する。
- 増設は `risers`(継ぎ足し段)と `riser_h` で管理。段と引き出し+リングの高さは必ず同じ `riser_h` にする。

#!/usr/bin/env python3
"""円柱版 原価・値段の計算ツール (標準ライブラリのみ)。
上の「前提」を自分の値に書き換えて実行: python3 docs/cost_calc.py
★ 体積は STL から測定済み。印刷時間・重さは「概算」です。スライサー(Cura/PrusaSlicer等)で
  実際に出した値に差し替えると精度が上がります(WEIGHT_G / HOURS を直接入力)。
"""
# ---------- 前提(自分の値に書き換える) ----------
FILAMENT_YEN_PER_KG = 2500   # PLA 1kg の価格(仮)。実際の購入価格に
DENSITY = 1.24               # PLA g/cm3
CLEAR_YEN_PER_KG = 3000      # 透明PETG 1kg の価格(仮・要確認)。viewer だけに使う
FLOW_MM3_PER_S = 4.0         # 平均の押し出し速度。標準的なプリンター=約4 / 高速機=8〜12
WATT = 120                   # 印刷中の消費電力(平均, 仮)
YEN_PER_KWH = 31             # 電気代(仮)
FAIL_RATE = 0.10             # 失敗・やり直しの割合
PACK_YEN = 200               # 梱包材・箱・説明書の印刷(仮)
LABOR_MIN = 50               # 後処理+組み立て+動作確認+梱包の手間(分/個)
WAGE_YEN_PER_H = 1000        # 自分の時給の目標
FEE_RATE = 0.10              # 販売手数料(仮)。サイトで必ず確認
SHIP_YEN = 0                 # 送料を価格に含める場合の送料(含めないなら0)
# 体積(cm3, STL測定) と 実効充填率(壁+インフィルで実際に使う割合の概算)
PARTS = {
    "base":   (230.8, 0.30), "hopper_layer": (103.1, 0.30), "viewer(透明)": (669.3, 0.30),
    "drawers(6個)": (18.3+20.0+19.5+19.3+18.7+21.4, 0.75),
}
ADDON = {"riser": (73.5, 0.30), "ring(6個)": (8.7+9.4+9.2+9.1+8.9+10.1, 0.75)}

def calc(parts, label, labor_min=None, pack_yen=None):
    vol_eff = sum(v*f for v, f in parts.values())        # cm3
    grams = vol_eff * DENSITY
    hours = vol_eff*1000/FLOW_MM3_PER_S/3600 * 1.15      # 移動・層替え等+15%
    material = sum(v*f*DENSITY/1000*(CLEAR_YEN_PER_KG if "透明" in k else FILAMENT_YEN_PER_KG)
                   for k, (v, f) in parts.items())
    power = WATT/1000*hours*YEN_PER_KWH
    labor = (LABOR_MIN if labor_min is None else labor_min)/60*WAGE_YEN_PER_H
    pack = PACK_YEN if pack_yen is None else pack_yen
    cost = (material+power)*(1+FAIL_RATE) + pack + labor
    print(f"\n=== {label} ===")
    print(f"重さ(概算) {grams:.0f} g / 印刷時間(概算) {hours:.1f} 時間")
    print(f"材料 {material:.0f}円 + 電気 {power:.0f}円 (失敗率{FAIL_RATE:.0%}込) + 梱包 {pack}円 + 手間 {labor:.0f}円")
    print(f"原価(人件費込み) {cost:.0f}円")
    for margin in (0.0, 0.2, 0.3, 0.4):
        # 手数料を引いた手取りが cost*(1+margin) になる価格
        price = (cost*(1+margin) + SHIP_YEN)/(1-FEE_RATE)
        print(f"  利益率{margin:>4.0%} → 販売価格 {price:,.0f}円 (手数料{FEE_RATE:.0%}後の手取り {price*(1-FEE_RATE)-SHIP_YEN:,.0f}円)")
    return hours

calc(PARTS, "円柱版 標準セット(base+hopper_layer+viewer+引き出し6個)")
calc(ADDON, "増設1段(riser+ring6個)", labor_min=20, pack_yen=100)  # 増設は手間・梱包を軽めに仮定
print("\n※ 人件費を0にすると赤字ライン(材料+電気のみ)が分かります。LABOR_MIN=0 で再実行。")

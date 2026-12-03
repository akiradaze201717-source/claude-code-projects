import roll_sim as sim, math
D=22.0
print("硬貨 D=22.0mm / 穴1つだけ(land 30mm の先) / 傾き12° / 摩擦0.4 弾性0.1")
for g in [12,14,16,17,18,19,20,21,21.5,22.0,22.3,23.0,24.0]:
    holes=[(30,30+g)]
    r=sim.run(D,holes,30+g+40,mu=0.4,e=0.1,T=5)
    print(f"  穴 {g:5.1f}mm (g/D={g/D:4.2f}) -> {r[0]}")

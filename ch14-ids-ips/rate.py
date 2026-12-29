"""경고 가운데 진짜 공격의 비율(정밀도)을 계산한다. usage: python3 rate.py <하루 요청 수> <그 가운데 공격 수> <탐지율 %> <오탐률 %>"""
import sys
n, a, tp, fp = int(sys.argv[1]), int(sys.argv[2]), float(sys.argv[3]) / 100, float(sys.argv[4]) / 100
hit, false = a * tp, (n - a) * fp
print(f"정탐 {hit:,.0f}건, 오탐 {false:,.0f}건, 미탐 {a - hit:,.0f}건 → 정밀도 {hit / (hit + false):.1%}")

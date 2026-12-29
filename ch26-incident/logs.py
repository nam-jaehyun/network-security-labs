"""Zeek 로그를 읽는 함수 모음. 다른 스크립트가 함께 쓴다."""
import time
def rows(day, name):
    F = []
    try: L = open(f"log/{day}/{name}.log", encoding="utf-8")
    except FileNotFoundError: return
    for l in L:
        c = l.rstrip("\n").split("\t")
        if c[0] == "#fields": F = c[1:]
        if l[0] != "#": yield dict(zip(F, c))
def num(x): return int(x) if x.isdigit() else 0
def hm(ts): return time.strftime("%H:%M:%S", time.gmtime(float(ts) + 9 * 3600))

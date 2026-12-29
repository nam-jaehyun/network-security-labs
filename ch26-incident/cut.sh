#!/bin/bash
# Zeek 로그에서 원하는 필드만 뽑는다. ts는 한국 시각으로 바꾼다. usage: ./cut.sh <날짜 구분> <로그> <필드> …    예: ./cut.sh case conn ts id.orig_h
cd "$(dirname "$0")"; f=log/$1/$2.log; shift 2
python3 - "$f" "$@" <<'P'
import sys, time
F = None
for l in open(sys.argv[1], encoding="utf-8"):
    l = l.rstrip("\n")
    if l.startswith("#fields"): F = l.split("\t")[1:]
    if l.startswith("#"): continue
    r = dict(zip(F, l.split("\t")))
    try: print(*(time.strftime("%H:%M:%S", time.gmtime(float(r[c]) + 9 * 3600)) if c == "ts" else r[c] for c in sys.argv[2:]))
    except BrokenPipeError: break
P

#!/bin/bash
# Zeek 로그에서 원하는 필드만 출력한다. ts는 한국 시각으로 바꾼다. usage: ./cut.sh <날> <로그> <필드> …    예: ./cut.sh day2 conn ts id.orig_h
cd "$(dirname "$0")"; f=log/$1/$2.log; shift 2
python3 - "$f" "$@" <<'P'
import signal, sys, time
signal.signal(signal.SIGPIPE, signal.SIG_DFL)      # head가 먼저 끝나도 오류를 내지 않는다
F = None
for l in open(sys.argv[1], encoding="utf-8"):
    l = l.rstrip("\n")
    if l.startswith("#fields"): F = l.split("\t")[1:]
    if l.startswith("#"): continue
    r = dict(zip(F, l.split("\t")))
    print(*(time.strftime("%H:%M:%S", time.gmtime(float(r[c]) + 9 * 3600)) if c == "ts" else r[c] for c in sys.argv[2:]))
P

"""망 연계 모의 실습: 보내는 폴더의 파일을 검사하고, 통과한 파일만 받는 폴더로 복사한다. usage: python3 relay.py <보내는 폴더> <받는 폴더>"""
import datetime, hashlib, pathlib, re, shutil, sys
SIG = {b"%PDF": ".pdf", b"\x89PNG": ".png"}; src, dst = map(pathlib.Path, sys.argv[1:]); dst.mkdir(exist_ok=True)
for f in sorted(p for p in src.iterdir() if not p.name.startswith(".")):
    data = f.read_bytes(); why = None
    if f.suffix in (".txt", ".csv"): why = "주민등록번호 형식의 값이 있다" if re.search(rb"\d{6}-[1-4]\d{6}", data) else None if b"\0" not in data else "텍스트 파일이 아니다"
    elif SIG.get(data[:4]) != f.suffix: why = "허용하지 않은 형식이거나 확장자와 내용이 다르다"
    if not why: shutil.copy(f, dst / f.name)
    print(f"{f.name:14} {'차단: ' + why if why else '전달'}  sha256 {hashlib.sha256(data).hexdigest()[:12]}")

"""질의 로그에서 도메인별로 질의 수, 고유한 이름의 비율, 이름의 평균 길이, 질의한 기기 수를 집계한다. usage: python3 look.py queries.txt"""
import collections, sys
seen = collections.defaultdict(list); who = collections.defaultdict(set)
for line in open(sys.argv[1]):
    _, host, kind, name = line.split(); zone = ".".join(name.split(".")[-2:]); seen[zone].append(name); who[zone].add(host)
print("도메인           질의  고유 이름  평균 길이  질의한 기기")
for zone, names in sorted(seen.items(), key=lambda x: -len(x[1])):
    print(f"{zone:15}{len(names):5}{len(set(names)) / len(names):9.0%}{sum(map(len, names)) / len(names):10.1f}{len(who[zone]):10}")

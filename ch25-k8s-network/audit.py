"""클러스터의 네트워크 설정에서 확인할 항목을 찾아 출력한다. 설정은 바꾸지 않는다. usage: python3 audit.py"""
import json, subprocess
def token(p): return any('serviceAccountToken' in s for v in p['spec'].get('volumes', []) for s in v.get('projected', {}).get('sources', []))   # 실제로 토큰이 마운트되었나
def get(k): return json.loads(subprocess.run(["./k.sh", "get", k, "-A", "-o", "json"], capture_output=True, text=True, check=True).stdout)["items"]
skip = {"kube-system", "kube-public", "kube-node-lease", "local-path-storage"}; n = 0
deny = {p["metadata"]["namespace"]: set() for p in get("networkpolicies")}
for p in get("networkpolicies"):
    if not p["spec"].get("podSelector") and not p["spec"].get("ingress") and not p["spec"].get("egress"): deny[p["metadata"]["namespace"]] |= set(p["spec"]["policyTypes"])
pods = [p for p in get("pods") if p["metadata"]["namespace"] not in skip]
for ns in sorted({p["metadata"]["namespace"] for p in pods}):
    miss = {"Ingress", "Egress"} - deny.get(ns, set())
    if miss: n += 1; print(f"[정책] {ns}: 기본 거부가 없다 ({', '.join(sorted(miss))})")
for s in get("services"):
    if s["spec"]["type"] in ("NodePort", "LoadBalancer"): n += 1; print(f"[노출] {s['metadata']['namespace']}/{s['metadata']['name']}: {s['spec']['type']} {[p.get('nodePort') for p in s['spec']['ports']]}")
for p in pods:
    w = f"{p['metadata']['namespace']}/{p['metadata']['labels'].get('app') if p['metadata'].get('ownerReferences') else p['metadata']['name']}"
    if p["spec"].get("hostNetwork"): n += 1; print(f"[호스트] {w}: 노드의 네트워크를 그대로 쓴다. NetworkPolicy가 적용되지 않을 수 있다")
    if token(p): n += 1; print(f"[토큰] {w}: API 서버에 인증할 수 있는 토큰이 들어 있다")
print(f"확인할 항목 {n}건")

#!/usr/bin/env bash
# Reproduce only in the dedicated synthetic lab; always restore the corrected rule.
set -Eeuo pipefail
cd "$(dirname "$0")/.."
export DOCKER_HOST="${DOCKER_HOST:-unix:///run/user/1000/docker.sock}"
base="http://127.0.0.1:${PROMETHEUS_HOST_PORT:-19093}"
project=rikkei-ss15-bai03
python3 -c 'from pathlib import Path;s=Path("prometheus/alert_rules.yml").read_text();assert " > 85" in s and "for: 5m" in s'
corrected=$(mktemp)
cp prometheus/alert_rules.yml "$corrected"
restore() { rc=$?; trap - EXIT INT TERM; cp "$corrected" prometheus/alert_rules.yml; rm -f "$corrected"; curl -fsS -X POST "$base/-/reload" >/dev/null 2>&1 || true; exit "$rc"; }
trap restore EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
docker compose -p "$project" config -q
docker compose -p "$project" up -d
for ((n=0;n<45;n++)); do curl -fsS "$base/-/ready" >/dev/null 2>&1 && break; sleep 1; done
docker exec rikkei-ss15-bai03-cpu-exporter node -e 'fetch("http://127.0.0.1:9100/control?utilization=0.5",{method:"POST"}).then(r=>{if(!r.ok)process.exit(1)})'
cp prometheus/baseline/alert_rules.yml prometheus/alert_rules.yml
docker exec rikkei-ss15-bai03-prometheus promtool check rules /etc/prometheus/alert_rules.yml
curl -fsS -X POST "$base/-/reload" >/dev/null
python3 - <<'PY'
import json,os,time,urllib.request,urllib.parse
from pathlib import Path
base='http://127.0.0.1:'+os.environ.get('PROMETHEUS_HOST_PORT','19093')
q='100 - (avg by(instance) (rate(node_cpu_seconds_total{mode="idle"}[1m])) * 100)'
for _ in range(36):
 with urllib.request.urlopen(base+'/api/v1/alerts',timeout=10) as r:a=json.load(r)
 with urllib.request.urlopen(base+'/api/v1/query?'+urllib.parse.urlencode({'query':q}),timeout=10) as r:v=json.load(r)
 if any(x['state']=='firing' and x['labels'].get('alertname')=='HighCPUUsage' for x in a['data']['alerts']) and v['data']['result'] and 40<float(v['data']['result'][0]['value'][1])<60:
  Path('docs/evidence/original-runtime-alert.json').write_text(json.dumps(a,indent=2)+'\n');Path('docs/evidence/original-runtime-cpu-query.json').write_text(json.dumps(v,indent=2)+'\n');break
 time.sleep(5)
else:raise TimeoutError('Original alert did not fire in the bounded time')
PY
cp "$corrected" prometheus/alert_rules.yml
docker exec rikkei-ss15-bai03-prometheus promtool check rules /etc/prometheus/alert_rules.yml
curl -fsS -X POST "$base/-/reload" >/dev/null
python3 scripts/verify-runtime-alerting.py

#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
export DOCKER_HOST="${DOCKER_HOST:-unix:///run/user/1000/docker.sock}"
container=rikkei-ss15-bai03-prometheus
out=docs/evidence
mkdir -p "$out"
python3 - <<'PY'
from pathlib import Path
s=Path('prometheus/alert_rules.yml').read_text()
assert ' > 85' in s and 'for: 5m' in s and '[1m]' in s and '>=' not in s and 'keep_firing_for' not in s
PY
docker exec "$container" promtool check rules /etc/prometheus/baseline/alert_rules.yml 2>&1 | tee "$out/original-rule-validation.txt"
docker exec "$container" promtool check rules /etc/prometheus/alert_rules.yml 2>&1 | tee "$out/corrected-rule-validation.txt"
for name in original-alert corrected-alert alert-expression; do
 docker exec -w /etc/prometheus/tests "$container" promtool test rules "$name.test.yml" 2>&1 | tee "$out/$name-test-results.txt"
done

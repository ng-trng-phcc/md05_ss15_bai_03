#!/usr/bin/env bash
# Shows saved actual Prometheus/promtool evidence; user selects terminal regions.
set -euo pipefail
cd "$(dirname "$0")/.."
out=homework/session_15/exercise_03
mkdir -p "$out"
command -v grim >/dev/null; command -v slurp >/dev/null
capture() { local f="$1" g; printf '\nPress Enter and select only the terminal output for %s (exclude the desktop bar).\n' "$f"; read -r; g=$(slurp); [[ -n "$g" ]]; grim -g "$g" "$out/$f"; }
clear; printf 'Original rule:\n\n'; cat prometheus/baseline/alert_rules.yml
capture 01_original_high_cpu_alert_rule.png
clear
python3 - <<'PY'
import json
q=json.load(open('docs/evidence/original-runtime-cpu-query.json'));a=json.load(open('docs/evidence/original-runtime-alert.json'))
print('Actual synthetic CPU query:',json.dumps(q));print('Actual original runtime alert:',json.dumps(a))
PY
capture 02_original_false_alarm_reproduced.png
clear; printf 'Corrected rule:\n\n'; cat prometheus/alert_rules.yml
capture 03_corrected_high_cpu_alert_rule.png
clear; cat docs/evidence/corrected-rule-validation.txt
capture 04_promtool_check_rules_success.png
clear; printf 'Actual original alert tests:\n'; cat docs/evidence/original-alert-test-results.txt; python3 - <<'PY'
import yaml
x=yaml.safe_load(open('prometheus/tests/original-alert.test.yml'));print('\nActual fixture scenarios:');[print('-',t['name']) for t in x['tests']]
PY
capture 05_original_alert_behavior_tests.png
clear
python3 - <<'PY'
import yaml
x=yaml.safe_load(open('prometheus/tests/corrected-alert.test.yml'))
for t in x['tests']:
 print('\nScenario:',t['name']); print('Interval:',t['interval']); print('Alert assertions:',[(a['eval_time'],[b['exp_labels']['instance'] for b in a['exp_alerts']]) for a in t['alert_rule_test']])
PY
capture 06_corrected_alert_test_definitions.png
clear
python3 - <<'PY'
import json
x=json.load(open('docs/evidence/temporary-spike-state-transitions.json'))['transitions'];p=next(i for i,s in enumerate(x) if 'pending' in s['states']);
for name,s in [('normal',x[0]),('pending',x[p]),('recovered',x[-1])]:print(name,'time:',s['timestamp_unix'],'CPU:',s['cpu_percent'],'alert states:',s['states'])
print('Any firing observed:',any('firing' in s['states'] for s in x))
PY
capture 07_temporary_cpu_spike_suppressed.png
clear
python3 - <<'PY'
import yaml
x=yaml.safe_load(open('prometheus/tests/corrected-alert.test.yml'));t=next(t for t in x['tests'] if t['name']=='sustained high and instance isolation');print('Virtual-time promtool fixture:',t['name']);print('Inputs:',[(s['series'],s['values']) for s in t['input_series']]);print('Evaluations:',t['alert_rule_test'])
PY
printf '\nActual promtool result:\n'; cat docs/evidence/corrected-alert-test-results.txt
capture 08_sustained_high_cpu_firing_verified.png
clear
python3 - <<'PY'
import yaml
x=yaml.safe_load(open('prometheus/tests/corrected-alert.test.yml'));t=next(t for t in x['tests'] if t['name'].startswith('temporary spike'));print('Virtual-time fixture:',t['name']);print('Evaluations:',t['alert_rule_test']);print('Threshold expression assertions:',[(a['eval_time'],a['exp_samples']) for a in t['promql_expr_test']])
PY
printf '\nActual promtool result:\n'; cat docs/evidence/corrected-alert-test-results.txt
capture 09_alert_pending_duration_reset.png
clear
python3 - <<'PY'
import json
x=json.load(open('docs/evidence/runtime-rules.json'))['data']['groups'];
for g in x:
 for r in g['rules']:print('Group:',g['name'],'interval:',g['interval'],'Rule:',r['name'],'expression:',r['query'],'duration:',r['duration'],'health:',r['health'],'state:',r['state'])
PY
capture 10_corrected_alert_runtime_loaded.png
clear
python3 - <<'PY'
import json
x=json.load(open('docs/evidence/corrected-normal-cpu-alert.json'));print('Actual synthetic CPU percentage:',x['cpu_percent']);print('Alert states:',x['states']);print('Actual API response:',json.dumps(x['alerts']))
PY
capture 11_normal_cpu_alert_inactive.png
clear; cat docs/evidence/reload-verification.txt
capture 12_prometheus_configuration_reload.png
clear
for f in original-alert corrected-alert alert-expression; do printf '\n%s:\n' "$f"; cat "docs/evidence/$f-test-results.txt"; done
capture 13_promtool_alert_tests_passed.png
clear; cat docs/evidence/verification-summary.txt
capture 14_false_alarm_reduction_verified.png
sha256sum "$out"/*.png > "$out/SHA256SUMS"
printf '\nAll selected terminal evidence saved.\n'

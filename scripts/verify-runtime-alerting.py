#!/usr/bin/env python3
"""Verify normal, pending spike and recovery using the isolated synthetic exporter."""
import json,os,subprocess,time,urllib.parse,urllib.request
from pathlib import Path
p=Path('docs/evidence');p.mkdir(parents=True,exist_ok=True)
base='http://127.0.0.1:'+os.environ.get('PROMETHEUS_HOST_PORT','19093')
q='100 - (avg by(instance) (rate(node_cpu_seconds_total{mode="idle"}[1m])) * 100)'
def get(path,params=None):
 with urllib.request.urlopen(base+path+('?' + urllib.parse.urlencode(params) if params else ''),timeout=10) as r:return json.load(r)
def control(v):
 env=os.environ.copy();env.setdefault('DOCKER_HOST','unix:///run/user/1000/docker.sock')
 return subprocess.check_output(['docker','exec','rikkei-ss15-bai03-cpu-exporter','node','-e',f'fetch("http://127.0.0.1:9100/control?utilization={v}",{{method:"POST"}}).then(r=>r.text()).then(console.log)'],env=env,text=True,timeout=10).strip()
def snapshot():
 a=get('/api/v1/alerts');v=get('/api/v1/query',{'query':q}); states=[x['state'] for x in a['data']['alerts'] if x['labels'].get('alertname')=='HighCPUUsage'];vals=[float(x['value'][1]) for x in v['data']['result']];return {'timestamp_unix':time.time(),'states':states,'cpu_percent':vals,'alerts':a}
def until(predicate,limit,log):
 deadline=time.monotonic()+limit
 while time.monotonic()<deadline:
  s=snapshot();log.append(s);print(json.dumps({'time':s['timestamp_unix'],'states':s['states'],'cpu':s['cpu_percent']}),flush=True)
  if 'firing' in s['states']:raise RuntimeError('Unexpected firing under corrected rule')
  if predicate(s):return s
  time.sleep(5)
 raise TimeoutError('State did not arrive before bounded timeout')
log=[]
try:
 control(0.5)
 normal=until(lambda x:x['cpu_percent'] and 40<x['cpu_percent'][0]<60 and not x['states'],120,log)
 (p/'corrected-normal-cpu-alert.json').write_text(json.dumps(normal,indent=2)+'\n')
 rules=get('/api/v1/rules',{'type':'alert'}); groups=rules['data']['groups']; rule=next(r for g in groups for r in g['rules'] if r['name']=='HighCPUUsage');assert rule['duration']==300 and '> 85' in rule['query'] and rule['health']=='ok'
 control(0.95);until(lambda x:'pending' in x['states'] and x['cpu_percent'] and x['cpu_percent'][0]>85,180,log)
 control(0.5);until(lambda x:not x['states'] and x['cpu_percent'] and x['cpu_percent'][0]<=85,180,log)
 (p/'temporary-spike-state-transitions.json').write_text(json.dumps({'transitions':log,'rule':rule,'synthetic':True},indent=2)+'\n')
 print('Normal inactive, spike pending without firing, recovery inactive: verified',flush=True)
finally:control(0.5)

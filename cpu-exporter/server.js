"use strict";
// Synthetic cumulative CPU counters; no host CPU metrics or load are used.
const http = require("http");
let utilization = 0.5, idle = 0, user = 0, last = process.hrtime.bigint();
function advance() { const now = process.hrtime.bigint(); const dt = Number(now-last)/1e9; idle += dt*(1-utilization); user += dt*utilization; last=now; }
http.createServer((req,res)=>{
  const url=new URL(req.url,"http://cpu-exporter:9100");
  if (url.pathname==="/metrics") { advance(); res.writeHead(200,{"Content-Type":"text/plain; version=0.0.4"}); res.end(`# HELP node_cpu_seconds_total Synthetic CPU seconds in this isolated lab.\n# TYPE node_cpu_seconds_total counter\nnode_cpu_seconds_total{cpu="0",mode="idle"} ${idle}\nnode_cpu_seconds_total{cpu="0",mode="user"} ${user}\n`); return; }
  if (url.pathname==="/control" && req.method==="POST") { const n=Number(url.searchParams.get("utilization")); if (!Number.isFinite(n)||n<0||n>1||!url.searchParams.has("utilization")) {res.writeHead(400);res.end("invalid");return;} advance(); utilization=n; res.writeHead(200,{"Content-Type":"application/json"}); res.end(JSON.stringify({synthetic_utilization:utilization})); return; }
  res.writeHead(404);res.end("not found");
}).listen(9100,"0.0.0.0");

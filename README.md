# Session 15 — Bài 03: Giảm cảnh báo CPU giả

Lab cô lập dùng Prometheus v3.5.0 trên Docker rootless. Exporter Node.js tạo counter CPU **tổng hợp**, không đo hay gây tải CPU máy thật. Cấu hình kế thừa pattern 15s của SS15 bài 02 (commit `5d87262268e90b89c9ca5045d0c16cfcaac7a8aa`); DNS và hình thức tách project tham khảo SS15 bài 01 (`ad1dd7f9d6ebaf098aef8a23c36bb63783ede50f`). SS13 bài 03 (`e194cd9cda3b621123df9218e2ce14ee989330b4`) dùng Node Exporter thật; bài này dùng fixture tổng hợp để điều khiển an toàn.

Luật gốc [alert_rules.yml](docs/legacy/alert_rules.yml):

```yaml
groups:
  - name: CPU_Alerts
    rules:
      - alert: HighCPUUsage
        expr: 100 - (avg by(instance) (rate(node_cpu_seconds_total{mode="idle"}[1m])) * 100) > 20
        for: 10s
        labels:
          severity: warning
        annotations:
          summary: "High CPU usage detected"
```

Ngưỡng `> 20` và `for: 10s`: CPU bình thường có thể vượt 20%, và một đợt ngắn có thể trở thành firing. Luật cuối [prometheus/alert_rules.yml](prometheus/alert_rules.yml) giữ nguyên group, alert, nhãn và biểu thức, chỉ đổi ngưỡng thành **`> 85`** và thời gian chờ thành **`5m`**:

```yaml
groups:
  - name: CPU_Alerts
    rules:
      - alert: HighCPUUsage
        expr: 100 - (avg by(instance) (rate(node_cpu_seconds_total{mode="idle"}[1m])) * 100) > 85
        for: 5m
        labels:
          severity: warning
        annotations:
          summary: "High CPU usage detected"
```

`node_cpu_seconds_total` là counter thời gian CPU; chọn `mode="idle"`, tính `rate(...[1m])`, lấy trung bình theo instance qua các core, nhân 100 và lấy 100 trừ phần trăm idle để tính non-idle. Đây là định nghĩa theo đề bài; I/O wait hay steal có thể được xử lý khác trong định nghĩa khác. `> 85` loại đúng 85%, không phải `>=`.

Khi biểu thức đúng, alert chuyển **inactive → pending → firing** sau ít nhất 5 phút liên tục tại lần đánh giá phù hợp. Điều kiện sai sẽ xóa pending hoặc firing và đặt lại thời gian chờ; không có dữ liệu không đồng nghĩa hệ thống khỏe. Cửa sổ `rate` 1 phút tính mức CPU; `for` 5 phút yêu cầu điều kiện tồn tại liên tục. Evaluation 15s không phải thời gian chờ; firing xảy ra tại lần đánh giá thích hợp. Ngưỡng cao và chờ lâu giảm cảnh báo phiền, nhưng có thể chậm phát hiện sự cố thật.

`promtool` v3.5.0 xác thực cú pháp và các kiểm thử thời gian ảo: baseline 50% firing, low/moderate và đúng 85% không firing theo luật mới; spike ngắn, sustained high, recovery, reset pending, nhiều instance và nhiều core được kiểm thử bằng counter tăng thật trong fixture. Live lab đã chứng minh luật cũ firing tại CPU tổng hợp khoảng 50%, reload HTTP 200, luật mới inactive ở mức thường, spike vào pending rồi về inactive mà không firing. Firing đủ 5 phút được chứng minh bằng **promtool thời gian ảo**; không chạy thử live đủ thời lượng. Prometheus tạo alert, Alertmanager chịu trách nhiệm route/group/dedup/notification; không kiểm tra gửi email.

| Kịch bản kiểm thử | Luật gốc | Luật sửa |
|---|---|---|
| CPU thấp khoảng 10% | Không firing | Không firing |
| CPU khoảng 50% kéo dài | Firing | Không firing |
| CPU đúng 85% | Firing | Không firing |
| Spike 95% ngắn | Firing trong fixture | Không firing; live vào pending rồi clear |
| 95% duy trì đủ thời gian | Firing | Firing sau 5m tại lần evaluation thích hợp |
| CPU phục hồi | Clear | Clear; pending được reset |

## Chạy và kiểm tra

```bash
export DOCKER_HOST=unix:///run/user/1000/docker.sock
docker compose -p rikkei-ss15-bai03 up -d
./scripts/verify-alert-rules.sh
./scripts/verify-runtime-alerting.sh
docker compose -p rikkei-ss15-bai03 stop
```

Runtime script chỉ thao tác project lab, tạm nạp luật baseline và khôi phục luật 85% khi thoát; không chạy trên stack production. Prometheus chỉ bind loopback `127.0.0.1:19093`, exporter chỉ trong network riêng. Volume dữ liệu được giữ sau `stop`.

Chi tiết: [nghiên cứu](docs/research-notes.md), [phân tích](docs/alert-rule-optimization.md), [test](docs/alert-behavior-test-report.md), [runtime](docs/runtime-alert-verification.md), [xác minh](docs/verification-results.md), [lệnh](homework/session_15/exercise_03/linux_commands.txt). Bằng chứng gồm 14 ảnh terminal do người dùng chọn vùng bằng `grim`/`slurp`, cùng [SHA-256](homework/session_15/exercise_03/SHA256SUMS).

## Bằng chứng

![Rule gốc](homework/session_15/exercise_03/01_original_high_cpu_alert_rule.png)

![Rule đã sửa](homework/session_15/exercise_03/03_corrected_high_cpu_alert_rule.png)

![Spike được kiểm tra](homework/session_15/exercise_03/07_temporary_cpu_spike_suppressed.png)

![Promtool sustained CPU thời gian ảo](homework/session_15/exercise_03/08_sustained_high_cpu_firing_verified.png)

![Kiểm thử thành công](homework/session_15/exercise_03/13_promtool_alert_tests_passed.png)

Các ảnh còn lại: [01](homework/session_15/exercise_03/01_original_high_cpu_alert_rule.png), [02](homework/session_15/exercise_03/02_original_false_alarm_reproduced.png), [03](homework/session_15/exercise_03/03_corrected_high_cpu_alert_rule.png), [04](homework/session_15/exercise_03/04_promtool_check_rules_success.png), [05](homework/session_15/exercise_03/05_original_alert_behavior_tests.png), [06](homework/session_15/exercise_03/06_corrected_alert_test_definitions.png), [07](homework/session_15/exercise_03/07_temporary_cpu_spike_suppressed.png), [08](homework/session_15/exercise_03/08_sustained_high_cpu_firing_verified.png), [09](homework/session_15/exercise_03/09_alert_pending_duration_reset.png), [10](homework/session_15/exercise_03/10_corrected_alert_runtime_loaded.png), [11](homework/session_15/exercise_03/11_normal_cpu_alert_inactive.png), [12](homework/session_15/exercise_03/12_prometheus_configuration_reload.png), [13](homework/session_15/exercise_03/13_promtool_alert_tests_passed.png), [14](homework/session_15/exercise_03/14_false_alarm_reduction_verified.png).

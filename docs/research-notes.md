# Tài liệu chính thức

- [Alerting rules](https://prometheus.io/docs/prometheus/latest/configuration/alerting_rules/): biểu thức quyết định chuỗi alert; `for` yêu cầu điều kiện liên tục qua các lần đánh giá trước khi firing.
- [Unit testing rules](https://prometheus.io/docs/prometheus/latest/configuration/unit_testing_rules/): promtool đánh giá fixture counter và kỳ vọng alert tại thời gian ảo; không cần tải CPU vật lý.
- [Recording rules](https://prometheus.io/docs/prometheus/latest/configuration/recording_rules/) và [configuration](https://prometheus.io/docs/prometheus/latest/configuration/configuration/): nhóm rule kế thừa evaluation interval nếu không ghi đè.
- [PromQL functions](https://prometheus.io/docs/prometheus/latest/querying/functions/) và [operators](https://prometheus.io/docs/prometheus/latest/querying/operators/): `rate` ước lượng tốc độ tăng counter trên cửa sổ 1m; `> 85` là so sánh nghiêm ngặt.
- [Management API](https://prometheus.io/docs/prometheus/latest/management_api/) và [HTTP API](https://prometheus.io/docs/prometheus/latest/querying/api/): lifecycle reload bật tường minh, rules/alerts/query cung cấp quan sát thực tế.
- [Alertmanager](https://prometheus.io/docs/alerting/latest/alertmanager/) xử lý route, group, deduplicate, silence và notification; Prometheus tạo trạng thái alert. Không thực hiện email.
- [Node Exporter](https://github.com/prometheus/node_exporter) là nguồn metric CPU thật; lab này dùng exporter tổng hợp riêng, không đo hoặc tạo tải CPU vật lý.

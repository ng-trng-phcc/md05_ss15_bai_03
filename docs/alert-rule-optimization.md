# Phân tích tối ưu rule

Luật gốc trong `legacy/alert_rules.yml` dùng `> 20`, `for: 10s`; mức CPU bình thường có thể kích hoạt, và evaluation 15s khiến firing ở lần đánh giá phù hợp sau thời gian chờ, không nhất thiết đúng giây thứ 10. Hai file gốc và sửa đều hợp lệ về cú pháp; đây là vấn đề độ nhạy, không phải YAML lỗi.

Luật cuối giữ nguyên `100 - (avg by(instance) (rate(node_cpu_seconds_total{mode="idle"}[1m])) * 100)`, đổi duy nhất ngưỡng thành `> 85` và thời gian chờ thành `5m`. Đúng 85% không thỏa. Thời gian chờ phải liên tục và được reset khi điều kiện sai. Rate 1m là cửa sổ tính tốc độ counter, `for` là yêu cầu thời gian duy trì; hai khái niệm khác nhau.

Chỉ số non-idle là phần bù idle và có thể khác định nghĩa loại I/O wait hoặc steal. Ngưỡng và delay cao hơn giảm nguy cơ báo giả nhưng tăng thời gian phát hiện, không bảo đảm loại bỏ mọi báo giả. Thiếu metric không chứng minh hệ thống khỏe. Không thay đổi Alertmanager hay kiểm tra email; repeat_interval, group_wait, group_interval và routing là cấu hình Alertmanager riêng.

# Xác minh runtime cô lập

Exporter tổng hợp tăng counter theo thời gian monotonic, điều khiển utilization trong network riêng; không phải CPU workstation. Dưới cấu hình gốc, API ghi alert `firing` với instance `cpu-exporter:9100`, severity `warning`, CPU tổng hợp truy vấn `50.00205712555556%`. Điều kiện và pending 10s được kiểm tra tại chu kỳ evaluation 15s.

Reload lifecycle trả HTTP 200; ID và StartedAt Prometheus không đổi. Rules API sau reload ghi `>85`, duration 300s, health ok, state inactive; target UP. Khi bình thường CPU khoảng `50.000%` và alert list rỗng. Khi chuyển exporter lên 95%, quan sát thực tại Unix timestamp `1798312160.513`: CPU tính từ rate `85.125%`, state pending. Sau khi trả exporter về 50%, tại `1798312190.668` CPU `75.103%`, alert list rỗng. Không quan sát firing trong chuỗi spike; độ trễ clearing phản ánh rate window và evaluation.

Không chạy live đủ 5 phút; sustained firing được chứng minh bằng promtool thời gian ảo. Không cấu hình Alertmanager hay SMTP và không gửi email. Các API response được lưu ở `evidence/`.

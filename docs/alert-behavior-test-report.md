# Kiểm thử hành vi bằng promtool

Promtool 3.5.0 chạy fixture counter tăng liên tục với bước và evaluation 15s. Mức idle tăng 13.5, 7.5, 2.25, 1.5 và 0.75 giây mỗi 15s tương ứng lần lượt khoảng 10%, 50%, 85%, 90% và 95% non-idle. Nhóm rule không ghi đè evaluation interval.

| Kịch bản | Luật gốc | Luật sửa |
|---|---|---|
| 10% | Không firing | Không firing |
| 50% kéo dài | Firing | Không firing |
| Đúng 85% | Firing trong fixture 85% | Biểu thức trả đúng 85, phép `>85` trả vector rỗng; không firing |
| Spike ngắn | Firing trong fixture spike ngắn, sau đó clear | Không firing; live có pending rồi inactive |
| 95% kéo dài | Firing trong fixture 95% | Không firing ở 5m; firing tại 5m15s trong fixture |
| Phục hồi | Firing ngừng sau spike trong fixture | Firing ngừng khi điều kiện sai |

Fixture còn xác minh pending reset giữa hai đợt, chỉ instance nóng firing, và trung bình hai core có utilization khoảng 50%. PromQL xác minh chính xác 85 và vector rỗng với `>85`. Giá trị multi-core được promtool tính `50.00000000000001` do số thực; kỳ vọng được đặt theo giá trị thực này, không làm yếu kiểm thử. Thời điểm spike được kiểm tra qua chính biểu thức rolling 1m, không giả định counter đổi là rate đổi tức thời.

Kiểm thử sustained firing sử dụng thời gian ảo promtool, không phải đo CPU thật hay chạy live 5 phút. Kết quả gốc lưu tại `docs/evidence/*-test-results.txt`.

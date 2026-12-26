# Kết quả xác minh

| Kiểm tra | Thực tế | Kết quả |
|---|---|---|
| Rule cũ và mới | promtool check rules thành công | PASS |
| Original 50% | promtool và runtime firing | PASS |
| 10%, 50%, đúng 85% | promtool không firing với luật mới, 85 chính xác | PASS |
| Spike ngắn | promtool không firing; runtime pending rồi inactive | PASS |
| High liên tục | promtool thời gian ảo firing sau 5m tại evaluation 5m15s | PASS |
| Reset và recovery | promtool kiểm tra các thời điểm trước/sau; runtime clear | PASS |
| Instance và nhiều core | promtool xác minh nhãn và trung bình | PASS |
| Reload runtime | HTTP 200, container ID và StartedAt không đổi | PASS |
| Target và rule | target UP, rule health ok, >85 / 300s / interval 15s | PASS |
| Firing live 5 phút | Không thực hiện; promtool thời gian ảo thay thế | KHÔNG THỰC HIỆN |
| Email | Ngoài phạm vi | KHÔNG THỰC HIỆN |
| Ảnh | 14 ảnh thực, SHA-256 khớp | PASS |

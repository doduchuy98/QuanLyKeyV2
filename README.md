# HiTV Admin 1.0.2 — Fullscreen

Ứng dụng iOS tải HTML nội bộ, không mở website Apps Script trong WebView. Không có thanh địa chỉ Safari hoặc banner Google HTML Service. Status bar iOS và safe area được giữ lại. Giao diện dựa trên Index.html tiếng Việt đã cung cấp trước đó; thay google.script.run bằng native bridge URLSession. Không nhúng KEY Admin. Không cần Vercel.

## Build
1. Giải nén và đưa tất cả tệp (bao gồm codemagic.yaml ở thư mục gốc) lên repository GitHub riêng tư, thay mã nguồn v1.0.1.
2. Trong Codemagic chọn repo, nhánh main, cấu hình YAML, workflow HiTV Admin v1.0.2 Fullscreen. Chọn bản ký Ad Hoc nếu có chứng chỉ và profile hợp lệ cho thiết bị. Bản unsigned cần ký hợp lệ trước khi cài.
3. Start new build, tải IPA từ Artifacts. Bundle ID com.hitv.admin, iOS 15.4 trở lên (HTML dialog).
4. Đăng nhập bằng KEY Admin hiện tại; nếu báo lỗi API, kiểm tra Apps Script /exec được triển khai Execute as Me, Who has access Anyone, và Code.gs có doPost nhận JSON. Không cần sửa Index.html trên Apps Script. Chỉ thay backend nếu chưa có doPost tương thích. Không gửi KEY Admin cho người khác.

## Thay URL API
Sửa endpoint trong HiTVAdmin/AdminBridge.swift. Không cần sửa frontend nếu backend và API không đổi.

## Giới hạn
HTML được đóng gói nên chỉnh giao diện cần build IPA lại. Dữ liệu và các thao tác cấp KEY vẫn lấy trực tiếp từ API. Đăng nhập lại khi khởi động mới/tải lại trang. Không có push APNs. Chưa kiểm thử trên Xcode/Codemagic hay iPhone thật; chỉ kiểm tra tĩnh tại môi trường Linux. Không thực hiện yêu cầu quản trị lên API thật.

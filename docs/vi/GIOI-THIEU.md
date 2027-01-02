# Giới thiệu

## HiTechCloud Mail cho HarmonyOS là gì

Đây là ứng dụng thư cho HarmonyOS 5 trở lên. Giao diện viết bằng ArkTS và ArkUI, là ngôn ngữ và bộ giao diện của HarmonyOS. Phần xử lý thư là một lõi viết bằng Rust, dùng chung với HiTechCloud Mail cho máy tính, Android và iOS.

Bản mô tả trong tài liệu này là 1.1.0.

## Trạng thái hiện tại

Bạn cần biết ba điều trước khi đọc tiếp:

- **Chưa chạy trên thiết bị.** Ứng dụng dựng được và phần cầu nối có 28 bài kiểm thử tự động. Chưa ai mở ứng dụng trên điện thoại hay máy ảo HarmonyOS. Hãy coi mọi tính năng là chưa kiểm chứng.
- **Gói cài chưa ký.** Thiết bị HarmonyOS chỉ cài ứng dụng đã ký. Hiện chỉ nhà phát triển có tài khoản Huawei mới tự ký và thử được.
- **Không có ảnh chụp.** Vì chưa chạy trên máy, các hình màn hình là sơ đồ vẽ lại từ mã nguồn.

## Dành cho ai

| Bạn là | Nên làm gì lúc này |
| --- | --- |
| Nhà phát triển HarmonyOS | Dựng, ký, chạy thử theo [Triển khai](TRIEN-KHAI.md) và báo kết quả |
| Đội kỹ thuật muốn đánh giá | Đọc mã nguồn và [tài liệu kỹ thuật](KY-THUAT.md) |
| Người dùng HarmonyOS NEXT | Chờ bản đã ký |
| Người dùng EMUI, HarmonyOS 4 trở về trước | Dùng [bản Android](https://github.com/hitechcloudvn/hitechcloud-mail-android/releases) |

## Tính năng đã viết

### Đọc và sắp xếp

- Nhiều tài khoản, xem riêng hoặc chung trong Tất cả hộp thư đến.
- Tìm thư bằng từ khoá kiểu Gmail, hoặc bằng các nút sẵn: chưa đọc, có gắn sao, có tệp đính kèm, theo thời gian, trên 5 MB.
- Xong, xoá, gắn sao, đánh dấu đã đọc, báo thư rác, chuyển thư mục. Làm được cho nhiều cuộc trò chuyện cùng lúc.
- Hoàn tác trong 7 giây sau khi một thao tác đưa thư ra khỏi danh sách.
- Gom thư theo người gửi, nếu bạn bật.
- Hoãn thư đến một thời điểm, hoặc nhắc khi chưa ai trả lời. Thư chờ trả lời có hộp riêng, kèm giờ nhắc.
- Dấu quan trọng cạnh thư người gửi đánh dấu mức quan trọng cao.
- Huỷ đăng ký nhận thư bằng một lần bấm, khi danh sách hỗ trợ.
- Bộ lọc tự xử lý thư mới.
- Người gác cổng giữ thư đầu tiên của người lạ để bạn quyết định.
- Ghi chú riêng cho từng cuộc trò chuyện.
- Mã đăng nhập trong thư hiện lên trên cùng để sao chép.

### Viết và gửi

- Trả lời, trả lời tất cả, chuyển tiếp, tệp đính kèm tối đa 25 MB.
- Gợi ý người nhận, chữ ký, địa chỉ gửi khác, mẫu thư, thư nháp.
- Hoàn tác gửi, gửi sau, nhắc khi quên tệp đính kèm.
- Gửi thư với mức quan trọng cao.

### Bảo mật

- Thư lưu trên máy được mã hoá. Mật khẩu nằm trong Asset Store, kho bảo mật của hệ thống.
- Thư HTML hiện trong khung không chạy mã JavaScript.
- Kiểm tra chữ ký S/MIME và OpenPGP, là hai chuẩn ký và mã hoá thư.
- Ký và mã hoá thư gửi bằng chứng thư S/MIME của bạn.
- Khi tắt tự tải hình ảnh, bạn vẫn cho phép riêng từng người gửi hoặc tên miền.
- Logo người gửi đã xác minh (BIMI), chỉ hiện khi thư qua kiểm tra tên miền.

## Tài khoản dùng được

| Tài khoản | Cách đăng nhập | Tình trạng |
| --- | --- | --- |
| Gmail | Mật khẩu ứng dụng | Qua IMAP và SMTP |
| Gmail, Google Workspace | Trang của Google, qua HiTechCloud ID | Chờ HiTechCloud mở |
| Outlook, Microsoft 365 | Trang của Microsoft, qua HiTechCloud ID | Chờ HiTechCloud mở |
| iCloud, Yahoo | Mật khẩu ứng dụng | Qua IMAP và SMTP |
| Thư công ty, máy chủ riêng | Mật khẩu hộp thư | Tự tìm máy chủ hoặc nhập tay |

Microsoft không nhận mật khẩu qua IMAP. Tài khoản Microsoft vì vậy phải chờ cách đăng nhập qua HiTechCloud ID.

## Giới hạn

- Chưa có thông báo thư mới và chưa kiểm tra thư khi ứng dụng đóng.
- Thư hoãn chỉ quay lại, thư hẹn giờ chỉ được gửi khi ứng dụng mở.
- Soạn thư chỉ có chữ thường. Thư nháp có định dạng từ ứng dụng khác sẽ thành chữ thường nếu lưu lại ở đây.
- Hình ảnh trong thư tự tải theo mặc định. Bạn tắt được trong Cài đặt.
- Chưa có màn hình thêm khoá OpenPGP. Ứng dụng chỉ nhập được chứng thư S/MIME.
- Chỉ có tiếng Anh và tiếng Việt.
- Không có loại tài khoản JMAP, dù lõi thư hỗ trợ.

## Nguồn gốc và giấy phép

Lõi thư là **bản chỉnh sửa** của Nimbra, một dự án mã nguồn mở của Luan Gjokaj và cộng đồng Nimbra. HiTechCloud sửa đổi và đổi thương hiệu. Nhóm Nimbra không phát hành, không bảo trợ và không hỗ trợ ứng dụng này.

Phần giao diện và phần cầu nối do HiTechCloud viết. Toàn bộ dự án theo giấy phép GPL-3.0-or-later. Bạn được dùng, xem, sửa và phân phối lại theo đúng giấy phép. Tên và logo HiTechCloud là nhãn hiệu riêng. Xem [NOTICE](../../NOTICE) và [LICENSE](../../LICENSE).

## Liên hệ

- Mã nguồn, báo lỗi: [github.com/hitechcloudvn/hitechcloud-mail-harmony](https://github.com/hitechcloudvn/hitechcloud-mail-harmony)
- Hỗ trợ dịch vụ: [support.hitechcloud.vn](https://support.hitechcloud.vn)
- Trang chủ: [hitechcloud.vn](https://hitechcloud.vn)

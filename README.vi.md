# HiTechCloud Mail cho HarmonyOS

[English](README.md) · **Tiếng Việt**

Ứng dụng thư cho HarmonyOS 5 trở lên (HarmonyOS NEXT), viết bằng ArkTS và ArkUI, dùng chung lõi thư Rust
với HiTechCloud Mail trên máy tính, Android và iOS.

> **Giai đoạn đầu.** Ứng dụng dựng được nhưng chưa chạy thử trên thiết bị HarmonyOS nào, và các
> [bản phát hành](https://github.com/hitechcloudvn/hitechcloud-mail-harmony/releases) chưa được ký.
> Điện thoại Huawei chạy EMUI hoặc HarmonyOS 4 trở về trước dùng được ứng dụng Android: hãy cài
> [bản Android](https://github.com/hitechcloudvn/hitechcloud-mail-android/releases).

## Tính năng

- Tài khoản Google và Microsoft qua HiTechCloud ID (khi HiTechCloud mở cách đăng nhập này; trước lúc đó Gmail
  dùng mật khẩu ứng dụng), và tài khoản IMAP, SMTP tự tìm máy chủ từ địa chỉ.
- Tất cả hộp thư trong một danh sách, thư mục và tìm kiếm; thư được mã hoá trên máy.
- Xong, xoá, gắn sao, đánh dấu đã đọc, báo thư rác, chuyển thư mục; tạm ẩn và nhắc khi chưa ai trả lời; chặn
  người gửi; huỷ đăng ký nhận thư.
- Thư HTML hiển thị không chạy mã, không dùng mạng cho đến khi bạn tải ảnh.
- Logo thương hiệu đã xác minh (BIMI); kiểm tra chữ ký S/MIME và OpenPGP, xem được chứng chỉ.
- Chứng chỉ S/MIME của bạn để ký, mã hoá thư gửi và đọc thư mã hoá.
- Người gác cổng cho người lạ, bộ lọc, ghi chú riêng, xử lý nhiều cuộc trò chuyện cùng lúc.
- Soạn, trả lời, chuyển tiếp kèm tệp, chữ ký, gợi ý địa chỉ, mẫu thư, thư nháp, hoàn tác gửi và gửi sau.
- Tiếng Anh và tiếng Việt.

## Chưa có

Thông báo và kiểm tra thư trong nền (thư tạm ẩn quay lại và thư hẹn giờ được gửi khi bạn mở ứng dụng), định dạng
khi soạn thư, và một số phần bản Android đã có.

## Cài đặt

Mỗi bản phát hành có tệp HAP **chưa ký**. Thiết bị HarmonyOS chỉ cài ứng dụng đã ký, nên hiện bản này dành cho
nhà phát triển: hãy ký bằng tài khoản nhà phát triển Huawei trong DevEco Studio. Cách tự dựng ở
[docs/development.md](docs/development.md) (tiếng Anh).

## Quyền riêng tư

Thư chỉ đi giữa thiết bị và máy chủ thư của bạn. Mật khẩu nằm trong Asset Store của hệ thống, thư lưu trên máy được
mã hoá. Đăng nhập Google hoặc Microsoft đi qua HiTechCloud ID, nơi giữ phiên đăng nhập và cấp quyền truy cập ngắn
hạn cho ứng dụng. Không gửi số liệu sử dụng.

## HiTechCloud Mail trên mọi thiết bị

| Thiết bị | Tải về | Ngôn ngữ |
| --- | --- | --- |
| [Mac, Windows, Linux](https://github.com/hitechcloudvn/hitechcloud-mail-desktop) | [Trang phát hành](https://github.com/hitechcloudvn/hitechcloud-mail-desktop/releases/latest), hoặc [Homebrew](https://github.com/hitechcloudvn/homebrew-tap) | 26 |
| [Android](https://github.com/hitechcloudvn/hitechcloud-mail-android) | [Trang phát hành](https://github.com/hitechcloudvn/hitechcloud-mail-android/releases) | 26 |
| [iPhone và iPad](https://github.com/hitechcloudvn/hitechcloud-mail-ios) | [Trang phát hành](https://github.com/hitechcloudvn/hitechcloud-mail-ios/releases) | 26 |
| [HarmonyOS](https://github.com/hitechcloudvn/hitechcloud-mail-harmony) | [Trang phát hành](https://github.com/hitechcloudvn/hitechcloud-mail-harmony/releases) (chưa chạy thử trên máy thật) | Anh, Việt |

Tất cả dùng chung một [lõi thư](https://github.com/hitechcloudvn/hitechcloud-mail-desktop-core) viết bằng Rust.

## Giấy phép

GPL-3.0-or-later: xem [LICENSE](LICENSE) và [NOTICE](NOTICE).

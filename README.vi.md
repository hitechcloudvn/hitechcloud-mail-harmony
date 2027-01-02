<p align="center"><img src="docs/presentation/images/banner-vi.png" alt="HiTechCloud Mail cho HarmonyOS: Ứng dụng thư cho HarmonyOS 5 bằng ArkTS và ArkUI, chưa chạy thử trên máy thật"></p>

# HiTechCloud Mail cho HarmonyOS

[English](README.md) · **Tiếng Việt**

Ứng dụng email cho HarmonyOS NEXT, viết bằng ArkTS và ArkUI trên cùng lõi Rust với HiTechCloud Mail cho máy tính, Android và iOS. **Ứng dụng dựng được nhưng chưa ai chạy trên thiết bị HarmonyOS, và các bản phát hành chưa được ký.** Điện thoại dùng EMUI hoặc HarmonyOS 4 trở về trước nên cài [bản Android](https://github.com/hitechcloudvn/hitechcloud-mail-android/releases).

**Showcase**: [tính năng, luồng xử lý, thành phần](docs/presentation/SHOWCASE.vi.md) · **Bài giới thiệu**: [PowerPoint](docs/presentation/hitechcloud-mail-harmony-vi.pptx), [PDF](docs/presentation/hitechcloud-mail-harmony-vi.pdf)

**Tài liệu tiếng Việt**: [mục lục](docs/vi/README.md) · [giới thiệu](docs/vi/GIOI-THIEU.md) · [hướng dẫn sử dụng](docs/vi/HUONG-DAN-SU-DUNG.md) · [kỹ thuật](docs/vi/KY-THUAT.md) · [triển khai](docs/vi/TRIEN-KHAI.md) · **Bài trình bày đầy đủ**: [PowerPoint](docs/presentation/hitechcloud-mail-harmony-day-du-vi.pptx), [PDF](docs/presentation/hitechcloud-mail-harmony-day-du-vi.pdf) · [catalog](docs/presentation/hitechcloud-mail-harmony-catalog-vi.pdf) · [sổ tay](docs/presentation/hitechcloud-mail-harmony-so-tay-ky-thuat-vi.pdf)

<p align="center"><img src="docs/presentation/images/features-vi.png" alt="Phần đã viết xong: Gộp mọi hộp thư đến; Tạm ẩn và nhắc lại; S/MIME và OpenPGP; Xem HTML an toàn; Soạn thư; Người gác cổng, bộ lọc"></p>

## Cách hoạt động

<p align="center"><img src="docs/presentation/images/flow-vi.png" alt="Trang ArkUI → Mô-đun native → Lõi Rust → Nhà cung cấp thư"></p>

## Tính năng

- Tài khoản Google và Microsoft qua HiTechCloud ID (khi HiTechCloud mở cách đăng nhập này; trước lúc đó Gmail
  dùng mật khẩu ứng dụng), và tài khoản IMAP, SMTP tự tìm máy chủ từ địa chỉ.
- Thanh tìm kiếm ở đầu mỗi danh sách, hộp thư và tài khoản trong menu trượt từ bên trái, nút Soạn thư ở góc dưới
  bên phải.
- Tất cả hộp thư trong một danh sách, thư mục và tìm kiếm; thư được mã hoá trên máy.
- Xong, xoá, gắn sao, đánh dấu đã đọc, báo thư rác, chuyển thư mục; tạm ẩn và nhắc khi chưa ai trả lời; chặn
  người gửi; huỷ đăng ký nhận thư.
- Thư HTML hiển thị không chạy mã. Hình ảnh tự tải theo mặc định; khi bạn tắt Luôn tải hình ảnh, thư không dùng
  mạng cho đến khi bạn bấm tải.
- Logo thương hiệu đã xác minh (BIMI); kiểm tra chữ ký S/MIME và OpenPGP, xem được chứng chỉ.
- Chứng chỉ S/MIME của bạn để ký, mã hoá thư gửi và đọc thư mã hoá.
- Mức quan trọng cao: dấu trong danh sách và lựa chọn khi soạn; hộp Chờ trả lời cho thư đang chờ, kèm giờ nhắc.
- Khi tắt Luôn tải hình ảnh, bạn vẫn cho phép riêng từng người gửi hoặc tên miền; thư không vượt qua kiểm tra thì
  không được tự tải.
- Huỷ đăng ký nhận thư bằng một lần bấm, khi danh sách hỗ trợ.
- Gom thư theo người gửi nếu bạn bật: mỗi người hoặc dịch vụ một hàng.
- Người gác cổng cho người lạ, bộ lọc, ghi chú riêng, xử lý nhiều cuộc trò chuyện cùng lúc.
- Soạn, trả lời, chuyển tiếp kèm tệp, chữ ký, gợi ý địa chỉ, mẫu thư, thư nháp, hoàn tác gửi và gửi sau.
- Tiếng Anh và tiếng Việt.

## Chưa có

Thông báo và kiểm tra thư trong nền (thư tạm ẩn quay lại và thư hẹn giờ được gửi khi bạn mở ứng dụng), định dạng
khi soạn thư, và một số phần bản Android đã có.

## Cài đặt

Mỗi bản phát hành có tệp HAP **chưa ký**. Thiết bị HarmonyOS chỉ cài ứng dụng đã ký, nên hiện bản này dành cho
nhà phát triển. Cách dựng trên Linux không cần Docker, ký bằng chứng thư của bạn, cài bằng `hdc` và nộp AppGallery ở
[docs/vi/TRIEN-KHAI.md](docs/vi/TRIEN-KHAI.md).

Các hình và bài trình bày ở trên làm cho bản 0.5.0 trở về trước, chưa có phần mới của 1.1.0.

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

## Tài liệu dự án

[Giấy phép](LICENSE) · [Thông báo pháp lý](NOTICE) · [Chính sách bảo mật](SECURITY.md) · [Đóng góp](CONTRIBUTING.md) · [Quy tắc ứng xử](CODE_OF_CONDUCT.md) · [Hỗ trợ](SUPPORT.md) · [Nhật ký thay đổi](CHANGELOG.md)

<p align="center"><img src="images/banner-vi.png" alt="HiTechCloud Mail cho HarmonyOS"></p>

# Showcase: HiTechCloud Mail cho HarmonyOS

[English](SHOWCASE.md) · **Tiếng Việt** · [Về README](../../README.vi.md)

Ứng dụng thư cho HarmonyOS 5 bằng ArkTS và ArkUI, chưa chạy thử trên máy thật.

Tải về: [PowerPoint](hitechcloud-mail-harmony-vi.pptx) · [PDF](hitechcloud-mail-harmony-vi.pdf)

Bài trình bày đầy đủ: [PowerPoint](hitechcloud-mail-harmony-day-du-vi.pptx) · [PDF](hitechcloud-mail-harmony-day-du-vi.pdf) · [Catalog](hitechcloud-mail-harmony-catalog-vi.pdf) · [Sổ tay](hitechcloud-mail-harmony-so-tay-ky-thuat-vi.pdf) · [Tài liệu tiếng Việt](../vi/README.md)

## Có mặt trên HarmonyOS

| Trước đây | Với dự án này |
| --- | --- |
| HarmonyOS NEXT không chạy ứng dụng Android | Ứng dụng viết riêng cho nền tảng bằng ArkTS |
| Nền tảng mới phải viết lại lõi thư | Dùng lại lõi Rust của các ứng dụng khác |
| Mật khẩu nằm trong tệp của ứng dụng | Lưu trong Asset Store của hệ thống |

## Phần đã viết xong

<img src="images/features-vi.png" alt="Gộp mọi hộp thư đến; Tạm ẩn và nhắc lại; S/MIME và OpenPGP; Xem HTML an toàn; Soạn thư; Người gác cổng, bộ lọc">

Mới trong 1.1.0: mức quan trọng cao, hộp Chờ trả lời có giờ nhắc, tải hình ảnh cho riêng từng người gửi, huỷ đăng ký bằng một lần bấm, thêm nút tìm nhanh.

Các hình và tệp trình bày trên trang này làm cho bản 0.5.0 trở về trước, nên chưa có những phần đó.

## Các lớp ghép với nhau

<img src="images/flow-vi.png" alt="Trang ArkUI → Mô-đun native → Lõi Rust → Nhà cung cấp thư">

## Trong repo

| Thành phần | Nhiệm vụ |
| --- | --- |
| entry/ | Ứng dụng: các trang ArkTS và tài nguyên |
| native/ | Mô-đun Rust bọc lõi thư |
| scripts/ | Dựng mô-đun native và gói HAP |
| docs/development.md | Công cụ cần có và cách dựng |
| docs/vi/TRIEN-KHAI.md | Dựng trên Linux, ký, cài bằng hdc, nộp AppGallery |

## Dành cho lập trình viên

1. Đọc [Triển khai](../vi/TRIEN-KHAI.md) và cài bộ công cụ HarmonyOS
2. Dựng mô-đun native, sau đó dựng HAP
3. Ký bằng tài khoản nhà phát triển Huawei
4. Chạy trên máy HarmonyOS 5 và báo lại kết quả

```bash
gh repo clone hitechcloudvn/hitechcloud-mail-harmony
cd hitechcloud-mail-harmony

# public OpenHarmony SDK and hvigor, into .tools/
./scripts/setup-tools.sh
rustup target add {aarch64,x86_64}-unknown-linux-ohos

# mail engine as a native module, then the unsigned HAP
OHOS_NDK_HOME=.tools/sdk/20 ./scripts/build-native.sh
./scripts/build-hap.sh
```

## Những gì còn thiếu

- **Chưa chạy trên máy thật.** Hãy xem mọi tính năng ở đây là chưa kiểm chứng
- **Chưa có thông báo.** Cũng chưa kiểm tra trong nền: thư tạm ẩn, thư hẹn giờ chờ đến khi mở ứng dụng
- **Hình ảnh tự tải theo mặc định.** Tắt trong Cài đặt, mục Đọc thư, nếu bạn không muốn người gửi biết
- **Soạn thư dạng chữ thường.** Bản nháp có định dạng từ ứng dụng khác bị lưu lại thành chữ thường
- **Hai ngôn ngữ.** Chỉ có tiếng Anh và tiếng Việt

## Xem trước bài giới thiệu

[<img src="images/deck-vi.png" alt="Xem trước bài giới thiệu">](hitechcloud-mail-harmony-vi.pdf)

# Tài liệu kỹ thuật

Tài liệu này dành cho kỹ sư, viết theo mã nguồn bản 1.1.0. Các con số được đếm tại bản đó.

## Tổng quan kiến trúc

Ứng dụng có ba lớp:

```text
entry/                 Giao diện ArkTS, ArkUI
   |  Node-API (libhitechcloud_mail_harmony.so)
native/                Cầu nối Rust: đổi kiểu dữ liệu, đổi lỗi, chạy trên luồng riêng
   |  gọi hàm Rust
hitechcloud-mail-ffi   Lõi thư: tài khoản, thư, kho mã hoá, gửi, ký và mã hoá
   |  IMAP, SMTP, HTTPS
Máy chủ thư
```

Lõi quyết định mọi việc về thư. Cầu nối chỉ chuyển lời gọi và dữ liệu. Vì vậy, muốn đổi cách xử lý thư, hãy sửa ở [kho mã lõi](https://github.com/hitechcloudvn/hitechcloud-mail-desktop-core).

Lõi là bản chỉnh sửa của dự án mã nguồn mở Nimbra, theo GPL-3.0-or-later. Nhóm Nimbra không phát hành và không hỗ trợ ứng dụng này. Xem [NOTICE](../../NOTICE).

## Bản đồ mã nguồn

| Đường dẫn | Nội dung |
| --- | --- |
| `AppScope/app.json5` | Tên gói `vn.hitechcloud.mail`, số phiên bản |
| `build-profile.json5` | Phiên bản SDK, sản phẩm, kiểu dựng |
| `entry/src/main/module.json5` | Loại thiết bị, quyền, liên kết mở ứng dụng |
| `entry/src/main/ets/` | Mã giao diện, 6.918 dòng |
| `entry/src/main/cpp/types/` | `Index.d.ts`: khai báo kiểu cho cầu nối |
| `entry/src/main/resources/` | 318 chuỗi chữ mỗi thứ tiếng, màu sáng và tối, 31 biểu tượng |
| `native/src/` | Cầu nối, 3.458 dòng Rust, 105 hàm xuất ra |
| `scripts/` | Tải công cụ, dựng, soạn ghi chú phát hành |
| `.github/workflows/ci.yml` | Kiểm tra, dựng, phát hành |

### Giao diện

| Thư mục | Nội dung |
| --- | --- |
| `entryability/` | `EntryAbility.ets`: vòng đời ứng dụng, nhận liên kết đăng nhập và `mailto:` |
| `pages/` | 10 tệp: `Index`, `MailboxPage`, `ThreadPage`, `ComposePage`, `SettingsPage`, `AddAccountPage`, `FiltersPage`, `FoldersPage`, `GatekeeperPage`, `NotesPage` |
| `views/` | 10 thành phần dùng lại, như `HtmlView`, `SecurityView`, `TimeSheet`, `ThreadRowView` |
| `mail/` | 14 tệp hàm phụ, như `MailError`, `Html`, `Senders`, `Undo`, `Files` |

`Index.ets` là trang gốc, giữ `NavPathStack` và mở các trang còn lại: `thread`, `compose`, `settings`, `account`, `folders`, `notes`, `gatekeeper`, `filters`, `addAccount`.

### Cầu nối

| Tệp | Hàm xuất ra | Nội dung |
| --- | --- | --- |
| `lib.rs` | 29 | Mở lõi, đọc thư, thao tác với cuộc trò chuyện, rời danh sách thư, đổi lỗi |
| `tidying.rs` | 29 | Chọn nhiều, Người gác cổng, bộ lọc, mẫu thư |
| `accounts.rs` | 18 | Tài khoản, thư mục, bí danh, ghi chú, hoàn tác |
| `compose.rs` | 15 | Soạn, gửi, hoàn tác gửi, gửi sau |
| `settings.rs` | 14 | Đăng nhập, cài đặt chung, chứng thư, người gửi được tải hình |
| `types.rs` | 0 | Kiểu dữ liệu trao đổi với ArkTS |
| `asset.rs` | 0 | Kho mật khẩu dùng Asset Store |
| `no_runtime.rs` | 0 | Hàm Node-API giả để chạy kiểm thử trên máy tính |
| `testing.rs` | 0 | Một lõi chung cho các bài kiểm thử |

Đếm lại bằng lệnh:

```bash
grep -c '#\[napi\]' native/src/*.rs
```

## Luồng dữ liệu

### Một lời gọi

1. Trang ArkTS gọi một hàm trong `libhitechcloud_mail_harmony.so` và nhận promise.
2. Cầu nối chạy việc đó bằng `spawn_blocking`, nên giao diện không bị chặn.
3. Lõi đọc kho trên máy hoặc hỏi máy chủ.
4. Cầu nối đổi kết quả sang kiểu của ArkTS.

Nếu lõi gặp sự cố, promise báo lỗi, ứng dụng không đóng.

### Khởi động

1. `EntryAbility` nhận liên kết mở ứng dụng, nếu có, và tải `pages/Index`.
2. `Index` gọi `open` với thư mục dữ liệu và thư mục đệm của ứng dụng.
3. `accounts` cho biết đã có tài khoản chưa. Chưa có thì hiện trang thêm tài khoản.
4. Hộp thư hiện danh sách đã lưu trước, rồi mới hỏi máy chủ.
5. `resumeUnsent` xử lý thư còn sót từ lần chạy trước.

### Làm mới hộp thư

1. `catchUp`: gửi và thực hiện các thay đổi còn chờ, chạy bộ lọc.
2. `doDue`: đưa thư hoãn quay lại, gửi thư hẹn giờ.
3. `refreshMailbox`: đọc danh sách mới.

Mỗi lần đổi danh sách, `MailboxPage` tăng một bộ đếm. Câu trả lời đến muộn của danh sách cũ bị bỏ qua. Danh sách tải thêm 50 cuộc trò chuyện mỗi lần.

### Gửi thư

1. `queueSend` kiểm tra thư và giữ trên máy.
2. Giao diện hiện thanh hoàn tác. `undoSend` lấy thư lại.
3. Hết giờ, `deliver` gửi đi và trả về `sent`, `waiting` hoặc `unsure`.

`unsure` nghĩa là mất kết nối giữa chừng. Lõi không tự gửi lại thư đó. Khi ứng dụng vào nền trong lúc chờ, `Index` xin hệ thống thêm thời gian và `EntryAbility` gọi `flush`.

### Đăng nhập Google và Microsoft

1. `beginSignIn` tạo địa chỉ trang đăng nhập có PKCE. PKCE là cách chứng minh ứng dụng nhận kết quả chính là ứng dụng đã bắt đầu.
2. Trình duyệt mở trang của HiTechCloud ID, rồi trang của nhà cung cấp.
3. Trình duyệt quay về qua liên kết `vn.hitechcloud.mail:/oauth`.
4. `finishSignIn` đổi mã lấy quyền truy cập.

Dịch vụ phải được HiTechCloud mở thì cách này mới dùng được.

## Lưu trữ

| Dữ liệu | Nơi lưu | Mã hoá |
| --- | --- | --- |
| Mật khẩu, phiên đăng nhập, khoá | Asset Store | Do hệ thống |
| Thư | Một cơ sở dữ liệu cho mỗi tài khoản, trong thư mục riêng của ứng dụng | SQLCipher 4, AES-256 |
| Ghi chú, ảnh người gửi, hàng chờ | Kho bản ghi của lõi | ChaCha20-Poly1305, khoá 256 bit |

- Khoá của các kho nằm trong Asset Store.
- Thư đã liệt kê hoặc đã mở được giữ lại, mặc định trong một năm. Giao diện chưa có chỗ đổi mốc này.
- Kho thư là bản sao của máy chủ. Nếu không mở được bằng khoá, lõi xoá và tải lại.
- Gỡ tài khoản xoá tệp dữ liệu và khoá của tài khoản đó.

### Asset Store

`native/src/asset.rs` gọi thư viện `asset_ndk` của hệ thống:

- Đọc được sau lần mở khoá đầu tiên kể từ khi khởi động máy.
- Không đồng bộ sang thiết bị khác.
- Mỗi mục tối đa 1.024 byte; lõi chia nhỏ mục dài hơn.

## Mô hình bảo mật

### Thư HTML

`HtmlView.ets` hiện thư trong khung Web đã tắt JavaScript, đọc tệp, lưu dữ liệu trang, cơ sở dữ liệu và vị trí. `Html.ets` bọc thư bằng chính sách nội dung `default-src 'none'`. Liên kết mở ở ứng dụng ngoài, chỉ khi người dùng chạm, và chỉ với `http`, `https`, `mailto`, `tel`.

Khung chỉ dùng mạng khi hình ảnh được phép tải. Giá trị mặc định `load_images` của lõi là `true`, và giao diện dùng thẳng giá trị này. Vì vậy trên bản cài mới, hình ảnh tự tải cho đến khi người dùng tắt **Luôn tải hình ảnh**.

Khi đã tắt, `picturesFor` hỏi lõi xem người gửi có trong danh sách `images_from` không. Địa chỉ không được tính khi thư trượt DMARC; tên miền chỉ được tính khi thư đạt DMARC. `keepPicturesFrom` thêm hoặc gỡ một mục.

### Rời danh sách thư

`leaveList` chỉ được gọi khi người dùng xác nhận, với thư có `oneClick`. Lõi gửi yêu cầu theo RFC 8058 tới một địa chỉ HTTPS công khai, không kèm cookie, không theo chuyển hướng. Nếu danh sách từ chối, giao diện mở trang web của họ.

### Đường truyền

Lõi dùng rustls và luôn kiểm tra chứng thư của máy chủ. Khi tự tìm máy chủ, lõi chỉ nhận cấu hình qua HTTPS và chỉ dùng máy chủ có mã hoá.

### Kiểm tra người gửi

- Logo BIMI chỉ được hỏi khi thư đạt DMARC, là quy tắc kiểm tra thư có đúng từ tên miền ghi trên thư. Dấu xác minh chỉ hiện khi logo có chứng thư.
- Chữ ký của một địa chỉ khác không bao giờ được coi là đáng tin cậy.
- Gravatar và biểu tượng trang web tắt sẵn.

### Quyền

| Quyền | Lý do |
| --- | --- |
| `ohos.permission.INTERNET` | Kết nối máy chủ thư |
| `ohos.permission.GET_NETWORK_INFO` | Lấy địa chỉ máy chủ DNS của hệ thống |

### Báo lỗi bảo mật

Dùng mục Security, Report a vulnerability trên GitHub. Xem [SECURITY.md](../../SECURITY.md).

## Dựng gói

Cần máy Linux x86_64 có: Rust qua rustup, Node 22, Java 17 trở lên, perl, curl, unzip, openssl. SDK tải khoảng 2,5 GB và chiếm khoảng 5 GB đĩa.

```bash
./scripts/setup-tools.sh
rustup target add aarch64-unknown-linux-ohos x86_64-unknown-linux-ohos
OHOS_NDK_HOME=.tools/sdk/20 ./scripts/build-native.sh
./scripts/build-hap.sh release
```

| Lệnh | Kết quả |
| --- | --- |
| `setup-tools.sh` | SDK OpenHarmony 6.0 (API 20) và hvigor trong `.tools/`, có kiểm tra mã băm |
| `build-native.sh` | `libhitechcloud_mail_harmony.so` cho từng bộ xử lý, trong `entry/libs/` |
| `build-hap.sh` | `entry/build/default/outputs/default/entry-default-unsigned.hap` |

Thêm `arm64-v8a` hoặc `x86_64` sau `build-native.sh` để chỉ dựng một loại. Đặt `NATIVE_PROFILE=debug` để dựng bản gỡ lỗi.

### Lỗi dựng hay gặp

| Thông báo | Cách làm |
| --- | --- |
| `set OHOS_NDK_HOME to the OpenHarmony SDK's folder` | Trỏ biến tới `.tools/sdk/20` |
| `rustup is needed` | Cài Rust qua rustup |
| `run scripts/setup-tools.sh first` | Chạy bước tải công cụ |
| `warning: no engine for …` | Chạy `build-native.sh` cho bộ xử lý đó |
| `… is not the file expected` | Tệp tải về sai mã băm. Xoá `.tools/` rồi tải lại |

### Ký gói

Ký bằng DevEco Studio hoặc `hap-sign-tool` với chứng thư của bạn. Các bước ký, cài bằng `hdc` và nộp AppGallery ở [Triển khai](TRIEN-KHAI.md). Chứng thư và hồ sơ ký là của riêng bạn, đừng đưa vào git.

## Kiểm thử

```bash
cargo fmt --check --manifest-path native/Cargo.toml
cargo clippy --locked --all-targets --manifest-path native/Cargo.toml -- -D warnings
cargo test --locked --manifest-path native/Cargo.toml
```

| Tệp | Số bài | Nội dung |
| --- | --- | --- |
| `accounts.rs` | 6 | Địa chỉ, thư mục, đếm thư, hoàn tác, `mailto:` |
| `compose.rs` | 5 | Địa chỉ gửi, chữ ký, phần trích, kiểu bảo vệ, mức quan trọng |
| `settings.rs` | 4 | Nhà cung cấp đăng nhập, người gửi được tải hình |
| `tidying.rs` | 6 | Bộ lọc, lỗi từng phần, giờ gõ tay, nhắc tệp |
| `types.rs` | 7 | Hộp thư, gom người gửi, mức quan trọng, giờ thư quay lại, độ tin cậy, kiểu bảo vệ |

Phần giao diện ArkTS chưa có kiểm thử tự động. Chưa có lần chạy nào trên thiết bị hay máy ảo.

### Cần kiểm chứng trên máy thật

- Asset Store: lưu, đọc, ghi đè, xoá; đọc lại sau khi khởi động máy.
- Tìm máy chủ thư qua DNS của hệ thống.
- Quay lại ứng dụng sau khi đăng nhập trên trình duyệt.
- Các hạn chế của khung xem thư HTML.
- Gửi thư khi ứng dụng vừa vào nền.

## CI và phát hành

| Việc trong CI | Nội dung | Khi nào chạy |
| --- | --- | --- |
| `bridge` | Định dạng, clippy, kiểm thử | Pull request, `main`, thẻ |
| `app` | Tải SDK, dựng cầu nối và gói | Song song với `bridge` |
| `release` | Tạo bản phát hành từ gói vừa dựng | Chỉ với thẻ `v…`, sau khi hai việc trên đạt |

Để phát hành một phiên bản:

1. Tăng số phiên bản trong `AppScope/app.json5` (cả `versionCode`), `oh-package.json5`, `entry/oh-package.json5`, `entry/src/main/cpp/types/libhitechcloud_mail_harmony/oh-package.json5`, `native/Cargo.toml` và `native/Cargo.lock`.
2. Thêm mục cho phiên bản vào `CHANGELOG.md`. Ghi chú phát hành lấy từ đây.
3. Hợp nhất vào `main` khi CI đạt.
4. Đẩy thẻ, ví dụ `v1.1.0`.
5. Kiểm tra tệp HAP và `SHA256SUMS.txt` trên trang phát hành.

Bản phát hành được đánh dấu pre-release và gói chưa ký.

## Cấu hình

| Mục | Giá trị |
| --- | --- |
| SDK biên dịch và SDK đích | 20 |
| SDK tương thích thấp nhất | 12 |
| Môi trường chạy | OpenHarmony |
| Bộ xử lý | arm64-v8a, x86_64 |
| Phiên bản lõi | 0.1.149-hitechcloud.1, commit `fbdf2f30` |
| Thông báo đẩy trong lõi | Tắt |
| Chia nhóm hộp thư đến trong lõi | Tắt |

## Mở rộng

### Thêm một hàm

1. Kiểm tra `hitechcloud-mail-ffi` đã có hàm chưa.
2. Thêm hàm `#[napi]` vào tệp phù hợp trong `native/src/`, bọc bằng `ask`.
3. Thêm khai báo vào `entry/src/main/cpp/types/libhitechcloud_mail_harmony/Index.d.ts`.
4. Gọi từ trang ArkTS. Dùng `MailError.ets` để hiện lỗi.
5. Viết kiểm thử cho phần đổi dữ liệu.

### Thêm chữ

Thêm chuỗi vào cả `resources/base/element/string.json` (tiếng Anh) và `resources/vi_VN/element/string.json` (tiếng Việt).

### Đổi phiên bản lõi

1. Đổi `tag` ở hai chỗ trong `native/Cargo.toml`. Lõi và `imap-proto` phải cùng một bản phát hành.
2. Chạy `cargo update -p hitechcloud-mail-ffi` trong `native/`.
3. Sửa chỗ trình biên dịch báo, rồi chạy lại kiểm thử.

### Lỗi trả về giao diện

Lỗi có dạng `loại: lời`. `MailError.ets` dịch các loại quen thuộc (`offline`, `signedOut`, `needsAppPassword`, `keychain`, `busy`, `notFound`). Loại khác hiện nguyên lời tiếng Anh của lõi.

## Thuật ngữ

| Từ | Nghĩa |
| --- | --- |
| ArkTS, ArkUI | Ngôn ngữ và bộ giao diện của HarmonyOS |
| Asset Store | Kho bảo mật của hệ thống, giữ mật khẩu và khoá |
| BIMI | Chuẩn công bố logo của tên miền cho ứng dụng thư |
| Cầu nối | Phần Rust trong `native/`, nối ArkTS với lõi thư |
| CI | Hệ thống tự kiểm tra và dựng gói sau mỗi thay đổi |
| DMARC | Quy tắc kiểm tra thư có đúng từ tên miền ghi trên thư |
| HAP | Tệp gói cài của HarmonyOS |
| hvigor | Công cụ dựng của Huawei |
| IMAP, SMTP | Giao thức đọc thư và gửi thư |
| Lõi thư | Phần Rust xử lý thư, dùng chung cho các ứng dụng HiTechCloud Mail |
| Mật khẩu ứng dụng | Mật khẩu riêng cho một ứng dụng, tạo ở nhà cung cấp |
| Node-API | Giao diện để ArkTS gọi thư viện viết bằng ngôn ngữ khác |
| OpenHarmony | Nền tảng mã nguồn mở của HarmonyOS |
| S/MIME, OpenPGP | Hai chuẩn ký và mã hoá thư |

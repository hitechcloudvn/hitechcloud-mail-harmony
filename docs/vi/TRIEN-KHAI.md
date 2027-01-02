# Triển khai

Tài liệu này đi từ mã nguồn đến ứng dụng trên thiết bị: dựng gói trên máy Linux thuần, ký bằng chứng thư của bạn, cài bằng `hdc`, rồi nộp lên AppGallery. Viết cho bản 1.1.0. Không bước nào cần Docker.

![Từ mã nguồn đến thiết bị: dựng, gói chưa ký, ký, cài bằng hdc, AppGallery](hinh/trien-khai.png)

## Đã thử đến đâu

| Bước | Tình trạng |
| --- | --- |
| Dựng cầu nối và gói HAP trên Linux | CI chạy đúng các lệnh này cho mỗi pull request và mỗi thẻ phiên bản |
| Ký gói | **Chưa thử.** Viết theo tài liệu của OpenHarmony và Huawei |
| Cài và chạy trên điện thoại, máy tính bảng hay máy ảo | **Chưa thử** |
| Dựng với SDK HarmonyOS của Huawei | **Chưa thử** |
| Nộp lên AppGallery | **Chưa thử** |

Khi bạn làm được một bước chưa thử, hãy mở issue để chúng tôi cập nhật bảng này.

Ứng dụng nói chuyện thẳng với máy chủ thư của người dùng. Bạn không phải dựng máy chủ nào cho nó.

## 1. Chuẩn bị máy Linux

Cần máy x86_64, khoảng 15 GB đĩa trống và mạng ra ngoài. Ví dụ với Ubuntu 24.04:

```bash
sudo apt-get update
sudo apt-get install -y build-essential cmake perl curl unzip openssl git python3 openjdk-17-jdk-headless
```

Cài thêm:

- **Node 22**: theo [nodejs.org](https://nodejs.org/en/download). Gói `nodejs` của bản phân phối có thể cũ hơn.
- **Rust qua rustup**: theo [rustup.rs](https://rustup.rs). `build-native.sh` cần `rustup`, không dùng gói Rust của bản phân phối.

Kiểm tra:

```bash
node --version
java -version
rustup --version
```

Máy cần vào được các địa chỉ sau:

| Địa chỉ | Để tải |
| --- | --- |
| `repo.huaweicloud.com` | SDK OpenHarmony 6.0, khoảng 2,5 GB |
| `repo.harmonyos.com` | hvigor, công cụ dựng của Huawei |
| `github.com` | Mã nguồn và lõi thư |
| `crates.io`, `static.crates.io`, `index.crates.io` | Thư viện Rust |
| `static.rust-lang.org` | Bộ công cụ Rust |

## 2. Dựng gói

```bash
git clone --branch v1.1.0 https://github.com/hitechcloudvn/hitechcloud-mail-harmony.git
cd hitechcloud-mail-harmony
./scripts/setup-tools.sh
rustup toolchain install stable --profile minimal --target aarch64-unknown-linux-ohos,x86_64-unknown-linux-ohos
OHOS_NDK_HOME="$PWD/.tools/sdk/20" ./scripts/build-native.sh
./scripts/build-hap.sh release
```

Kết quả là `entry/build/default/outputs/default/entry-default-unsigned.hap`. Gói này **chưa ký**, thiết bị sẽ từ chối.

- Chỉ dùng cho điện thoại thật: thêm `arm64-v8a` sau `build-native.sh` để dựng nhanh hơn.
- Máy ít bộ nhớ: đặt `CARGO_BUILD_JOBS=2` trước khi dựng.
- Dựng lại từ đầu: xoá `native/target`, `entry/build` và `entry/libs`.

Lỗi dựng hay gặp nằm trong [Tài liệu kỹ thuật](KY-THUAT.md#lỗi-dựng-hay-gặp).

### Hoặc dùng gói có sẵn

Trang [phát hành](https://github.com/hitechcloudvn/hitechcloud-mail-harmony/releases) có tệp `HiTechCloudMail-1.1.0-unsigned.hap`. Đây là gói CI dựng bằng đúng các lệnh trên. Kiểm tra trước khi dùng:

```bash
sha256sum -c SHA256SUMS.txt
```

## 3. Chuẩn bị tên gói của bạn

Hồ sơ ký gắn với một tên gói. Tên `vn.hitechcloud.mail` thuộc về HiTechCloud. Nếu bạn ký bằng tài khoản của mình, hãy đổi sang tên của bạn **rồi dựng lại**:

1. Đổi `bundleName` trong `AppScope/app.json5`.
2. Dựng lại gói bằng `./scripts/build-hap.sh release`.

Giữ nguyên liên kết quay về `vn.hitechcloud.mail:/oauth` trong `module.json5` và `native/src/settings.rs`. HiTechCloud ID chỉ nhận đúng liên kết đó. Nếu trên máy có cả ứng dụng của HiTechCloud, hai ứng dụng sẽ cùng nhận liên kết này.

Mã nguồn theo GPL-3.0-or-later: khi phân phối bản của bạn, bạn phải kèm mã nguồn và giữ thông báo bản quyền. Tên và logo HiTechCloud là nhãn hiệu, không đi kèm giấy phép đó. Xem [NOTICE](../../NOTICE).

## 4. Ký gói

Bạn cần tài khoản nhà phát triển Huawei đã xác minh và ứng dụng đã tạo trong [AppGallery Connect](https://developer.huawei.com/consumer/en/service/josp/agc/index.html) với đúng tên gói.

| Tệp | Là gì | Lấy ở đâu |
| --- | --- | --- |
| `.p12` | Kho khoá, có khoá riêng của bạn | Tự tạo |
| `.csr` | Yêu cầu cấp chứng thư | Tự tạo từ khoá |
| `.cer` | Chứng thư | AppGallery Connect cấp từ `.csr` |
| `.p7b` | Hồ sơ: gắn chứng thư với tên gói và thiết bị | AppGallery Connect |

Có hai loại chứng thư và hồ sơ:

- **Gỡ lỗi**: để cài bằng `hdc` lên các máy có UDID ghi trong hồ sơ.
- **Phát hành**: để nộp lên AppGallery. Không dùng để cài thẳng bằng `hdc`.

> Cất tệp `.p12` và mật khẩu ở nơi an toàn, ngoài kho mã, và sao lưu. `.gitignore` đã bỏ qua `.p12`, `.p7b`, `.cer`, `.csr` và thư mục `/signing/`, nhưng hãy kiểm tra `git status` trước khi commit.

### Cách A: DevEco Studio

DevEco Studio chạy trên Windows và macOS. Đây là cách dễ nhất để thử trên máy của bạn.

1. Dựng cầu nối trên Linux, rồi chép thư mục `entry/libs/` sang máy có DevEco Studio. Hoặc dựng cầu nối ngay trên máy Mac.
2. Mở thư mục dự án.
3. Vào **File › Project Structure › Signing Configs**, đăng nhập và chọn **Automatically generate signature**.
4. Cắm thiết bị và bấm chạy.

### Cách B: dòng lệnh trên Linux

Công cụ ký nằm trong SDK mà `setup-tools.sh` đã tải:

```bash
mkdir -p signing
SIGN_TOOL="$(find "$PWD/.tools/sdk" -name hap-sign-tool.jar | head -1)"
echo "$SIGN_TOOL"
```

Nếu lệnh không in ra đường dẫn nào, SDK chưa tải xong. Chạy lại `setup-tools.sh`.

Tạo khoá và yêu cầu chứng thư. Khi không ghi mật khẩu trên dòng lệnh, mật khẩu không lọt vào lịch sử của shell; ở đây mật khẩu được đọc vào biến:

```bash
read -rsp 'Mật khẩu kho khoá: ' STORE_PWD; echo
java -jar "$SIGN_TOOL" generate-keypair -keyAlias mail -keyAlg ECC -keySize NIST-P-256 \
  -keystoreFile signing/mail.p12 -keyPwd "$STORE_PWD" -keystorePwd "$STORE_PWD"
java -jar "$SIGN_TOOL" generate-csr -keyAlias mail -subject "C=VN,O=TEN-CONG-TY,CN=Mail" \
  -signAlg SHA256withECDSA -keystoreFile signing/mail.p12 \
  -keyPwd "$STORE_PWD" -keystorePwd "$STORE_PWD" -outFile signing/mail.csr
```

Trên AppGallery Connect:

1. Trong mục quản lý chứng thư, tải `mail.csr` lên và nhận tệp `.cer`.
2. Với bản gỡ lỗi, đăng ký UDID của từng thiết bị (xem mục 5).
3. Tạo hồ sơ cho tên gói, chọn chứng thư vừa tạo, rồi tải tệp `.p7b`.
4. Đặt hai tệp vào `signing/`, ví dụ `mail.cer` và `mail.p7b`.

Ký và kiểm tra:

```bash
java -jar "$SIGN_TOOL" sign-app -mode localSign -keyAlias mail -signAlg SHA256withECDSA \
  -appCertFile signing/mail.cer -profileFile signing/mail.p7b \
  -inFile entry/build/default/outputs/default/entry-default-unsigned.hap \
  -keystoreFile signing/mail.p12 -keyPwd "$STORE_PWD" -keystorePwd "$STORE_PWD" \
  -outFile signing/mail-signed.hap
java -jar "$SIGN_TOOL" verify-app -inFile signing/mail-signed.hap \
  -outCertchain signing/chain.cer -outProfile signing/profile.p7b
unset STORE_PWD
```

`-appCertFile` cần cả chuỗi chứng thư. Chạy `java -jar "$SIGN_TOOL" -help` nếu phiên bản của bạn đổi tên tham số. Tài liệu gốc: [hapsigner Guide](https://gitcode.com/openharmony/docs/blob/master/en/application-dev/security/hapsigntool-guidelines.md).

## 5. Cài bằng hdc

`hdc` là công cụ nối máy tính với thiết bị, có sẵn trong SDK:

```bash
HDC="$(find "$PWD/.tools/sdk" -type f -name hdc | head -1)"
"$HDC" list targets
```

Trên thiết bị:

1. Vào **Cài đặt**, phần giới thiệu về máy, chạm số phiên bản bảy lần để mở Tuỳ chọn nhà phát triển.
2. Bật gỡ lỗi USB, cắm cáp và chấp nhận máy tính này.

Lấy UDID để đăng ký vào hồ sơ gỡ lỗi:

```bash
"$HDC" shell bm get -u
```

Cài, xem và gỡ:

```bash
"$HDC" install -r signing/mail-signed.hap
"$HDC" shell bm dump -n vn.hitechcloud.mail
"$HDC" hilog
"$HDC" uninstall vn.hitechcloud.mail
```

Thay `vn.hitechcloud.mail` bằng tên gói của bạn nếu đã đổi. Gỡ ứng dụng xoá cả ghi chú riêng; hãy xuất cài đặt trước.

Nếu `list targets` để trống khi không dùng quyền root, máy tính chưa cho phép bạn dùng cổng USB. Lấy mã nhà sản xuất bằng `lsusb`, rồi thêm quy tắc udev:

```bash
echo 'SUBSYSTEMS=="usb", ATTRS{idVendor}=="MÃ_TỪ_LSUSB", GROUP="plugdev", MODE="0660"' | sudo tee /etc/udev/rules.d/90-hdc.rules
sudo udevadm control --reload
```

Tài khoản của bạn phải thuộc nhóm `plugdev`. Rút cáp và cắm lại.

### Lỗi khi cài

| Mã | Ý nghĩa | Cách làm |
| --- | --- | --- |
| 9568393 | Gói chưa có chữ ký mã | Ký gói, đừng cài tệp `unsigned` |
| 9568322 | UDID của máy không có trong hồ sơ | Thêm thiết bị, tải hồ sơ mới, ký lại |
| 9568257 | Chữ ký không hợp lệ | Kiểm tra khoá, chứng thư và hồ sơ có cùng một bộ không |
| 9568401 | Chưa bật chế độ nhà phát triển | Bật rồi cài lại |
| 9568263 | Phiên bản thấp hơn bản đã cài | Gỡ bản cũ, hoặc tăng `versionCode` |
| 9568297 | SDK và phiên bản hệ thống không khớp | Xem mục 6 |

## 6. Dựng cho HarmonyOS và nộp AppGallery

`build-profile.json5` dựng cho môi trường OpenHarmony, vì SDK công khai chỉ làm được vậy. Để nộp AppGallery, bạn cần SDK HarmonyOS của Huawei, có trong DevEco Studio hoặc bộ Command Line Tools. Tải chúng tại [trang nhà phát triển Huawei](https://developer.huawei.com/consumer/en/download/), cần đăng nhập. **Phần này chưa ai thử với ứng dụng này.**

1. Thêm một product vào `build-profile.json5`, và thêm tên của nó vào `applyToProducts` của module:

   ```json5
   {
     "name": "harmonyos",
     "signingConfig": "release",
     "compatibleSdkVersion": "5.0.0(12)",
     "targetSdkVersion": "5.0.0(12)",
     "runtimeOS": "HarmonyOS"
   }
   ```

   Phiên bản SDK phải khớp với bộ SDK bạn cài. DevEco Studio ghi đúng giá trị khi bạn tạo dự án mới; hãy chép từ đó.

2. Khai báo `signingConfigs` tên `release` với chứng thư và hồ sơ **phát hành**. Làm bằng DevEco Studio, và đừng commit phần này.
3. Dựng cầu nối như mục 2, rồi dựng gói `.app` bằng **Build › Build Hap(s)/APP(s) › Build APP(s)**, hoặc bằng dòng lệnh với hvigor của bộ công cụ Huawei:

   ```bash
   hvigorw assembleApp -p product=harmonyos -p buildMode=release --no-daemon
   ```

4. Trong AppGallery Connect, mở ứng dụng, tải tệp `.app` lên, điền thông tin và gửi duyệt.

### Chuẩn bị hồ sơ nộp

| Mục | Lấy từ đâu |
| --- | --- |
| Tên, mô tả | [Giới thiệu](GIOI-THIEU.md). Ghi đúng những gì ứng dụng làm được |
| Ảnh chụp màn hình | Chụp từ ứng dụng đã chạy trên thiết bị. Các sơ đồ trong kho này **không** dùng thay ảnh chụp được |
| Biểu tượng | `AppScope/resources/base/media/app_icon.png`. Bản của bên khác phải dùng biểu tượng riêng |
| Chính sách quyền riêng tư | Một trang công khai của đơn vị phát hành. Kho này chưa có trang đó |
| Lý do dùng quyền | `INTERNET` để kết nối máy chủ thư, `GET_NETWORK_INFO` để lấy máy chủ DNS của hệ thống |
| Tài khoản thử | Người duyệt cần một hộp thư để đăng nhập. Tạo hộp thư riêng cho việc này |
| Mã nguồn | Liên kết tới kho mã, theo yêu cầu của GPL |

Yêu cầu theo từng quốc gia khác nhau và thay đổi theo thời gian. Hãy đọc danh sách AppGallery Connect hiện cho ứng dụng của bạn trước khi gửi.

## 7. Kiểm tra trên máy thật trước khi phát hành

Chưa ai làm các việc này. Hãy làm hết trước khi đưa ứng dụng cho người dùng:

- [ ] Ứng dụng mở được và dòng cuối trang Cài đặt hiện phiên bản lõi thư.
- [ ] Thêm tài khoản IMAP; khởi động lại máy; tài khoản vẫn đăng nhập (Asset Store).
- [ ] Ứng dụng tự tìm được máy chủ thư qua DNS của hệ thống.
- [ ] Đăng nhập Google, Microsoft quay về đúng ứng dụng, khi HiTechCloud ID đã mở.
- [ ] Gửi, hoàn tác gửi, gửi khi ứng dụng vừa vào nền, gửi khi mất mạng.
- [ ] Thư HTML không chạy mã và không tải hình khi đã tắt **Luôn tải hình ảnh**.
- [ ] **Luôn tải từ…** chỉ tải hình cho người gửi đã chọn.
- [ ] Gửi thư mức quan trọng cao, và ứng dụng thư khác hiện dấu quan trọng.
- [ ] Đặt nhắc khi chưa ai trả lời; thư hiện trong **Chờ trả lời** với đúng giờ.
- [ ] Huỷ đăng ký nhận thư bằng một lần bấm.
- [ ] Chế độ tối, chữ lớn, trình đọc màn hình, tiếng Anh và tiếng Việt.
- [ ] Nâng cấp từ bản trước giữ nguyên tài khoản và ghi chú.

## 8. Phát hành trên GitHub

Dành cho người quản lý kho mã. Đẩy thẻ `v1.1.0` lên commit của `main`. CI kiểm tra cầu nối, dựng gói, rồi tạo bản phát hành với `HiTechCloudMail-1.1.0-unsigned.hap` và `SHA256SUMS.txt`. Bản phát hành được đánh dấu pre-release vì gói chưa ký. Các bước đầy đủ ở [Tài liệu kỹ thuật](KY-THUAT.md#ci-và-phát-hành).

CI không có chứng thư nào. Đừng đưa khoá ký vào kho mã hay vào CI khi chưa có người chịu trách nhiệm giữ khoá.

## Cập nhật và quay lại bản cũ

- Mỗi bản mới phải có `versionCode` lớn hơn. Bản 1.1.0 dùng 7.
- Ký bằng cùng khoá và cùng tên gói thì cài đè được, dữ liệu được giữ.
- Muốn quay lại bản cũ, gỡ ứng dụng rồi cài lại. Thư vẫn ở máy chủ. Ghi chú, bộ lọc và mẫu thư chỉ còn nếu bạn đã xuất cài đặt.

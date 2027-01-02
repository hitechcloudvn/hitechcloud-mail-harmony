# Hướng dẫn sử dụng

Hướng dẫn này viết theo mã nguồn bản 1.1.0. Ứng dụng chưa chạy trên thiết bị thật, nên có thể có chỗ khác khi bạn dùng. Nếu thấy khác, hãy báo lại.

Các sơ đồ màn hình vẽ theo bản 0.5.0, trừ sơ đồ trong mục [Mới trong 1.1.0](#mới-trong-110).

## Mới trong 1.1.0

![Sơ đồ các phần mới trong bản 1.1.0](hinh/moi-1.1.0.png)

1. Thêm ba nút tìm nhanh: 30 ngày qua, Cũ hơn một năm, Trên 5 MB. Hàng nút cuộn ngang.
2. Dấu **!** đỏ: người gửi đánh dấu thư mới nhất là quan trọng cao.
3. Hộp **Chờ trả lời**: thư bạn đặt nhắc khi chưa ai trả lời, kèm giờ nhắc.
4. **Luôn tải từ…**: tải hình ảnh cho riêng một người gửi hoặc cả tên miền.
5. **Mức quan trọng cao** khi soạn thư.

Ngoài ra, **Huỷ đăng ký nhận thư** giờ hỏi thẳng danh sách, không mở trang web, khi danh sách hỗ trợ.

## Cài đặt

### Thiết bị cần có

- HarmonyOS 5 trở lên. Ứng dụng khai báo cho điện thoại, máy tính bảng và máy 2 trong 1.
- Tài khoản nhà phát triển Huawei và DevEco Studio để ký gói.

Điện thoại dùng EMUI hoặc HarmonyOS 4 trở về trước nên cài [bản Android](https://github.com/hitechcloudvn/hitechcloud-mail-android/releases).

### Tải gói

Vào [trang phát hành](https://github.com/hitechcloudvn/hitechcloud-mail-harmony/releases), tải tệp `HiTechCloudMail-1.1.0-unsigned.hap` và `SHA256SUMS.txt`. Kiểm tra tệp:

```bash
sha256sum -c SHA256SUMS.txt
```

### Ký và chạy

Làm theo [Triển khai](TRIEN-KHAI.md): ký bằng DevEco Studio hoặc dòng lệnh, rồi cài bằng `hdc`. Chưa ai thử các bước này với ứng dụng trên máy thật.

## Thêm tài khoản

![Sơ đồ màn hình thêm tài khoản](hinh/them-tai-khoan.png)

Màn hình này hiện khi chưa có tài khoản nào. Lần sau, mở từ menu trượt hoặc từ Cài đặt.

### Bằng mật khẩu

1. Nhập **Địa chỉ email** và **Mật khẩu**.
2. Bấm **Đăng nhập**. Ứng dụng tự tìm máy chủ từ địa chỉ của bạn.
3. Tài khoản được thêm khi cả máy chủ nhận và máy chủ gửi chấp nhận mật khẩu.

Gmail, iCloud và Yahoo cần **mật khẩu ứng dụng**. Đó là mật khẩu riêng cho một ứng dụng, tạo ở trang bảo mật của nhà cung cấp. Với Google, bạn phải bật xác minh hai bước trước.

### Nhập máy chủ bằng tay

Bấm **Tự nhập máy chủ**. Các ô này cũng tự hiện khi ứng dụng không tìm thấy máy chủ.

| Ô | Giá trị thường dùng |
| --- | --- |
| Tên đăng nhập | Để trống thì dùng địa chỉ email |
| Thư đến (IMAP) | Cổng 993 với TLS ngay từ đầu, hoặc 143 với STARTTLS |
| Thư đi (SMTP) | Cổng 465 với TLS ngay từ đầu, hoặc 587 với STARTTLS |

Hãy hỏi người quản trị hộp thư nếu bạn không biết tên máy chủ.

### Bằng Google hoặc Microsoft

Bấm **Đăng nhập bằng Google** hoặc **Đăng nhập bằng Microsoft**. Trình duyệt mở trang đăng nhập, rồi quay về ứng dụng. Cách này đi qua HiTechCloud ID và chỉ dùng được khi HiTechCloud đã mở dịch vụ. Trước lúc đó, Gmail dùng mật khẩu ứng dụng, còn tài khoản Microsoft phải chờ.

## Hộp thư

![Sơ đồ màn hình hộp thư](hinh/hop-thu.png)

1. Mở menu trượt.
2. Ô tìm kiếm.
3. Ảnh tài khoản. Chạm để đổi tài khoản, thêm tài khoản hoặc mở Cài đặt.
4. Tên danh sách, và menu của danh sách ở bên phải.
5. Số người gửi mới đang chờ, khi bạn bật Người gác cổng.
6. Ảnh người gửi. Chạm để chọn cuộc trò chuyện.
7. Ngôi sao.
8. Soạn thư mới.

### Thao tác nhanh

| Bạn làm | Kết quả |
| --- | --- |
| Kéo danh sách xuống | Làm mới, gửi thư đang chờ, chạy bộ lọc |
| Vuốt một hàng sang trái | Hiện Xong, Hoãn lại, Chuyển vào thùng rác |
| Nhấn giữ một hàng | Mở menu của cuộc trò chuyện |
| Chạm ngôi sao | Gắn hoặc bỏ sao |
| Vuốt từ cạnh trái | Mở menu trượt |

**Xong** đưa cuộc trò chuyện ra khỏi hộp thư đến. Thư vẫn còn trong mục Đã xong.

### Hoàn tác

Sau khi bấm Xong, xoá, báo thư rác, khôi phục hoặc hoãn, thanh **Hoàn tác** hiện trong 7 giây. Đánh dấu đã đọc và gắn sao không có thanh này; bạn bấm lại để đổi.

### Chọn nhiều cuộc trò chuyện

1. Chạm ảnh người gửi của từng hàng, hoặc mở menu và bấm **Chọn**.
2. Dùng **Chọn tất cả** nếu cần.
3. Bấm việc cần làm: Xong, Chuyển vào thùng rác, đánh dấu đã đọc, gắn sao, báo thư rác.

### Dọn thùng rác và thư rác

Mở **Thùng rác** hoặc **Thư rác**, bấm menu bên phải tên danh sách, rồi chọn dọn sạch. Thư bị xoá hẳn.

## Menu trượt

![Sơ đồ menu trượt](hinh/menu.png)

1. Tài khoản. **Tất cả hộp thư đến** hiện khi bạn có từ hai tài khoản.
2. Hộp thư và thư mục của tài khoản đang xem.
3. Số thư chưa đọc. Riêng Thư nháp là tổng số thư. Mục **Chờ trả lời** nằm sau **Đã hoãn** và không có số.
4. Người gác cổng, Ghi chú, Bộ lọc, Thư mục, Cài đặt. Bộ lọc và Thư mục chỉ hiện khi bạn xem một tài khoản cụ thể.
5. Chạm vùng tối để đóng.

## Tìm thư

Chạm ô **Tìm trong thư** và gõ từ cần tìm. Các nút bên dưới giúp tìm nhanh: Chưa đọc, Có gắn sao, Có tệp đính kèm, 7 ngày qua, 30 ngày qua, Cũ hơn một năm, Trên 5 MB. Bạn có thể bật nhiều nút cùng lúc; ba nút về thời gian thì mỗi lần chỉ một.

Bạn cũng có thể gõ từ khoá:

| Gõ | Tìm |
| --- | --- |
| `from:lan@example.com` | Thư từ người này |
| `to:` `cc:` | Theo người nhận, người đồng nhận |
| `subject:báo giá` | Theo tiêu đề |
| `has:attachment` | Thư có tệp đính kèm |
| `filename:pdf` | Theo tên tệp |
| `is:unread` `is:starred` | Chưa đọc, có gắn sao |
| `before:2026-12-01` `after:2026-11-01` | Theo ngày |
| `older_than:1y` `newer_than:7d` | Theo khoảng thời gian |
| `larger:10M` | Theo dung lượng |
| `"báo giá"` | Đúng cụm từ |
| `-khuyến` | Không chứa từ này |
| `OR` | Một trong hai điều kiện |

Khi đang xem Tất cả hộp thư đến, ứng dụng tìm trong mọi tài khoản.

## Gom thư theo người gửi

Vào **Cài đặt**, mục **Đọc thư**, bật **Gom thư theo người gửi**. Khi một người có từ hai cuộc trò chuyện, chúng nằm chung một hàng. Chạm hàng để mở, chạm ảnh để chọn tất cả. Mục Đã gửi và kết quả tìm kiếm không gom.

## Đọc cuộc trò chuyện

![Sơ đồ màn hình cuộc trò chuyện](hinh/cuoc-tro-chuyen.png)

1. Xong, Chuyển vào thùng rác, Đánh dấu chưa đọc, và menu Thêm.
2. Ngôi sao.
3. Ghi chú riêng của bạn.
4. Mã đăng nhập, với nút **Sao chép mã**.
5. Thư cũ hơn, thu gọn. Chạm để mở.
6. Trạng thái chữ ký. Chạm để xem người ký và chứng thư.
7. **Tải hình ảnh** và **Luôn tải từ…**, khi bạn đã tắt tự tải hình ảnh.
8. Tệp đính kèm. Chạm để lưu vào nơi bạn chọn.
9. Trả lời, Trả lời tất cả, Chuyển tiếp.

### Menu Thêm

- **Thêm ghi chú riêng**: chỉ bạn thấy, chỉ trên thiết bị này, tối đa 2.000 ký tự.
- **Hoãn lại**: xem mục Hoãn thư bên dưới.
- **Chuyển đến…**: đưa vào thư mục khác.
- **Báo thư rác**.
- **Lọc thư như thế này**: tạo bộ lọc, điền sẵn người gửi.
- **Chặn người gửi**: thư của họ rời hộp thư đến. Bỏ chặn trong trang tài khoản.
- **Huỷ đăng ký nhận thư**: chỉ hiện khi thư có liên kết này. Nếu danh sách nhận yêu cầu trực tiếp, ứng dụng hỏi lại bạn rồi gửi yêu cầu, không mở trang web. Nếu không, ứng dụng mở trang huỷ trong trình duyệt. Cả hai cách đều cho người gửi biết bạn đã đọc thư, nên đừng dùng với thư rác; hãy báo thư rác.

### Trạng thái chữ ký

| Ứng dụng ghi | Ý nghĩa |
| --- | --- |
| Đã ký | Chữ ký hợp lệ và người ký đáng tin cậy |
| Đã ký, chưa xác minh được người ký | Thư không bị đổi, nhưng chưa có tổ chức tin cậy xác nhận người ký |
| Chữ ký của địa chỉ khác | Chữ ký không phải của người gửi. Hãy cẩn thận |
| Chữ ký không hợp lệ | Thư bị đổi hoặc chữ ký hỏng. Hãy cẩn thận |
| Đã mã hoá, không có chữ ký | Không rõ ai viết |
| Đã mã hoá | Thiết bị này không có chứng thư để mở |

Nếu ứng dụng báo thư không vượt qua kiểm tra, thư có thể không đến từ địa chỉ ghi trên thư. Đừng bấm liên kết hay mở tệp cho đến khi bạn hỏi lại người gửi bằng cách khác.

### Hình ảnh trong thư

Theo mặc định, hình ảnh trong thư tự tải. Người gửi có thể biết bạn đã mở thư và thấy địa chỉ IP của bạn. Để tắt, vào **Cài đặt**, mục **Đọc thư**, tắt **Luôn tải hình ảnh**. Sau đó bạn bấm **Tải hình ảnh** cho từng thư khi cần.

Để luôn tải cho một người gửi bạn tin, bấm **Luôn tải từ…** trong thư, rồi chọn:

- **Địa chỉ của người gửi**: không hiện với thư không vượt qua kiểm tra người gửi.
- **Mọi người ở tên miền đó**: chỉ hiện khi thư đã qua kiểm tra, và không hiện với tên miền thư cá nhân như `gmail.com`.

Thư giả mạo không vượt qua kiểm tra thì không tự tải hình, dù địa chỉ có trong danh sách. Xem và gỡ các mục ở **Cài đặt**, phần **Luôn tải hình ảnh từ**.

## Hoãn thư

Hoãn đưa thư ra khỏi hộp thư đến rồi đưa lại vào lúc bạn chọn.

1. Vuốt hàng sang trái và bấm **Hoãn lại**, hoặc mở menu Thêm.
2. Chọn một mốc gợi ý, gõ giờ, hoặc chọn **Thời điểm khác…**.

Bạn có thể gõ `16:30`, `1h`, `7d`, `2w` hoặc `2027-01-15`. Các từ chỉ ngày như `tomorrow` chỉ nhận tiếng Anh.

Hai lựa chọn **Nếu sau ba ngày không ai trả lời** và **Nếu sau một tuần không ai trả lời** chỉ đưa thư lại khi chưa có người trả lời. Các thư này nằm trong hộp **Chờ trả lời**, không nằm trong **Đã hoãn**.

Trong cả hai hộp, mỗi hàng ghi giờ thư quay lại. Thư hoãn bằng chính Gmail không có giờ này. Nhấn giữ một hàng và chọn **Đưa lại hộp thư đến** để lấy lại ngay.

Thư chỉ quay lại khi ứng dụng mở. Có chỗ ứng dụng ghi "Đã tạm ẩn đến"; đó cũng là thư đã hoãn.

## Soạn thư

![Sơ đồ màn hình soạn thư](hinh/soan-thu.png)

1. Đính kèm tệp. Tổng tối đa 25 MB.
2. Gửi.
3. Menu: Mẫu thư, Gửi sau, Mức quan trọng cao, Lưu nháp, Xoá thư nháp.
4. Địa chỉ gửi. Đổi địa chỉ thì chữ ký đổi theo.
5. Gợi ý người nhận.
6. Ký và Mã hoá, khi tài khoản có chứng thư.
7. Tệp đã đính kèm.
8. Nội dung, chỉ có chữ thường.
9. **Kèm thư trước** khi trả lời hoặc chuyển tiếp.

### Gửi và hoàn tác

Sau khi bấm Gửi, thư chờ một lúc để bạn hoàn tác. Chọn thời gian trong Cài đặt: tắt, 5, 10, 20 hoặc 30 giây. Trên bản cài mới, thời gian là 6 giây cho đến khi bạn đổi.

Sau đó ứng dụng báo một trong các kết quả:

- **Đã gửi.**
- **Chờ mạng.** Thư được gửi khi có mạng và bạn làm mới hộp thư.
- **Chưa rõ.** Mất kết nối giữa chừng. Hãy xem mục Đã gửi trước khi gửi lại. Ứng dụng không tự gửi lại.
- **Máy chủ từ chối.** Thư mở lại, kèm lý do.

### Gửi sau

Mở menu và chọn **Gửi sau**, rồi chọn giờ. Thư nằm trong Thư nháp cho tới lúc gửi. Để gửi ngay, đổi giờ hoặc không gửi nữa, vào trang tài khoản, mục **Sẽ gửi sau**.

Thư chỉ đi khi ứng dụng mở. Đừng dùng cho thư phải đi đúng giờ.

### Mức quan trọng cao

Mở menu và chọn **Mức quan trọng cao**. Một dòng có dấu **!** hiện dưới tiêu đề; bấm **Gỡ** để bỏ. Ứng dụng thư của người nhận quyết định cách hiện dấu này. Thư nháp giữ nguyên lựa chọn.

Trong danh sách, dấu **!** đỏ cho biết thư mới nhất của cuộc trò chuyện được gửi như vậy. Thư đã lưu trên máy từ trước chỉ có dấu sau khi danh sách được đọc lại.

### Mẫu thư

Trong menu của màn hình soạn thư, chọn **Mẫu thư** để chèn, lưu, đổi tên hoặc xoá mẫu. Tối đa 100 mẫu.

### Đóng thư đang viết

Nếu thư đã thay đổi, ứng dụng hỏi **Viết tiếp**, **Bỏ** hoặc **Lưu nháp**.

## Người gác cổng

Người gác cổng giữ thư đầu tiên của người lạ, chờ bạn quyết định. Tính năng tắt sẵn và bật riêng cho từng tài khoản, trong trang tài khoản.

1. Hộp thư đến hiện dòng **Người gửi mới đang chờ**. Bấm **Xem**.
2. Chạm một mục để đọc thư trước khi quyết định.
3. Bấm **Cho vào** hoặc **Chặn**. Bạn hoàn tác được ngay sau đó.

Người bạn từng viết, hoặc từng gửi thư cho bạn trước khi bật, không phải chờ. Thư đang chờ vẫn nằm trong hộp thư đến trên máy chủ, nên ứng dụng khác vẫn thấy. Khi tắt tính năng, mọi thư hiện lại.

## Bộ lọc

1. Chọn một tài khoản, mở menu trượt, bấm **Bộ lọc**.
2. Điền điều kiện: người gửi, người nhận, tiêu đề, từ ngữ, có tệp đính kèm. Dùng dấu phẩy để ghi nhiều giá trị.
3. Chọn việc cần làm: Không vào hộp thư đến, Đánh dấu đã đọc, Gắn sao, Chuyển vào thùng rác, đưa vào thư mục.
4. Bật **Áp dụng cho cả thư đã có** nếu muốn xử lý cả thư cũ. Thay đổi này áp dụng trên máy chủ.

Bộ lọc chạy khi ứng dụng làm mới hộp thư. Mỗi tài khoản có tối đa 200 bộ lọc.

## Thư mục

Chọn một tài khoản, mở menu trượt, bấm **Thư mục**.

- **Tạo**: gõ tên. Gõ `Cha/Con` để tạo thư mục nằm trong thư mục khác.
- **Đổi tên**: gõ đường dẫn mới.
- **Xoá**: đọc kỹ câu hỏi xác nhận. Với nhãn Gmail, thư được giữ. Với tài khoản IMAP và Microsoft, **thư trong thư mục bị xoá cùng**.

## Ghi chú

Mục **Ghi chú** trong menu trượt liệt kê mọi ghi chú, có ô tìm. Chạm một ghi chú để mở cuộc trò chuyện. Ghi chú không đồng bộ sang thiết bị khác.

## Cài đặt

![Sơ đồ màn hình cài đặt](hinh/cai-dat.png)

| Cài đặt | Mặc định | Tác dụng |
| --- | --- | --- |
| Hoàn tác gửi thư | 6 giây | Thời gian chờ trước khi thư đi |
| Trích thư khi trả lời | Bật | Kèm thư trước vào thư trả lời |
| Nhắc khi quên tệp đính kèm | Bật | Hỏi lại khi thư nhắc đến tệp mà chưa có tệp |
| Gom thư theo người gửi | Tắt | Một hàng cho mỗi người gửi |
| Luôn tải hình ảnh từ | Trống | Người gửi và tên miền được tải hình dù đã tắt Luôn tải hình ảnh. Chỉ hiện khi có mục |
| Luôn tải hình ảnh | Bật | Tải hình trong thư ngay khi mở |
| Ảnh từ Gravatar | Tắt | Hỏi Gravatar ảnh của người gửi |
| Biểu tượng từ trang web người gửi | Tắt | Lấy biểu tượng từ trang web của họ |

### Trang tài khoản

Chạm một tài khoản trong Cài đặt để mở. Ở đây bạn có thể:

- Tắt tài khoản mà không gỡ. Phải còn ít nhất một tài khoản bật.
- Chọn tài khoản dùng cho thư mới.
- Đổi tên hiển thị và tên người nhận thấy.
- Thêm địa chỉ gửi khác, đặt địa chỉ luôn nhận Bcc.
- Viết chữ ký.
- Xem dung lượng thư trên máy và xoá bớt.
- Bật Người gác cổng, mở Bộ lọc, Thư mục.
- Nhập chứng thư S/MIME.
- Quản lý thư gửi sau và người gửi bị chặn.
- Đăng nhập lại hoặc gỡ tài khoản.

Gỡ tài khoản xoá thư đã lưu trên thiết bị. Thư trên máy chủ không bị ảnh hưởng.

### Chứng thư S/MIME

1. Vào trang tài khoản, chọn nhập chứng thư.
2. Chọn tệp `.p12` hoặc `.pfx` và nhập mật khẩu của tệp.
3. Bật **Ký mọi thư** hoặc **Mã hoá mọi thư** nếu muốn.

Bạn chỉ mã hoá được cho người từng gửi thư có chữ ký cho bạn, vì ứng dụng lấy chứng thư của họ từ thư đó.

### Chuyển cài đặt sang thiết bị khác

1. Bấm **Xuất cài đặt** và chọn nơi lưu.
2. Trên thiết bị mới, bấm **Nhập cài đặt**, chọn tệp và xem lại trước khi đồng ý.
3. Đăng nhập lại từng tài khoản.

Tệp không chứa mật khẩu hay thư. Tệp có chứa ghi chú riêng ở dạng ai mở cũng đọc được, nên hãy cất cẩn thận.

## Xử lý sự cố

| Bạn thấy | Cách làm |
| --- | --- |
| Máy chủ từ chối đăng nhập | Kiểm tra mật khẩu. Với Gmail, iCloud, Yahoo, tạo mật khẩu ứng dụng mới |
| Không tìm thấy máy chủ | Nhập máy chủ bằng tay |
| Không truy cập được kho bảo mật của thiết bị | Mở khoá máy rồi thử lại |
| Bạn đang ngoại tuyến | Kiểm tra mạng, rồi kéo xuống để làm mới |
| Không có thông báo thư mới | Ứng dụng chưa có thông báo. Mở ứng dụng để xem |
| Thư hoãn chưa quay lại, thư hẹn giờ chưa đi | Mở ứng dụng và làm mới |
| Thiếu thư từ người lạ | Mở Người gác cổng, và xem mục Thư rác |
| Thư vào sai chỗ | Xem lại Bộ lọc và Người gửi bị chặn |
| Hình trong thư không hiện | Bấm Tải hình ảnh, hoặc Luôn tải từ… cho người gửi bạn tin |
| Chữ báo lỗi bằng tiếng Anh | Lỗi ít gặp được giữ nguyên lời của lõi thư. Hãy kèm câu đó khi báo lỗi |

## Câu hỏi thường gặp

### HiTechCloud có đọc được thư của tôi không?

Thư đi thẳng giữa thiết bị và máy chủ thư của bạn. Ứng dụng không gửi số liệu sử dụng. Nếu bạn đăng nhập bằng Google hoặc Microsoft, HiTechCloud ID giữ phiên đăng nhập và cấp quyền truy cập ngắn hạn cho ứng dụng.

### Gỡ ứng dụng có mất thư không?

Không. Thư vẫn trên máy chủ. Ghi chú riêng thì chỉ có trên máy, hãy xuất cài đặt trước khi gỡ.

### Đổi ngôn ngữ ở đâu?

Ứng dụng theo ngôn ngữ của hệ thống, có tiếng Anh và tiếng Việt.

### Có chế độ tối không?

Có, theo hệ thống. Nội dung thư HTML vẫn có nền trắng.

### Ứng dụng này có phải của Nimbra không?

Không. Lõi thư là bản HiTechCloud chỉnh sửa từ dự án mã nguồn mở Nimbra. Nhóm Nimbra không phát hành và không hỗ trợ ứng dụng này.

## Báo lỗi

Mở issue trên [kho mã GitHub](https://github.com/hitechcloudvn/hitechcloud-mail-harmony/issues). Ghi:

- Phiên bản ứng dụng và phiên bản lõi thư (dòng cuối trang Cài đặt).
- Mẫu máy và phiên bản HarmonyOS.
- Các bước, điều bạn mong đợi và điều đã xảy ra.

Xoá mật khẩu và địa chỉ thật trước khi gửi. Lỗi bảo mật thì báo riêng theo [SECURITY.md](../../SECURITY.md). Câu hỏi về dịch vụ HiTechCloud gửi qua [support.hitechcloud.vn](https://support.hitechcloud.vn).

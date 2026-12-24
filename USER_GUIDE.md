# 📖 Hướng Dẫn Sử Dụng Ứng Dụng AegisNet (User Guide)

**AegisNet** là ứng dụng tường lửa cá nhân & chặn quảng cáo toàn hệ thống mạnh mẽ, được xây dựng trên nền tảng **Flutter** kết hợp nhân xử lý siêu tốc bằng **Rust Core Engine**.

> **Khả dụng theo nền tảng:** lọc DNS toàn hệ thống đã hoạt động trên **Android**
> (đã kiểm chứng). **iOS** đang hoàn thiện, hiện chỉ chạy giao diện. Trên nền
> tảng không có nhân native, app chạy mô phỏng thuần Dart để giao diện vẫn dùng
> được đầy đủ. Xem [CHANGELOG.md](CHANGELOG.md) để biết chi tiết.

---

## 📋 Mục Lục
1. [Khởi Động & Bật Bảo Vệ Tường Lửa](#1-khởi-động--bật-bảo-vệ-tường-lửa)
2. [Tạm Dừng Bảo Vệ Nhanh (Quick Pause)](#2-tạm-dừng-bảo-vệ-nhanh-quick-pause)
3. [Quản Lý Quy Tắc & Bộ Lọc Quảng Cáo (Rules & Filters)](#3-quản-lý-quy-tắc--bộ-lọc-quảng-cáo-rules--filters)
4. [Xem Nhật Ký Truy Vấn Thời Gian Thực (Live Logs)](#4-xem-nhật-ký-truy-vấn-thời-gian-thực-live-logs)
5. [Xem Thống Kê & Báo Cáo Chi Tiết (Analytics)](#5-xem-thống-kê--báo-cáo-chi-tiết-analytics)
6. [Chế Độ Ngoại Lệ Ứng Dụng (App Split-Tunneling)](#6-chế-độ-ngoại-lệ-ứng-dụng-app-split-tunneling)
7. [Đo Tốc Độ DNS (Speed Test) & Chọn Chủ Đề Neon](#7-đo-tốc-độ-dns-speed-test--chọn-chủ-đề-neon)
8. [Sao Lưu & Phục Hồi Cấu Hình (Export / Import JSON)](#8-sao-lưu--phục-hồi-cấu-hình-export--import-json)
9. [Cài Đặt Bảo Vệ DNS Mã Hóa Cho iOS](#9-cài-đặt-bảo-vệ-dns-mã-hóa-cho-ios-không-cần-tài-khoản-trả-phí)
10. [Khóa Ứng Dụng Bằng Mã PIN](#10-khóa-ứng-dụng-bằng-mã-pin)
11. [Widget Màn Hình Chính (Android)](#11-widget-màn-hình-chính-android)
12. [Mạng Được Bảo Vệ (Android)](#12-mạng-được-bảo-vệ-android)
13. [Ứng Dụng Tự Động Hoá (Android)](#13-ứng-dụng-tự-động-hoá-android)
14. [Chặn Dịch Vụ](#14-chặn-dịch-vụ)

---

## 1. Khởi Động & Bật Bảo Vệ Tường Lửa
* Mở ứng dụng **AegisNet**.
* Tại màn hình **Dashboard**, chạm vào **Nút Nguồn Neon** lớn ở trung tâm màn hình.
* Khi ứng dụng hiển thị nhãn **`PROTECTED`** màu xanh và nút nguồn phát sáng, toàn bộ truy vấn DNS trên thiết bị của bạn đã được bảo vệ.

---

## 2. Tạm Dừng Bảo Vệ Nhanh (Quick Pause)
Khi cần truy cập các trang web hoặc dịch vụ tạm thời bị ảnh hưởng bởi bộ lọc:
* Bên dưới nút nguồn trên màn hình Dashboard, chọn một trong các mốc thời gian tạm dừng:
  * **5m** (Tạm dừng 5 phút)
  * **15m** (Tạm dừng 15 phút)
  * **1h** (Tạm dừng 1 giờ)
* Khi đang tạm dừng, ứng dụng sẽ có đồng hồ đếm ngược. Bạn có thể bấm **`RESUME NOW`** để bật lại bảo vệ ngay lập tức.
* Trên Android, bảo vệ tự bật lại đúng giờ kể cả khi ứng dụng bị đóng trong lúc tạm dừng; thông báo cho biết tạm dừng đến mấy giờ.
* Trên Android cũng có thể tạm dừng ngay từ thông báo: kéo thanh thông báo xuống và bấm **Pause 5 min** dưới *AegisNet Shield*. Thông báo sẽ đếm ngược thời gian còn lại và có nút **Resume** để bật lại bảo vệ sớm. Tạm dừng vẫn kết thúc đúng giờ kể cả khi ứng dụng đã bị đóng.

---

## 3. Quản Lý Quy Tắc & Bộ Lọc Quảng Cáo (Rules & Filters)
Chuyển sang tab **Rules** trên thanh điều hướng dưới:
* **Preset Filter Lists**: Bật/tắt các danh sách lọc mặc định (AdGuard Mobile, EasyList DNS, StevenBlack Hosts, NoCoin).
* **Nút Đồng bộ 🔄 (Sync Live Rules)**: Bấm biểu tượng xoay ở góc trên bên phải để tải và cập nhật quy tắc chặn ad mới nhất từ internet.
* **Nhập danh sách từ tệp (Android)**: Bấm **NHẬP TỆP** rồi chọn một tệp hosts (`0.0.0.0 ads.example.com`) hoặc tệp văn bản mỗi dòng một tên miền. AegisNet kiểm tra từng dòng, bỏ tên miền trùng và những dòng không phải tên miền cần chặn (như `localhost` hay dòng hosts trỏ tới một địa chỉ thật), rồi cho biết đã thêm bao nhiêu tên miền. Danh sách hiện cùng các danh sách khác và chặn ngay. Danh sách chỉ được giữ trên điện thoại này: đồng bộ không tải lại nó, và bản sao lưu cấu hình không mang theo tệp. Bấm biểu tượng thùng rác bên cạnh để xóa.
* **Custom Whitelist & Blacklist**:
  * Nhập tên miền (ví dụ: `mybank.com`) và bấm **ALLOW** để luôn cho phép truy cập.
  * Nhập tên miền (ví dụ: `bad-site.com`) và bấm **BLOCK** để luôn chặn.

---

## 4. Xem Nhật Ký Truy Vấn Thời Gian Thực (Live Logs)
Chuyển sang tab **Logs**:
* Theo dõi tất cả truy vấn tên miền của các ứng dụng trên máy theo thời gian thực.
* Nhãn **`BLOCKED` (Đỏ)**: Các truy vấn quảng cáo/theo dõi đã bị ngăn chặn thành công.
* Nhãn **`ALLOWED` (Xanh)**: Các truy vấn an toàn được đi qua.
* **Cho phép hoặc chặn ngay từ nhật ký**: Chạm vào một dòng để luôn cho phép hoặc luôn chặn tên miền đó, gỡ nó khỏi danh sách đang chứa nó, hoặc sao chép tên. Thay đổi có hiệu lực từ truy vấn kế tiếp; một tên miền chỉ nằm trong một trong hai danh sách.
* **Cho phép trong một lúc**: Chạm vào một dòng rồi chọn 15 phút, 1 giờ hoặc 1 ngày. Hết thời gian, tên miền bị chặn lại, kể cả khi ứng dụng đã đóng; chạm lại vào dòng đó để xem đang cho phép đến lúc nào hoặc chặn lại ngay. Cho phép tạm thời không bao giờ thêm tên miền vào danh sách cho phép.
* Sử dụng ô **Filter domain logs...** ở trên cùng để tìm kiếm tên miền cụ thể.

---

## 5. Xem Thống Kê & Báo Cáo Chi Tiết (Analytics)
Chuyển sang tab **Analytics**:
* Xem **Top 5 Mạng quảng cáo bị chặn nhiều nhất** trên máy của bạn (ví dụ: `doubleclick.net`, `graph.facebook.com`).
* Xem biểu đồ phân bổ số lượng truy vấn theo từng khung giờ trong ngày.

---

## 6. Chế Độ Ngoại Lệ Ứng Dụng (App Split-Tunneling)
Chuyển sang tab **Settings**:
* Tại mục **App-by-App Split Tunneling**, nhập Package Name của ứng dụng (ví dụ: `com.zing.zalo` hoặc `com.vietcombank.mobile`) và bấm **ADD**.
* Các ứng dụng trong danh sách này sẽ đi thẳng ra mạng internet mà không chạy qua Local VPN của AegisNet.
* Thẻ **Ứng dụng mới** (Android) chọn cách xử lý ứng dụng được cài khi đang bật bảo vệ: **Lọc (như trước)**, mặc định; **Bỏ ra khỏi VPN**, cho ứng dụng từ chối chạy khi có VPN; hoặc **Chặn truy vấn của nó** (Android 10 trở lên). Ứng dụng bị bỏ ra hoặc bị chặn luôn có thông báo, và các nút trong thông báo đổi lựa chọn. Bật **Báo cho tôi mỗi ứng dụng mới** để có cả thông báo cho ứng dụng được lọc. Khi khóa ứng dụng đang bật, các nút chỉ làm bảo vệ chặt hơn. Android chỉ báo các ứng dụng có biểu tượng trên màn hình chính, và chỉ khi đang bật bảo vệ.

---

## 7. Đo Tốc Độ DNS (Speed Test) & Chọn Chủ Đề Neon
Chuyển sang tab **Settings**:
* **Chủ đề Cyberpunk Neon**: Chọn 1 trong 4 tông màu chủ đề thích mắt (Neon Cyan, Emerald Green, Electric Purple, Sunset Gold).
* **Đo tốc độ DNS**: Bấm nút **`SPEED TEST`** bên cạnh mục Upstream DNS. Hệ thống sẽ đo độ trễ ($ms$) của các nhà cung cấp DNS và hiển thị nhãn **`FASTEST`** cho DNS nhanh nhất để bạn chọn.
* **Máy chủ DNS tự chọn**: Nhập máy chủ vào ô bên dưới danh sách nhà cung cấp rồi bấm Done. Dùng URL DoH dạng `https://` (`https://dns.nextdns.io/abc123`) hoặc địa chỉ DNS-over-TLS (`tls://1.1.1.1`). Khi máy chủ DoT là địa chỉ IP mà chứng chỉ cấp cho tên miền, thêm tên sau dấu `#`: `tls://94.140.14.14#dns.adguard-dns.com`. Máy chủ DNS-over-QUIC viết theo cùng cách với tiền tố `quic://`: `quic://94.140.14.14#dns.adguard-dns.com`. Giao thức này cần mạng cho phép UDP cổng 853; nếu mạng chặn cổng đó, việc phân giải sẽ lỗi cho tới khi bạn chọn máy chủ khác. Nên dùng địa chỉ IP thay vì tên miền: khi đang bật bảo vệ, tên miền của máy chủ DNS lại phải được phân giải qua chính máy chủ đó.

---

## 8. Sao Lưu & Phục Hồi Cấu Hình (Export / Import JSON)
* Tại mục **Export / Import Configuration** trong tab Settings:
* Bấm **`EXPORT JSON`** để xuất toàn bộ danh sách Whitelist, Blacklist, app ngoại lệ và cấu hình DNS ra file backup dạng JSON.

---

## 9. Cài Đặt Bảo Vệ DNS Mã Hóa Cho iOS (Không Cần Tài Khoản Trả Phí)
Đối với người dùng iPhone / iPad:
* Chuyển sang tab **Settings**.
* Tại mục **iOS Encrypted DNS Profile**, bấm nút **`Install iOS Encrypted DNS Profile`**.
* Hệ thống sẽ tự động tạo cấu hình mã hóa DoH (`.mobileconfig`) và mở trình duyệt Safari.
* Khi iOS hiển thị thông báo **"Profile Downloaded"**, mở ứng dụng **Cài đặt (Settings)** trên iPhone ➔ chọn **Profile Downloaded** (Đã tải về hồ sơ) ➔ bấm **Cài đặt (Install)**.
* Toàn bộ truy vấn DNS trên iPhone của bạn sẽ được bảo vệ bằng DNS mã hóa bảo mật toàn hệ thống!

---

## 10. Khóa Ứng Dụng Bằng Mã PIN
Để người khác cầm điện thoại không tắt được bảo vệ hay nới bộ lọc:
* Trong tab **Settings**, bật **Khóa ứng dụng (PIN)**, chọn mã PIN 4-6 chữ số rồi nhập lại lần nữa.
* Khi bật, AegisNet hỏi mã PIN lúc mở ứng dụng và khi quay lại sau hơn 30 giây ở nền.
* Mã PIN cũng được hỏi trước mọi thao tác làm yếu bảo vệ: tắt hoặc tạm dừng, cho phép một tên miền, tắt một bộ lọc hay một tùy chọn chặn, cho ứng dụng đi ngoài VPN, khôi phục bản sao lưu. Mã vừa nhập trong vòng 1 phút thì không hỏi lại.
* Sai 5 lần liên tiếp thì phải chờ 30 giây; mỗi lần sai tiếp theo thời gian chờ tăng gấp đôi, tối đa 15 phút.
* Khi khóa đang bật, ô **Quick Settings** và widget màn hình chính chỉ mở ứng dụng thay vì tắt bảo vệ, và thông báo không có nút **Pause 5 min**.
* **ĐỔI MÃ PIN** và tắt khóa đều cần mã PIN hiện tại.
* Ứng dụng chỉ lưu mã băm (PBKDF2, có muối) của PIN, không lưu chính mã PIN.
* Quên mã PIN: xóa dữ liệu ứng dụng trong cài đặt Android (các luật và danh sách cũng bị xóa).
* Khóa không ngăn được việc ngắt VPN trong cài đặt VPN của Android, gỡ ứng dụng hay buộc dừng ứng dụng.

---

## 11. Widget Màn Hình Chính (Android)
* Nhấn giữ một chỗ trống trên màn hình chính, chọn **Tiện ích (Widgets)**, tìm **AegisNet** rồi kéo widget **AegisNet Shield** ra màn hình.
* Widget cho biết bảo vệ đang bật, đang tạm dừng (đến mấy giờ) hay đang tắt, và hôm nay đã chặn bao nhiêu truy vấn.
* Chạm vào widget để tắt bảo vệ, kết thúc tạm dừng, hoặc bật bảo vệ. Lần đầu, hoặc sau khi một ứng dụng VPN khác chiếm quyền, widget sẽ mở AegisNet để bạn cho phép VPN.
* Số đã chặn do ứng dụng cung cấp: số được cập nhật khi AegisNet đang mở (khoảng 30 giây một lần), còn không thì là số của lần cuối mở ứng dụng trong ngày. Sang ngày mới, widget nhắc mở ứng dụng cho tới khi ứng dụng đếm lại.

---

## 12. Mạng Được Bảo Vệ (Android)
* Trong **Cài đặt**, mục **Mạng được bảo vệ**, chọn **Mọi mạng** (mặc định), **Chỉ Wi-Fi** hoặc **Chỉ dữ liệu di động**.
* Trên mạng bị loại ra, AegisNet vẫn bật nhưng không lọc, và Bảng điều khiển ghi *Không lọc trên mạng này*. Khi điện thoại sang mạng được chọn, bộ lọc tự bật lại, kể cả khi ứng dụng đã đóng.
* Bật **Bỏ qua các mạng Wi-Fi này** để liệt kê các mạng Wi-Fi không cần bảo vệ, ví dụ mạng ở nhà đã tự lọc. Gõ đúng tên (phân biệt hoa thường) hoặc chạm **THÊM WI-FI HIỆN TẠI**.
* Android chỉ cho ứng dụng có quyền vị trí đọc tên Wi-Fi, nên bật danh sách sẽ xin quyền đó. AegisNet chỉ dùng nó để đọc tên mạng Wi-Fi bạn đang dùng. Không có quyền này, danh sách không được dùng và lựa chọn Wi-Fi / dữ liệu di động vẫn áp dụng.
* Nếu vị trí chỉ được phép khi đang dùng ứng dụng, tên mạng được đọc khi bạn mở AegisNet trên mạng đó. Chọn **Luôn cho phép** để danh sách hoạt động cả khi ứng dụng đã đóng. Vị trí cũng phải được bật trong cài đặt điện thoại.
* Khi bật khóa ứng dụng, việc loại một mạng ra sẽ hỏi mã PIN.

---

## 13. Ứng Dụng Tự Động Hoá (Android)
* Trong **Cài đặt**, bật **Cho phép ứng dụng tự động hoá** để một ứng dụng như Tasker, MacroDroid hay Automate điều khiển bảo vệ. Mặc định tắt, và khi tắt mọi lệnh đều bị từ chối. Khi bật khóa ứng dụng, bật mục này sẽ hỏi mã PIN.
* Trong **Ứng dụng được phép**, thêm ứng dụng tự động hoá: gõ tên gói (ví dụ `net.dinglisch.android.taskerm` cho Tasker) hoặc chạm nút ứng dụng để chọn một ứng dụng đã cài. Danh sách mặc định trống, và lệnh từ ứng dụng không có trong danh sách bị từ chối. Khi bật khóa ứng dụng, thêm ứng dụng sẽ hỏi mã PIN. Cả công tắc lẫn danh sách đều không được lưu vào bản sao lưu.
* **Ai gửi lệnh.** Từ Android 14, Android cho AegisNet biết ứng dụng nào gửi broadcast, nhưng chỉ khi ứng dụng đó chọn chia sẻ. Nhiều ứng dụng tự động hoá không chia sẻ, và Android cũ hơn thì không bao giờ cho biết. Lệnh mà Android không xác định được người gửi chỉ được nhận nếu có extra `sender` là tên gói của một ứng dụng trong danh sách. AegisNet không kiểm tra được tên đó (ứng dụng nào cũng ghi được), nên lệnh như vậy chỉ được **bật** bảo vệ; tắt, tạm dừng và hỏi trạng thái sẽ trả `sender_unknown`. Muốn dùng mọi lệnh, ứng dụng tự động hoá phải chia sẻ danh tính (Android 14 trở lên).
* Gửi một **broadcast** tới gói `com.aegisnet.app`, lớp `com.aegisnet.app.AutomationReceiver`, với một trong các action sau:

| Action | Extra | Tác dụng |
|---|---|---|
| `com.aegisnet.app.automation.PROTECTION_ON` | | Bật bảo vệ, hoặc kết thúc tạm dừng |
| `com.aegisnet.app.automation.PROTECTION_OFF` | | Tắt bảo vệ |
| `com.aegisnet.app.automation.PAUSE` | `minutes`: 1 đến 60 | Tạm dừng bảo vệ; tự bật lại khi hết giờ |
| `com.aegisnet.app.automation.GET_STATUS` | | Chỉ trả lời trạng thái |

* Thêm extra `reply_package` là tên gói của ứng dụng tự động hoá để nhận câu trả lời qua broadcast `com.aegisnet.app.automation.STATUS`. Bên gửi chờ kết quả của ordered broadcast cũng nhận cùng các giá trị đó. Câu trả lời có `result` (`ok` hoặc `error`), `error`, `running`, `protected`, `paused`, `paused_until` (ms, 0 khi không tạm dừng), `network_left_out` và `last_error`.
* Câu trả lời chỉ có `running`, `protected`, `paused`, `paused_until`, `network_left_out` và `last_error` với ứng dụng mà Android đã xác định. Broadcast trả lời chỉ gửi tới gói có trong danh sách.
* Mã lỗi: `automation_disabled` (mục cài đặt đang tắt), `sender_unknown` (Android không cho biết người gửi, và không có extra `sender` hoặc lệnh cần ứng dụng đã được xác định), `sender_not_allowed` (ứng dụng gửi không có trong danh sách), `unknown_action`, `missing_minutes`, `invalid_minutes`, `minutes_out_of_range`, `vpn_consent_missing` (mở AegisNet một lần và đồng ý VPN), `not_running` (tạm dừng cần bảo vệ đang bật), `app_locked` (khi bật khóa ứng dụng chỉ nhận lệnh bật và hỏi trạng thái), `start_refused` (Android không cho bật bảo vệ từ nền; hãy mở AegisNet).
* Bật bảo vệ cần một lúc: `ok` nghĩa là lệnh đã được nhận. Gửi `GET_STATUS` sau vài giây để xem `protected`.
* Thẻ cài đặt có cùng danh sách ở mục **Tham chiếu intent**, kèm nút **Sao chép**.

---

## 14. Chặn Dịch Vụ
* Trong **Cài đặt**, tìm mục **Chặn dịch vụ** rồi chạm **CHỌN DỊCH VỤ**. Bật một dịch vụ (TikTok, YouTube, Instagram / Threads, Snapchat, X, Discord, Reddit, Twitch, Netflix hoặc Roblox) để chặn nó cả trong ứng dụng lẫn trình duyệt, cho mọi người dùng thiết bị.
* Dịch vụ bị chặn sẽ bị chặn cả ngày. Chạm **Thêm giờ cho phép** rồi chọn giờ bắt đầu và giờ kết thúc để cho phép mỗi ngày trong khung giờ đó, ví dụ từ 17:00 đến 19:00. Khung giờ có thể qua nửa đêm. **Bỏ giờ cho phép** sẽ chặn lại cả ngày.
* Khung giờ tự bắt đầu và kết thúc khi đang bật bảo vệ, kể cả khi đã đóng AegisNet. Lúc bắt đầu có thể trễ tối đa một phút.
* Khi bật khóa ứng dụng, việc bỏ chặn một dịch vụ, thêm giờ cho phép hoặc kéo dài giờ cho phép sẽ hỏi mã PIN.
* Danh sách của bạn được ưu tiên: tên miền trong danh sách cho phép luôn dùng được, còn tên miền trong danh sách chặn vẫn bị chặn trong giờ cho phép.
* **Những gì không làm được:** ứng dụng tự dùng DNS mã hóa riêng hoặc địa chỉ cố định có thể vượt qua, và các ứng dụng, mạng bạn đã loại ra hay nhà cung cấp DNS riêng tư đặt trong Android cũng vậy. Video, trò chơi hoặc cuộc trò chuyện đang mở có thể còn chạy thêm một lúc. Khung giờ tính theo đồng hồ của thiết bị.
* Chặn YouTube cũng dừng video YouTube nằm trong trang web và ứng dụng khác; đăng nhập Google vẫn hoạt động. Đăng nhập nơi khác bằng tài khoản của dịch vụ bị chặn sẽ không dùng được. Trong giờ cho phép, các danh sách lọc không áp dụng cho địa chỉ riêng của dịch vụ đó.
* Facebook và Telegram không có trong danh sách: chặn tên miền của Facebook sẽ làm hỏng **Đăng nhập bằng Facebook** trong ứng dụng khác, còn Telegram kết nối tới địa chỉ cố định.

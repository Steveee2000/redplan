# RedPlan v1.2 — Ghi Chú Phát Hành & Danh Sách Đầy Đủ Chức Năng

- **Tên ứng dụng:** RedPlan
- **Phiên bản:** `v1.2` (Build `2`)
- **Nhà sáng tạo:** **WASystem**
- **Nền tảng:** Độc quyền **iPhone (iOS 16.0 trở lên)** — `TARGETED_DEVICE_FAMILY = 1`, `UIDeviceFamily = [1]`
- **Bundle ID:** `com.wasystem.redplan`
- **Ngày phát hành:** 29/12/2026
- **Kho mã nguồn:** https://github.com/vhqt/redplan

---

## Tổng quan bản phát hành v1.2

**RedPlan v1.2** là phiên bản hoàn chỉnh kết hợp giữa **ứng dụng lập kế hoạch – quản lý công việc theo thời gian** và **trung tâm theo dõi bóng đá Manchester United đầy đủ chức năng như FotMob**, dành riêng cho người dùng iPhone. Toàn bộ lịch thi đấu, bảng xếp hạng, đội hình và tin tức đều được lọc nghiêm ngặt **chỉ dành cho đội nam Manchester United ở tất cả các giải đấu (loại trừ 100% giải nữ)**.

---

## Toàn bộ chức năng có trong RedPlan v1.2

### 1. Lập kế hoạch & Quản lý công việc theo thời gian
- **Tạo, sửa, xóa và hoàn thành công việc** với thời điểm bắt đầu, thời lượng linh hoạt (`30p`, `45p`, `1g`, `1g30`, `2g` hoặc tùy chỉnh), ghi chú chi tiết và rung phản hồi xúc giác (*Haptic Feedback*).
- **6 danh mục công việc có màu sắc & biểu tượng riêng:**
  - Công việc
  - Học tập
  - Cá nhân
  - Sức khỏe
  - Cuộc họp
  - **Trận bóng khác** *(dành cho các trận bóng ngoài MU để hệ thống tránh trùng lịch với MU)*
- **3 mức độ ưu tiên:** Cao, Trung bình, Thấp.
- **Nhắc nhở linh hoạt cho từng công việc:** Đúng giờ, Trước 5 phút, 15 phút, 30 phút, 1 giờ hoặc Tắt.
- **Chế độ Linh hoạt / Cố định:** Cho phép chọn công việc nào được tự động dời nếu trùng giờ đá bóng của MU, công việc nào khóa cố định giờ.
- **Thống kê nhanh trong ngày:** Hiển thị tiến độ hoàn thành công việc hôm nay, số trận MU sắp tới và trạng thái an toàn lịch trình (*Không trùng lịch*).

### 2. Tích hợp Lịch thông minh & Apple Calendar (iPhone)
- **Lịch tháng tiếng Việt tích hợp sẵn (`T2` → `CN`):**
  - Đánh dấu chấm đỏ vào các ngày có trận đấu của Manchester United (chấm sáng nổi bật khi trận đang đá trực tiếp).
  - Đánh dấu chấm xanh cho ngày có kế hoạch công việc.
  - Chạm vào bất kỳ ngày nào để xem dòng thời gian kết hợp giữa công việc và khung giờ xem bóng đá MU, đồng thời thêm nhanh công việc cho ngày đó.
  - Nút **Về hôm nay** quay nhanh về ngày hiện tại.
- **Đồng bộ trực tiếp với Lịch iPhone (Apple Calendar / EventKit):**
  - Tự động tạo lịch riêng mang tên **`RedPlan - Man Utd`** (màu đỏ Quỷ Đỏ) trong ứng dụng Lịch mặc định của iPhone.
  - Hỗ trợ đồng bộ 1 chạm hoặc tự động đồng bộ mỗi khi thay đổi kế hoạch, cập nhật thông minh không tạo sự kiện trùng lặp.

### 3. Lịch thi đấu Manchester United ở mọi giải đấu (TRỪ giải nữ)
- **Đầy đủ các giải đấu của đội 1 nam Manchester United:**
  - Ngoại hạng Anh (*Premier League*)
  - UEFA Champions League
  - UEFA Europa League
  - UEFA Conference League
  - FA Cup
  - Carabao Cup (*EFL Cup*)
  - Community Shield
  - Siêu cúp Châu Âu, FIFA Club World Cup & Giao hữu CLB
- **Bộ lọc loại trừ giải nữ & đội trẻ nghiêm ngặt (`MatchFilter`):**
  - Tự động loại bỏ 100% các giải đấu, đội bóng và bài viết liên quan đến bóng đá nữ (WSL, Women's Champions League, Women's FA Cup, MU Women...) cũng như đội trẻ (U21, U18, Academy).
- **Nguồn dữ liệu trực tiếp + Dự phòng + Offline Cache:**
  - Nguồn chính: ESPN Soccer API (thời gian thực, không cần API key).
  - Nguồn dự phòng tự động: TheSportsDB.
  - Tự lưu bộ nhớ đệm trên iPhone để mở app xem lịch ngay lập tức kể cả khi mất mạng.
- **Bộ lọc trong tab Trận MU:** Tách rõ *Sắp đá* / *Kết quả* (kèm nhãn **Thắng / Hòa / Thua**) và thanh lọc nhanh theo từng giải đấu.

### 4. Tự động đưa thời gian xem trận đấu vào lịch & Tránh đụng trận khác
- **Tự động chèn khung giờ xem bóng đá (`MatchWatchBlock`):**
  - Hệ thống tự động tạo khối thời gian bảo vệ cho mọi trận MU sắp tới trong dòng thời gian hằng ngày.
  - Tùy chỉnh linh hoạt: thời gian chuẩn bị trước bóng lăn (`0 / 10 / 15 / 30 phút`), thời lượng xem (`105 / 120 / 135 / 150 phút`) và **tự cộng thêm 25 phút dự phòng hiệp phụ/luân lưu** cho các giải Cúp.
- **Chống đụng giữa các trận đấu ("tránh đụng trận khác"):**
  - Tự loại bỏ dữ liệu trùng lặp giữa các nguồn.
  - Tự động co gọn phần đệm nếu 2 trận đấu sát giờ nhau để không bao giờ chồng lấn trên lịch.
  - Tự ưu tiên giải đấu chính (Champions League > Ngoại hạng Anh > Europa > FA Cup > Carabao Cup > Giao hữu) nếu có lịch trùng giờ.
- **Tự động dời công việc & trận bóng khác:**
  - Khi trận MU trùng với công việc linh hoạt hoặc mục *Trận bóng khác*, `ScheduleConflictEngine` tự động tìm khung giờ trống gần nhất trong khung giờ sinh hoạt (mặc định `07:00 – 23:00`, bước nhảy 15 phút) để dời việc đi, không đụng bất kỳ trận đấu hay công việc nào khác.
  - Hiển thị biểu ngữ thông báo chi tiết việc nào vừa được tự động dời, kèm tùy chọn **Khôi phục giờ cũ (Khóa cố định)** nếu người dùng muốn giữ nguyên.
  - Với công việc khóa cố định bị trùng giờ MU, hệ thống hiển thị cảnh báo kèm nút **Dời ngay** sang khung giờ trống gợi ý.
- **Kiểm tra trùng lịch tức thì ngay lúc tạo/sửa công việc:**
  - Cảnh báo ngay khi giờ bạn chọn đụng trận MU hoặc việc khác + nút 1 chạm **Tự chọn khung giờ trống gần nhất**.

### 5. Thông báo đúng giờ & Cập nhật kết quả theo thời gian thực
- **Thông báo cục bộ thông minh trên iPhone (`UNUserNotificationCenter`):**
  - Nhắc trước giờ bóng lăn (tùy chọn `5 / 10 / 15 / 30 / 60 phút`) và thông báo **đúng giờ khai cuộc** (*Time-Sensitive Notification*).
  - Tự động nhắc công việc theo thời gian người dùng đã chọn.
  - **Thông báo trực tiếp tức thì (Real-Time Alerts):** tự động phát thông báo kèm âm thanh ngay khi có **Bàn thắng (kèm tên cầu thủ ghi bàn & phút)**, **Nghỉ giữa hiệp (HT)** hoặc **Hết giờ (FT)** — hiển thị ngay cả khi đang mở ứng dụng (kèm thanh Toast trực tiếp).
  - Nút **Gửi thông báo thử ngay** trong mục Cài đặt để kiểm tra tức thì sau 3 giây.
- **Cập nhật tỷ số trực tiếp theo thời gian thực:**
  - Thẻ Hero trên màn hình chính tự đếm ngược đến giờ bóng lăn hoặc chuyển sang chế độ **TRỰC TIẾP** với chấm đỏ nhấp nháy, phút thi đấu và tỷ số live.
  - Tự động gọi API làm mới liên tục theo chu kỳ tùy chỉnh (`15s / 20s / 30s / 60s`) khi trận đấu nằm trong khung giờ thi đấu.
  - Hỗ trợ **Background App Refresh** (`BGAppRefreshTask`) để iOS làm mới dữ liệu trận đấu trong nền.
  - **Chế độ mô phỏng trận trực tiếp** *(tùy chọn trong Cài đặt, mặc định Tắt)* giúp trải nghiệm trước tính năng cập nhật tỷ số, đội hình 2D và thông báo bàn thắng real-time bất cứ lúc nào.

### 6. Trải nghiệm bóng đá đầy đủ chuẩn FotMob
- **Match Center 5 tab chuyên sâu khi chạm vào bất kỳ trận đấu nào:**
  1. **Tổng quan:** Bảng điểm lớn, danh sách cầu thủ ghi bàn ngay dưới tỷ số, sân vận động & số lượng khán giả, khung giờ xem tự động, **Phong độ 5 trận gần nhất (`T / H / B`)** của cả 2 đội và dòng thời gian diễn biến (bàn thắng, kiến tạo, penalty, phản lưới, thẻ vàng/đỏ, thay người).
  2. **Đội hình (Sân cỏ 2D):** Vẽ sân cỏ chia sọc chuẩn FotMob hiển thị đầy đủ **22 cầu thủ đá chính theo đúng sơ đồ chiến thuật** (`4-2-3-1`, `4-3-3`, `3-4-2-1`...), số áo, **điểm chấm phong độ cầu thủ**, biểu tượng bàn thắng / thẻ phạt / rời sân và danh sách **Ghế dự bị** (đánh dấu người vào sân). Chạm vào từng cầu thủ để xem bảng thống kê cá nhân trong trận.
  3. **Thống kê:** 13 thanh so sánh trực quan giữa hai đội (*Kiểm soát bóng, Tổng cú sút, Sút trúng đích, Chuyền chính xác, Tổng đường chuyền, Phạt góc, Việt vị, Tắc bóng, Đánh chặn, Phạm lỗi, Thẻ vàng, Thẻ đỏ, Cứu thua*).
  4. **Tường thuật:** Diễn biến văn bản trực tiếp từng phút mới nhất trên cùng, làm nổi bật các tình huống bàn thắng, thẻ phạt và cột mốc hiệp đấu.
  5. **Bảng XH:** Bảng xếp hạng trực tiếp của giải đấu trận đó với highlight nổi bật cả 2 đội đang thi đấu.
- **Tab riêng `BXH & MU` (Trung tâm CLB):**
  - **Bảng xếp hạng trực tiếp:** Hỗ trợ chuyển nhanh 4 giải đấu nam (**Ngoại hạng Anh 20 đội**, **UEFA Champions League 36 đội**, **UEFA Europa League**, **UEFA Conference League**); có thẻ tóm tắt thứ hạng Manchester United, tô màu vùng dự Cúp Châu Âu / Play-off / Xuống hạng và bảng chú thích tiếng Việt.
  - **Đội hình MU mùa giải:** Thẻ **Vua phá lưới**, **Vua kiến tạo**, **Ra sân nhiều nhất**; thanh tìm kiếm theo tên/số áo/quốc tịch; bộ lọc vị trí (*Thủ môn, Hậu vệ, Tiền vệ, Tiền đạo*); chạm xem hồ sơ chi tiết mùa giải của từng cầu thủ.
  - **Tin tức MU:** Cập nhật các bài viết mới nhất về đội nam Manchester United kèm ảnh bìa 16:9, thời gian đăng tương đối và liên kết đọc bài đầy đủ.

### 7. Thiết kế iPhone-Only & Dấu ấn thương hiệu WASystem
- Giao diện tối mặc định mang phong cách **Old Trafford Crimson & Obsidian** đồng bộ với biểu tượng RedPlan (hỗ trợ chuyển sang chế độ *Sáng* hoặc *Theo hệ thống* trong Cài đặt).
- Thanh điều hướng 5 tab gọn đẹp cho mọi kích thước iPhone: **Hôm nay** · **Lịch** · **Trận MU** · **BXH & MU** · **Cài đặt**.
- Ghi nhận thông tin **Nhà sáng tạo: WASystem** (`© 2026 WASystem`) đầy đủ trong giao diện Cài đặt, màn hình hệ thống và metadata Xcode.

---

## Hướng dẫn cài đặt bản v1.2 lên iPhone

1. **Qua GitHub Actions (Không cần máy Mac):**
   - Mở tab **Actions** tại https://github.com/vhqt/redplan/actions -> chọn bản build **Build RedPlan iPhone IPA (Unsigned)** mới nhất -> tải artifact **`RedPlan-iPhone-IPA`** -> giải nén lấy `RedPlan.ipa`.
   - Cài đặt lên iPhone bằng **Sideloadly**, **AltStore**, **SideStore** hoặc **TrollStore**.
2. **Qua Xcode trên máy Mac:**
   - Mở `RedPlan.xcodeproj`, chọn Team Apple ID tại *Signing & Capabilities*, cắm iPhone (iOS 16+) và nhấn **Run (`⌘R`)**.

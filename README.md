# RedPlan — Lập Kế Hoạch & Lịch Đá Manchester United (Dành Riêng Cho iPhone)

> **Nhà sáng tạo:** **WASystem**

**RedPlan** là ứng dụng lập kế hoạch và quản lý công việc theo thời gian **chỉ hoạt động trên iPhone** (iOS 16+), tích hợp lịch thông minh và lịch thi đấu trực tiếp của **đội nam Manchester United ở tất cả các giải đấu (loại trừ hoàn toàn giải nữ)**.

---

## Tính năng nổi bật

1. **Quản lý công việc & lập kế hoạch theo thời gian**
   - Thêm, sửa, xóa, hoàn thành công việc theo khung giờ cụ thể, mức ưu tiên, danh mục (bao gồm cả danh mục **"Trận bóng khác"**) và nhắc nhở trước giờ.
   - Giao diện tối (Old Trafford Crimson & Obsidian) thiết kế tối ưu thao tác một tay trên iPhone.

2. **Tích hợp lịch thông minh & Apple Calendar**
   - Lịch tháng tiếng Việt tích hợp ngay trong app, đánh dấu rõ ngày có trận đấu của Manchester United và ngày có công việc.
   - Hỗ trợ **đồng bộ 1 chạm sang ứng dụng Lịch của iPhone** (`EventKit` — lịch riêng **RedPlan - Man Utd**).

3. **Lịch thi đấu Manchester United mọi giải đấu (TRỪ giải nữ)**
   - Tự động cập nhật lịch thi đấu đội nam Manchester United ở tất cả các giải đấu: **Ngoại hạng Anh (Premier League), UEFA Champions League, UEFA Europa League, FA Cup, Carabao Cup, Community Shield, Giao hữu CLB...**
   - Bộ lọc `MatchFilter` kiểm duyệt nghiêm ngặt theo mã giải và tên đội, **loại bỏ 100% các giải đấu và đội bóng nữ** (WSL, Women's Champions League, Women's FA Cup, MU Women...).
   - Nguồn dữ liệu trực tiếp từ ESPN Soccer API kèm nguồn dự phòng TheSportsDB và bộ nhớ đệm cục bộ.

4. **Tự động đưa thời gian xem trận đấu vào lịch & Tránh đụng trận khác**
   - `ScheduleConflictEngine` tự động chèn khung giờ xem bóng đá MU (bao gồm thời gian chuẩn bị trước trận + thời lượng trận + dự phòng hiệp phụ giải Cúp) vào lịch hàng ngày.
   - **Tránh đụng giữa các trận đấu**: Tự loại bỏ trùng lặp, cắt phần đệm sát giờ giữa 2 trận liên tiếp và ưu tiên giải đấu chính nếu trùng lịch.
   - **Tránh đụng công việc & trận bóng khác**: Tự động dời công việc linh hoạt hoặc trận bóng khác sang khung giờ trống gần nhất trong ngày, đồng thời cảnh báo & gợi ý khung giờ trống 1 chạm ngay khi bạn tạo kế hoạch mới.

5. **Thông báo đúng giờ & Cập nhật kết quả theo thời gian thực**
   - Tự động lên lịch thông báo trước giờ bóng lăn (tùy chọn 5/10/15/30/60 phút) và đúng giờ khai cuộc.
   - Tự động cập nhật tỷ số, phút thi đấu, cầu thủ ghi bàn, thẻ phạt và thống kê trận đấu theo thời gian thực (chu kỳ 15–60 giây khi trận đang diễn ra) + bắn thông báo ngay khi có **bàn thắng**, **nghỉ giữa hiệp** hoặc **hết giờ**.
   - Tích hợp sẵn **Chế độ mô phỏng trận trực tiếp** trong mục *Cài đặt* để bạn có thể kiểm thử thông báo bàn thắng & cập nhật tỷ số real-time bất cứ lúc nào.

6. **Trải nghiệm bóng đá đầy đủ như FotMob**
   - **Sân cỏ 2D & Đội hình ra sân (`FootballPitchView`)**: Sơ đồ chiến thuật trực quan của cả 2 đội (`4-2-3-1`, `4-3-3`, `3-4-2-1`...), chấm điểm từng cầu thủ, biểu tượng bàn thắng/thẻ phạt/thay người, danh sách dự bị và bảng thống kê chi tiết khi chạm vào từng cầu thủ.
   - **Match Center 5 tab**: *Tổng quan* (phong độ 5 trận gần nhất + diễn biến chính), *Đội hình*, *Thống kê chuyên sâu*, *Tường thuật trực tiếp từng phút*, và *Bảng xếp hạng* ngay trong trận đấu.
   - **Tab BXH & CLB MU**:
     - **Bảng xếp hạng trực tiếp**: Ngoại hạng Anh (20 đội), UEFA Champions League (36 đội), UEFA Europa League, UEFA Conference League kèm màu phân vùng Cúp Châu Âu / xuống hạng và làm nổi bật Manchester United.
     - **Đội hình MU mùa giải**: Toàn bộ danh sách đội 1 nam chia theo Thủ môn / Hậu vệ / Tiền vệ / Tiền đạo, Top Vua phá lưới / Kiến tạo / Ra sân và hồ sơ thống kê từng cầu thủ.
     - **Tin tức MU**: Cập nhật bản tin mới nhất về Manchester United kèm ảnh nổi bật.

---

## Cấu trúc dự án

```text
RedPlan/
├── App/RedPlanApp.swift              # Entry point iPhone-only + Background App Refresh
├── Models/                           # MatchModels, PlanTask, ScheduleModels
├── Services/
│   ├── MatchFilter.swift             # Lọc đội nam MU mọi giải, trừ giải nữ
│   ├── ESPNParser.swift              # Phân tích JSON lịch & diễn biến trực tiếp
│   ├── FootballAPIService.swift      # Gọi API thời gian thực + fallback TheSportsDB
│   ├── ScheduleConflictEngine.swift  # Tự chèn giờ xem trận & chống trùng lịch
│   ├── NotificationManager.swift     # Thông báo lịch & báo bàn thắng real-time
│   ├── CalendarSyncManager.swift     # Đồng bộ Apple Calendar (EventKit)
│   └── PersistenceStore.swift        # Lưu trữ dữ liệu cục bộ
├── ViewModels/RedPlanViewModel.swift # Quản lý trạng thái & vòng lặp polling real-time
└── Views/                            # Today, Calendar, Matches, MatchDetail, Settings
```

---

## Cách cài đặt lên iPhone

### Cách 1: Tải file `.ipa` tự động từ GitHub Actions (Không cần máy Mac)
1. Vào tab **Actions** trên GitHub repository này.
2. Chọn workflow **Build RedPlan iPhone IPA (Unsigned)** mới nhất đã chạy thành công.
3. Tải artifact **RedPlan-iPhone-IPA** và giải nén để lấy file `RedPlan.ipa`.
4. Cài `RedPlan.ipa` vào iPhone bằng **Sideloadly**, **AltStore**, **SideStore** hoặc **TrollStore**.

### Cách 2: Build trực tiếp bằng Xcode trên máy Mac
1. Mở `RedPlan.xcodeproj` bằng Xcode 15/16 trở lên.
2. Chọn target **RedPlan** -> tab **Signing & Capabilities** -> chọn Team (Apple ID của bạn).
3. Cắm iPhone (iOS 16+) và nhấn **Run (⌘R)**.

# Danh Mục Kiểm Tra Chức Năng — RedPlan v1.2 (WASystem)

| STT | Nhóm chức năng | Tính năng cụ thể | Trạng thái | Thành phần mã nguồn |
| :-: | :--- | :--- | :-: | :--- |
| 1 | **Độc quyền iPhone** | Khóa chỉ chạy trên iPhone (`TARGETED_DEVICE_FAMILY=1`, `UIDeviceFamily=[1]`, khóa hướng dọc + kiểm tra runtime) | Hoàn thành | `RedPlanApp.swift`, `Info.plist`, `project.pbxproj` |
| 2 | **Thương hiệu & Icon** | Tên ứng dụng **RedPlan**, nhà sáng tạo **WASystem**, icon `AppIcon` & `BrandLogo` chuẩn iOS | Hoàn thành | `Assets.xcassets`, `SettingsView.swift`, `Info.plist` |
| 3 | **Quản lý công việc** | Thêm/sửa/xóa/hoàn thành việc theo giờ, 6 danh mục (gồm *Trận bóng khác*), 3 mức ưu tiên, nhắc nhở, linh hoạt/cố định | Hoàn thành | `PlanTask.swift`, `TodayView.swift`, `TaskEditorSheet.swift` |
| 4 | **Tích hợp Lịch** | Lịch tháng tiếng Việt đánh dấu trận MU & công việc + đồng bộ Apple Calendar (`EventKit`) tạo lịch `RedPlan - Man Utd` | Hoàn thành | `CalendarTabView.swift`, `CalendarSyncManager.swift` |
| 5 | **Lịch MU (Trừ giải nữ)** | Lấy đủ Ngoại hạng Anh, UCL, UEL, UECL, FA Cup, Carabao Cup, Giao hữu; bộ lọc regex loại 100% giải nữ & đội trẻ; fallback TheSportsDB + offline cache | Hoàn thành | `MatchFilter.swift`, `ESPNParser.swift`, `FootballAPIService.swift` |
| 6 | **Tự chèn giờ xem & Chống trùng** | Tự chèn khung xem MU (+ đệm trước trận + 25p giải Cúp); chống đụng giữa 2 trận; tự dời công việc linh hoạt & trận bóng khác sang giờ trống; cảnh báo + gợi ý 1 chạm | Hoàn thành | `ScheduleConflictEngine.swift`, `TimelineRowViews.swift` |
| 7 | **Thông báo & Real-Time** | Nhắc trước trận & đúng giờ khai cuộc; polling 15–60s; báo ngay bàn thắng / HT / FT; Background App Refresh; nút thử thông báo; chế độ mô phỏng trận trực tiếp | Hoàn thành | `NotificationManager.swift`, `RedPlanViewModel.swift` |
| 8 | **Đội hình sân cỏ 2D (FotMob)** | Sơ đồ chiến thuật 2 đội trên sân cỏ 2D, điểm chấm cầu thủ, biểu tượng bàn thắng/thẻ/thay người, ghế dự bị, bảng thống kê từng cầu thủ | Hoàn thành | `FootballPitchView.swift`, `FotMobModels.swift`, `FotMobParser.swift` |
| 9 | **Match Center 5 tab (FotMob)** | Tổng quan (ghi bàn, khán giả, phong độ 5 trận, diễn biến), Đội hình, 13 Thống kê so sánh, Tường thuật từng phút, Bảng XH trong trận | Hoàn thành | `MatchDetailSheet.swift` |
| 10 | **Bảng xếp hạng (FotMob)** | BXH trực tiếp Ngoại hạng Anh (20 đội), UCL (36 đội), Europa League, Conference League; màu phân vùng & thẻ thứ hạng MU | Hoàn thành | `StandingsView.swift`, `ClubHubView.swift` |
| 11 | **Đội hình MU & Tin tức (FotMob)** | Danh sách đội 1 nam MU theo vị trí, Vua phá lưới/Kiến tạo/Ra sân, tìm kiếm, hồ sơ cầu thủ mùa giải & Tin tức MU mới nhất | Hoàn thành | `SquadView.swift`, `NewsView.swift` |
| 12 | **CI/CD & Kiểm thử** | 46/46 unit test tự động (`RedPlanCoreTests`) + GitHub Actions tự build file `RedPlan.ipa` trên `macos-latest` | Hoàn thành | `Tests/RedPlanCoreTests.swift`, `.github/workflows/build-ipa.yml` |

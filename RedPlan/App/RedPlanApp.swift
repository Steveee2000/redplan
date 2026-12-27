import BackgroundTasks
import SwiftUI
import UIKit

@main
struct RedPlanApp: App {
    @StateObject private var viewModel = RedPlanViewModel.shared
    @Environment(\.scenePhase) private var scenePhase

    static let backgroundRefreshID = "com.wasystem.redplan.refresh"

    init() {
        Self.registerBackgroundRefresh()
    }

    var body: some Scene {
        WindowGroup {
            Group {
                if UIDevice.current.userInterfaceIdiom == .phone {
                    RootTabView(viewModel: viewModel)
                } else {
                    iPhoneOnlyNoticeView
                }
            }
            .onChange(of: scenePhase) { newPhase in
                switch newPhase {
                case .active:
                    viewModel.handleSceneActive()
                case .background:
                    Self.scheduleNextBackgroundRefresh()
                default:
                    break
                }
            }
        }
    }

    private var iPhoneOnlyNoticeView: some View {
        VStack(spacing: 16) {
            Image("BrandLogo")
                .resizable()
                .scaledToFit()
                .frame(width: 96, height: 96)
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            Text("RedPlan chỉ hỗ trợ trên iPhone")
                .font(.title2.bold())
            Text("Ứng dụng lập kế hoạch và cập nhật lịch thi đấu Manchester United này được thiết kế độc quyền cho iPhone bởi WASystem.")
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black.ignoresSafeArea())
        .preferredColorScheme(.dark)
    }

    private static func registerBackgroundRefresh() {
        BGTaskScheduler.shared.register(forTaskWithIdentifier: backgroundRefreshID, using: nil) { task in
            guard let refreshTask = task as? BGAppRefreshTask else {
                task.setTaskCompleted(success: false)
                return
            }
            scheduleNextBackgroundRefresh()

            let work = Task { @MainActor in
                let success = await RedPlanViewModel.shared.performBackgroundRefresh()
                refreshTask.setTaskCompleted(success: success)
            }
            refreshTask.expirationHandler = {
                work.cancel()
            }
        }
    }

    private static func scheduleNextBackgroundRefresh() {
        let request = BGAppRefreshTaskRequest(identifier: backgroundRefreshID)
        request.earliestBeginDate = Date(timeIntervalSinceNow: 15 * 60)
        try? BGTaskScheduler.shared.submit(request)
    }
}

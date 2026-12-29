import SwiftUI

/// Giao diện 4 tab chính tối ưu thao tác một tay trên iPhone.
public struct RootTabView: View {
    @ObservedObject var viewModel: RedPlanViewModel
    @State private var selectedTab: Int = 0

    public init(viewModel: RedPlanViewModel) {
        self.viewModel = viewModel
    }

    private var preferredScheme: ColorScheme? {
        switch viewModel.settings.appearanceMode {
        case 1: return .light
        case 2: return .dark
        default: return nil
        }
    }

    private var liveMatchBadge: String? {
        viewModel.liveMatch != nil ? "LIVE" : nil
    }

    public var body: some View {
        ZStack(alignment: .top) {
            TabView(selection: $selectedTab) {
                TodayView(viewModel: viewModel)
                    .tabItem {
                        Label("Hôm nay", systemImage: "flame.fill")
                    }
                    .tag(0)

                CalendarTabView(viewModel: viewModel)
                    .tabItem {
                        Label("Lịch", systemImage: "calendar")
                    }
                    .tag(1)

                MatchesView(viewModel: viewModel)
                    .tabItem {
                        Label("Trận MU", systemImage: "soccerball")
                    }
                    .badge(liveMatchBadge)
                    .tag(2)

                ClubHubView(viewModel: viewModel)
                    .tabItem {
                        Label("BXH & MU", systemImage: "trophy.fill")
                    }
                    .tag(3)

                SettingsView(viewModel: viewModel)
                    .tabItem {
                        Label("Cài đặt", systemImage: "slider.horizontal.3")
                    }
                    .tag(4)
            }
            .tint(RedPlanTheme.redPrimary)

            // Live goal / kickoff / fulltime in-app toast banner
            if let toast = viewModel.liveToastMessage {
                HStack(spacing: 10) {
                    Image(systemName: "soccerball")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(RedPlanTheme.gold)
                    Text(toast)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.white)
                        .lineLimit(2)
                    Spacer()
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(RedPlanTheme.redPrimary)
                        .shadow(color: Color.black.opacity(0.35), radius: 12, x: 0, y: 6)
                )
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: viewModel.liveToastMessage)
        .preferredColorScheme(preferredScheme)
        .onAppear {
            viewModel.onAppear()
        }
    }
}

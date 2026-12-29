import SwiftUI

/// Trung tâm FotMob dành riêng cho CLB Manchester United (Đội Nam):
/// - Bảng xếp hạng các giải đấu (Ngoại hạng Anh, UEFA Champions League, Europa League, Conference League)
/// - Đội hình đầy đủ mùa giải + Top ghi bàn / kiến tạo / hồ sơ cầu thủ
/// - Tin tức Manchester United mới nhất
public struct ClubHubView: View {
    @Environment(\.colorScheme) private var scheme
    @ObservedObject var viewModel: RedPlanViewModel

    @State private var selectedSection: HubSection = .standings
    @State private var selectedLeague: StandingLeague = .premierLeague

    private enum HubSection: Int, CaseIterable, Identifiable {
        case standings = 0
        case squad = 1
        case news = 2

        var id: Int { rawValue }
        var title: String {
            switch self {
            case .standings: return "Bảng XH"
            case .squad: return "Đội hình MU"
            case .news: return "Tin tức"
            }
        }
    }

    public init(viewModel: RedPlanViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    Picker("Mục", selection: $selectedSection) {
                        ForEach(HubSection.allCases) { sec in
                            Text(sec.title).tag(sec)
                        }
                    }
                    .pickerStyle(.segmented)

                    switch selectedSection {
                    case .standings:
                        standingsSection
                    case .squad:
                        SquadView(viewModel: viewModel)
                    case .news:
                        NewsView(viewModel: viewModel)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 28)
            }
            .background(RedPlanTheme.background(scheme).ignoresSafeArea())
            .refreshable {
                await refreshActiveSection(force: true)
            }
            .navigationTitle("BXH & CLB MU")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        Task { await refreshActiveSection(force: true) }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .foregroundColor(RedPlanTheme.redPrimary)
                    }
                }
            }
            .onAppear {
                Task { await refreshActiveSection(force: false) }
            }
            .onChange(of: selectedSection) { _ in
                Task { await refreshActiveSection(force: false) }
            }
            .onChange(of: selectedLeague) { newLeague in
                Task { await viewModel.loadStandings(for: newLeague.rawValue, force: false) }
            }
        }
    }

    private var standingsSection: some View {
        VStack(spacing: 12) {
            // Men's competition selector pills
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(StandingLeague.allCases) { league in
                        let active = selectedLeague == league
                        Button {
                            selectedLeague = league
                        } label: {
                            Text(league.shortTitle)
                                .font(.system(size: 12, weight: .bold))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(
                                    Capsule()
                                        .fill(active ? RedPlanTheme.redPrimary : RedPlanTheme.card(scheme))
                                        .overlay(Capsule().stroke(active ? RedPlanTheme.redPrimary : RedPlanTheme.border(scheme), lineWidth: 1))
                                )
                                .foregroundColor(active ? .white : .primary)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            if let table = viewModel.standingsTables[selectedLeague.rawValue], !table.entries.isEmpty {
                // MU Quick Position Highlight Card if MU is in this table
                if let mu = table.entries.first(where: { $0.isManchesterUnited }) {
                    HStack(spacing: 12) {
                        Text("#\(mu.rank)")
                            .font(.system(size: 24, weight: .black, design: .rounded))
                            .foregroundColor(RedPlanTheme.gold)
                            .frame(width: 48)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Manchester United • \(table.leagueName)")
                                .font(.system(size: 13, weight: .heavy))
                                .foregroundColor(.white)
                            Text("\(mu.played) trận • \(mu.wins)T \(mu.draws)H \(mu.losses)B • HS \(mu.goalDiffDisplay)")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundColor(.white.opacity(0.82))
                        }
                        Spacer()
                        VStack(spacing: 1) {
                            Text("\(mu.points)")
                                .font(.system(size: 22, weight: .black, design: .rounded))
                                .foregroundColor(.white)
                            Text("ĐIỂM")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundColor(RedPlanTheme.gold)
                        }
                    }
                    .padding(14)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(RedPlanTheme.heroGradient)
                    )
                }

                StandingsTableContent(table: table, highlightedTeamIds: ["360"])
            } else if viewModel.isLoadingStandings {
                ProgressView("Đang tải bảng xếp hạng \(selectedLeague.shortTitle)...")
                    .padding(.vertical, 40)
            } else {
                EmptyStateCard(
                    icon: "trophy",
                    title: "Chưa có dữ liệu bảng xếp hạng",
                    subtitle: "Kéo xuống để tải lại bảng xếp hạng \(selectedLeague.shortTitle)."
                )
            }
        }
    }

    private func refreshActiveSection(force: Bool) async {
        switch selectedSection {
        case .standings:
            await viewModel.loadStandings(for: selectedLeague.rawValue, force: force)
        case .squad:
            await viewModel.loadSquad(force: force)
        case .news:
            await viewModel.loadClubNews(force: force)
        }
    }
}

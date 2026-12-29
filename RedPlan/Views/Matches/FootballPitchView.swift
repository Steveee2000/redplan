import SwiftUI

/// Sân bóng đá 2D trực quan chuẩn FotMob hiển thị sơ đồ chiến thuật & đội hình ra sân của cả 2 đội,
/// kèm chấm điểm cầu thủ, biểu tượng bàn thắng / thẻ phạt / thay người và ghế dự bị.
public struct FootballPitchView: View {
    @Environment(\.colorScheme) private var scheme
    let homeLineup: TeamLineup?
    let awayLineup: TeamLineup?
    let onSelectPlayer: (MatchLineupPlayer, String) -> Void

    public init(
        homeLineup: TeamLineup?,
        awayLineup: TeamLineup?,
        onSelectPlayer: @escaping (MatchLineupPlayer, String) -> Void
    ) {
        self.homeLineup = homeLineup
        self.awayLineup = awayLineup
        self.onSelectPlayer = onSelectPlayer
    }

    public var body: some View {
        VStack(spacing: 16) {
            if homeLineup == nil && awayLineup == nil {
                EmptyStateCard(
                    icon: "person.3.sequence.fill",
                    title: "Chưa công bố đội hình ra sân",
                    subtitle: "Đội hình chính thức (11 cầu thủ đá chính & dự bị) thường được cập nhật khoảng 60 phút trước giờ bóng lăn."
                )
            } else {
                // Team formation summary bar
                HStack {
                    if let home = homeLineup {
                        HStack(spacing: 6) {
                            Circle()
                                .fill(home.isManUtd ? RedPlanTheme.redPrimary : Color(hex: "#2563EB"))
                                .frame(width: 9, height: 9)
                            Text(home.teamName)
                                .font(.system(size: 12, weight: .bold))
                                .lineLimit(1)
                            Text(home.formation)
                                .font(.system(size: 11, weight: .heavy, design: .monospaced))
                                .foregroundColor(RedPlanTheme.gold)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Capsule().fill(RedPlanTheme.gold.opacity(0.16)))
                        }
                    }
                    Spacer()
                    if let away = awayLineup {
                        HStack(spacing: 6) {
                            Text(away.formation)
                                .font(.system(size: 11, weight: .heavy, design: .monospaced))
                                .foregroundColor(.secondary)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Capsule().fill(Color.secondary.opacity(0.16)))
                            Text(away.teamName)
                                .font(.system(size: 12, weight: .bold))
                                .lineLimit(1)
                            Circle()
                                .fill(away.isManUtd ? RedPlanTheme.redPrimary : Color(hex: "#2563EB"))
                                .frame(width: 9, height: 9)
                        }
                    }
                }

                // 2D Football Pitch Canvas + Player Formation Nodes
                ZStack {
                    pitchBackground

                    VStack(spacing: 0) {
                        // Home half (top -> center)
                        if let home = homeLineup {
                            teamHalfLayout(
                                lineup: home,
                                rows: home.pitchRows,
                                teamColor: home.isManUtd ? RedPlanTheme.redPrimary : Color(hex: "#1D4ED8")
                            )
                        }

                        Spacer(minLength: 10)

                        // Away half (center -> bottom, reversed so GK is at the bottom goal)
                        if let away = awayLineup {
                            teamHalfLayout(
                                lineup: away,
                                rows: Array(away.pitchRows.reversed()),
                                teamColor: away.isManUtd ? RedPlanTheme.redPrimary : Color(hex: "#0F766E")
                            )
                        }
                    }
                    .padding(.vertical, 16)
                    .padding(.horizontal, 8)
                }
                .frame(minHeight: 590)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(Color.white.opacity(0.18), lineWidth: 1)
                )

                Text("Chạm vào bất kỳ cầu thủ nào để xem thống kê chi tiết trong trận")
                    .font(.caption)
                    .foregroundColor(.secondary)

                // Substitutes Section
                if let home = homeLineup, !home.substitutes.isEmpty {
                    substitutesCard(lineup: home)
                }
                if let away = awayLineup, !away.substitutes.isEmpty {
                    substitutesCard(lineup: away)
                }
            }
        }
    }

    // MARK: - Pitch Background Markings

    private var pitchBackground: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            ZStack {
                // Striped emerald grass
                VStack(spacing: 0) {
                    ForEach(0..<10, id: \.self) { idx in
                        Rectangle()
                            .fill(idx % 2 == 0 ? Color(hex: "#15633A") : Color(hex: "#197243"))
                    }
                }

                // White field lines
                Path { path in
                    let inset: CGFloat = 10
                    let rect = CGRect(x: inset, y: inset, width: w - inset * 2, height: h - inset * 2)
                    path.addRect(rect)

                    // Halfway line
                    path.move(to: CGPoint(x: inset, y: h / 2))
                    path.addLine(to: CGPoint(x: w - inset, y: h / 2))

                    // Center circle
                    let circleR: CGFloat = min(w, h) * 0.12
                    path.addEllipse(in: CGRect(x: w / 2 - circleR, y: h / 2 - circleR, width: circleR * 2, height: circleR * 2))

                    // Top penalty box & 6-yard box
                    let boxW = w * 0.56
                    let boxH = h * 0.13
                    path.addRect(CGRect(x: (w - boxW) / 2, y: inset, width: boxW, height: boxH))
                    let smallW = w * 0.28
                    let smallH = h * 0.055
                    path.addRect(CGRect(x: (w - smallW) / 2, y: inset, width: smallW, height: smallH))

                    // Bottom penalty box & 6-yard box
                    path.addRect(CGRect(x: (w - boxW) / 2, y: h - inset - boxH, width: boxW, height: boxH))
                    path.addRect(CGRect(x: (w - smallW) / 2, y: h - inset - smallH, width: smallW, height: smallH))
                }
                .stroke(Color.white.opacity(0.32), lineWidth: 1.3)

                // Center spot
                Circle()
                    .fill(Color.white.opacity(0.5))
                    .frame(width: 6, height: 6)
            }
        }
    }

    // MARK: - Half Pitch Rows

    private func teamHalfLayout(lineup: TeamLineup, rows: [[MatchLineupPlayer]], teamColor: Color) -> some View {
        VStack(spacing: 12) {
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                HStack(spacing: 4) {
                    ForEach(row) { player in
                        playerPitchNode(player: player, teamName: lineup.teamName, color: teamColor)
                            .frame(maxWidth: .infinity)
                    }
                }
            }
        }
        .frame(maxHeight: .infinity)
    }

    private func playerPitchNode(player: MatchLineupPlayer, teamName: String, color: Color) -> some View {
        Button {
            onSelectPlayer(player, teamName)
        } label: {
            VStack(spacing: 3) {
                ZStack {
                    Circle()
                        .fill(color)
                        .frame(width: 34, height: 34)
                        .overlay(
                            Circle()
                                .stroke(player.goals > 0 ? RedPlanTheme.gold : Color.white.opacity(0.9), lineWidth: player.goals > 0 ? 2 : 1.3)
                        )
                        .shadow(color: Color.black.opacity(0.35), radius: 3, x: 0, y: 2)

                    Text(player.jersey.isEmpty ? "•" : player.jersey)
                        .font(.system(size: 13, weight: .black, design: .rounded))
                        .foregroundColor(.white)

                    // Rating pill top-right
                    if let r = player.rating, let rText = player.ratingText {
                        Text(rText)
                            .font(.system(size: 8.5, weight: .heavy, design: .rounded))
                            .foregroundColor(.white)
                            .padding(.horizontal, 4)
                            .padding(.vertical, 1.5)
                            .background(Capsule().fill(ratingColor(r)))
                            .offset(x: 16, y: -14)
                    }

                    // Goal / Card / Sub badges top-left
                    HStack(spacing: 1) {
                        if player.goals > 0 {
                            Text(player.goals > 1 ? "⚽\(player.goals)" : "⚽")
                                .font(.system(size: 9))
                        }
                        if player.redCards > 0 {
                            RoundedRectangle(cornerRadius: 1.5)
                                .fill(Color.red)
                                .frame(width: 6, height: 8)
                        } else if player.yellowCards > 0 {
                            RoundedRectangle(cornerRadius: 1.5)
                                .fill(Color.yellow)
                                .frame(width: 6, height: 8)
                        }
                    }
                    .offset(x: -16, y: -13)

                    if player.subbedOut {
                        Image(systemName: "arrow.down.circle.fill")
                            .font(.system(size: 10))
                            .foregroundColor(RedPlanTheme.redBright)
                            .background(Circle().fill(Color.white).frame(width: 8, height: 8))
                            .offset(x: 14, y: 12)
                    }
                }

                Text(player.displaySurname)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
                    .shadow(color: .black.opacity(0.85), radius: 2, x: 0, y: 1)
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: - Substitutes Card

    private func substitutesCard(lineup: TeamLineup) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Dự bị • \(lineup.teamName)")
                    .font(.system(size: 14, weight: .heavy))
                    .foregroundColor(lineup.isManUtd ? RedPlanTheme.redPrimary : .primary)
                Spacer()
                Text("\(lineup.substitutes.count) cầu thủ")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            ForEach(lineup.substitutes) { player in
                Button {
                    onSelectPlayer(player, lineup.teamName)
                } label: {
                    HStack(spacing: 10) {
                        Text(player.jersey.isEmpty ? "-" : "#\(player.jersey)")
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .foregroundColor(.secondary)
                            .frame(width: 32, alignment: .leading)

                        Text(player.name)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(.primary)

                        if player.subbedIn {
                            Label("Vào sân", systemImage: "arrow.up.circle.fill")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(RedPlanTheme.emerald)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Capsule().fill(RedPlanTheme.emerald.opacity(0.15)))
                        }

                        if player.goals > 0 {
                            Text("⚽\(player.goals > 1 ? "\(player.goals)" : "")")
                                .font(.system(size: 11))
                        }

                        Spacer()

                        if let r = player.rating, let rText = player.ratingText {
                            Text(rText)
                                .font(.system(size: 11, weight: .heavy, design: .rounded))
                                .foregroundColor(.white)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2.5)
                                .background(Capsule().fill(ratingColor(r)))
                        }
                    }
                    .padding(.vertical, 3)
                }
                .buttonStyle(.plain)

                if player.id != lineup.substitutes.last?.id {
                    Divider().opacity(0.3)
                }
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(RedPlanTheme.card(scheme))
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(RedPlanTheme.border(scheme), lineWidth: 1))
        )
    }

    private func ratingColor(_ r: Double) -> Color {
        if r >= 7.5 { return Color(hex: "#16A34A") }
        if r >= 6.8 { return Color(hex: "#0D9488") }
        if r >= 6.0 { return Color(hex: "#D97706") }
        return Color(hex: "#DC2626")
    }
}

// MARK: - Player Match Stats Sheet (khi chạm cầu thủ trên sân)

public struct MatchPlayerStatsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    let player: MatchLineupPlayer
    let teamName: String

    public init(player: MatchLineupPlayer, teamName: String) {
        self.player = player
        self.teamName = teamName
    }

    public var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 14) {
                        ZStack {
                            Circle()
                                .fill(teamName.lowercased().contains("manchester united") ? RedPlanTheme.redPrimary : Color.blue)
                                .frame(width: 52, height: 52)
                            Text(player.jersey.isEmpty ? "•" : "#\(player.jersey)")
                                .font(.system(size: 17, weight: .black, design: .rounded))
                                .foregroundColor(.white)
                        }
                        VStack(alignment: .leading, spacing: 4) {
                            Text(player.name)
                                .font(.headline)
                            Text("\(teamName) • \(player.starter ? "Đá chính (\(player.positionAbbr))" : (player.subbedIn ? "Dự bị vào sân" : "Dự bị"))")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        if let rText = player.ratingText {
                            VStack(spacing: 2) {
                                Text(rText)
                                    .font(.system(size: 20, weight: .black, design: .rounded))
                                    .foregroundColor(RedPlanTheme.emerald)
                                Text("Điểm")
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section("Thông số trong trận") {
                    statRow("Bàn thắng", value: "\(player.goals)")
                    statRow("Kiến tạo", value: "\(player.assists)")
                    statRow("Tổng cú sút", value: "\(player.shots)")
                    statRow("Sút trúng đích", value: "\(player.shotsOnTarget)")
                    if player.saves > 0 || player.positionAbbr.uppercased().hasPrefix("G") {
                        statRow("Cứu thua", value: "\(player.saves)")
                    }
                    statRow("Thẻ vàng", value: "\(player.yellowCards)")
                    statRow("Thẻ đỏ", value: "\(player.redCards)")
                    statRow("Phạm lỗi", value: "\(player.foulsCommitted)")
                    statRow("Bị phạm lỗi", value: "\(player.foulsSuffered)")
                }
            }
            .navigationTitle("Thống kê cầu thủ")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Xong") { dismiss() }
                }
            }
        }
    }

    private func statRow(_ label: String, value: String) -> some View {
        HStack {
            Text(label)
            Spacer()
            Text(value)
                .font(.body.weight(.bold).monospacedDigit())
        }
    }
}

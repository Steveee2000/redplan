import SwiftUI

/// Bảng tin Manchester United mới nhất chuẩn FotMob kèm ảnh nổi bật và liên kết đọc bài đầy đủ.
public struct NewsView: View {
    @Environment(\.colorScheme) private var scheme
    @ObservedObject var viewModel: RedPlanViewModel

    public init(viewModel: RedPlanViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        VStack(spacing: 14) {
            if viewModel.isLoadingNews && viewModel.clubNews.isEmpty {
                ProgressView("Đang tải tin tức Manchester United...")
                    .padding(.vertical, 40)
            } else if viewModel.clubNews.isEmpty {
                EmptyStateCard(
                    icon: "newspaper.fill",
                    title: "Chưa có tin tức mới",
                    subtitle: "Kéo xuống để tải các bản tin mới nhất về Manchester United."
                )
            } else {
                ForEach(viewModel.clubNews) { item in
                    newsCard(item)
                }
            }
        }
    }

    @ViewBuilder
    private func newsCard(_ item: ClubNewsItem) -> some View {
        let cardContent = VStack(alignment: .leading, spacing: 10) {
            if let imgURL = item.imageURL {
                AsyncImage(url: imgURL) { phase in
                    switch phase {
                    case .success(let img):
                        img
                            .resizable()
                            .scaledToFill()
                    default:
                        Rectangle()
                            .fill(RedPlanTheme.elevatedCard(scheme))
                            .overlay(Image(systemName: "photo").foregroundColor(.secondary))
                    }
                }
                .frame(height: 170)
                .frame(maxWidth: .infinity)
                .clipped()
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(item.headline)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(.primary)
                    .multilineTextAlignment(.leading)

                if !item.summary.isEmpty {
                    Text(item.summary)
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                        .lineLimit(3)
                        .multilineTextAlignment(.leading)
                }

                HStack {
                    Label("Manchester United", systemImage: "newspaper")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(RedPlanTheme.redPrimary)
                    Spacer()
                    if let pub = item.publishedDate {
                        Text(relativeTimeString(from: pub))
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                    }
                }
                .padding(.top, 2)
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 14)
            .padding(.top, item.imageURL == nil ? 14 : 2)
        }
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(RedPlanTheme.card(scheme))
                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(RedPlanTheme.border(scheme), lineWidth: 1))
        )
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

        if let linkURL = item.articleURL {
            Link(destination: linkURL) {
                cardContent
            }
            .buttonStyle(.plain)
        } else {
            cardContent
        }
    }

    private func relativeTimeString(from date: Date) -> String {
        let fmt = RelativeDateTimeFormatter()
        fmt.locale = RedPlanFormatters.viLocale
        fmt.unitsStyle = .short
        return fmt.localizedString(for: date, relativeTo: Date())
    }
}

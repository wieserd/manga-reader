import WidgetKit
import SwiftUI
import MangaBarKit

public struct QuickSearchEntry: TimelineEntry {
    public let date: Date
    public let followedCount: Int
    public let totalUnreadCount: Int

    public init(date: Date = Date(), followedCount: Int = 0, totalUnreadCount: Int = 0) {
        self.date = date
        self.followedCount = followedCount
        self.totalUnreadCount = totalUnreadCount
    }
}

public struct QuickSearchProvider: TimelineProvider {
    public init() {}

    public func placeholder(in context: Context) -> QuickSearchEntry {
        QuickSearchEntry(followedCount: 12, totalUnreadCount: 4)
    }

    public func getSnapshot(in context: Context, completion: @escaping (QuickSearchEntry) -> Void) {
        let payload = WidgetDataStore.shared.load()
        completion(QuickSearchEntry(
            followedCount: payload?.followedCount ?? 12,
            totalUnreadCount: payload?.totalUnreadCount ?? 4
        ))
    }

    public func getTimeline(in context: Context, completion: @escaping (Timeline<QuickSearchEntry>) -> Void) {
        let payload = WidgetDataStore.shared.load()
        let entry = QuickSearchEntry(
            date: Date(),
            followedCount: payload?.followedCount ?? 0,
            totalUnreadCount: payload?.totalUnreadCount ?? 0
        )
        let timeline = Timeline(entries: [entry], policy: .never)
        completion(timeline)
    }
}

public struct QuickSearchWidgetView: View {
    public let entry: QuickSearchEntry
    @Environment(\.widgetFamily) var family

    public var body: some View {
        Group {
            switch family {
            case .systemSmall:
                SmallSearchView(entry: entry)
            default:
                MediumSearchView(entry: entry)
            }
        }
        .containerBackground(for: .widget) {
            Color(red: 0.08, green: 0.08, blue: 0.11)
        }
    }
}

private struct SmallSearchView: View {
    let entry: QuickSearchEntry

    var body: some View {
        Link(destination: URL(string: "mangabar://search")!) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    ZStack {
                        Circle()
                            .fill(LinearGradient(colors: [.purple, Color(red: 0.8, green: 0.35, blue: 1.0)], startPoint: .topLeading, endPoint: .bottomTrailing))
                            .frame(width: 32, height: 32)
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.white)
                    }
                    Spacer()
                    if entry.totalUnreadCount > 0 {
                        Text("\(entry.totalUnreadCount) new")
                            .font(.system(size: 9, weight: .bold))
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(Color.red.opacity(0.8))
                            .foregroundColor(.white)
                            .cornerRadius(4)
                    }
                }

                Spacer()

                Text("Quick Search")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(.white)

                Text("\(entry.followedCount) in Library")
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)
            }
            .padding(12)
        }
    }
}

private struct MediumSearchView: View {
    let entry: QuickSearchEntry

    var body: some View {
        VStack(spacing: 12) {
            // Search Bar Button
            Link(destination: URL(string: "mangabar://search")!) {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.purple)
                        .font(.system(size: 13, weight: .bold))
                    Text("Search MangaDex titles, authors, tags...")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                    Spacer()
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(Color.white.opacity(0.08))
                .cornerRadius(8)
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(Color.purple.opacity(0.3), lineWidth: 1)
                )
            }

            // Quick Category / Action Chips
            HStack(spacing: 8) {
                Link(destination: URL(string: "mangabar://library")!) {
                    HStack(spacing: 4) {
                        Image(systemName: "bookmark.fill")
                            .font(.system(size: 10))
                        Text("Library (\(entry.followedCount))")
                            .font(.system(size: 11, weight: .semibold))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 7)
                    .background(Color.purple.opacity(0.2))
                    .foregroundColor(.white)
                    .cornerRadius(6)
                }

                Link(destination: URL(string: "mangabar://dashboard")!) {
                    HStack(spacing: 4) {
                        Image(systemName: "sparkles")
                            .font(.system(size: 10))
                        Text("Discover")
                            .font(.system(size: 11, weight: .semibold))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 7)
                    .background(Color.white.opacity(0.06))
                    .foregroundColor(.white)
                    .cornerRadius(6)
                }
            }
        }
        .padding(12)
    }
}

public struct QuickSearchWidget: Widget {
    public let kind: String = "QuickSearchWidget"

    public init() {}

    public var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: QuickSearchProvider()) { entry in
            QuickSearchWidgetView(entry: entry)
        }
        .configurationDisplayName("Quick Search")
        .description("Instantly search MangaDex or jump to your library.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

import WidgetKit
import SwiftUI
import MangaBarKit

public struct NewReleasesEntry: TimelineEntry {
    public let date: Date
    public let releases: [WidgetReleaseItem]
    public let totalUnreadCount: Int

    public init(date: Date = Date(), releases: [WidgetReleaseItem] = [], totalUnreadCount: Int = 0) {
        self.date = date
        self.releases = releases
        self.totalUnreadCount = totalUnreadCount
    }
}

public struct NewReleasesProvider: TimelineProvider {
    public init() {}

    public func placeholder(in context: Context) -> NewReleasesEntry {
        NewReleasesEntry(
            releases: WidgetDataPayload.placeholder.recentReleases,
            totalUnreadCount: 3
        )
    }

    public func getSnapshot(in context: Context, completion: @escaping (NewReleasesEntry) -> Void) {
        let payload = WidgetDataStore.shared.load()
        completion(NewReleasesEntry(
            releases: payload?.recentReleases ?? WidgetDataPayload.placeholder.recentReleases,
            totalUnreadCount: payload?.totalUnreadCount ?? 3
        ))
    }

    public func getTimeline(in context: Context, completion: @escaping (Timeline<NewReleasesEntry>) -> Void) {
        let payload = WidgetDataStore.shared.load()
        let entry = NewReleasesEntry(
            date: Date(),
            releases: payload?.recentReleases ?? [],
            totalUnreadCount: payload?.totalUnreadCount ?? 0
        )
        let timeline = Timeline(entries: [entry], policy: .never)
        completion(timeline)
    }
}

public struct NewReleasesWidgetView: View {
    public let entry: NewReleasesEntry
    @Environment(\.widgetFamily) var family

    public var body: some View {
        Group {
            switch family {
            case .systemLarge:
                LargeReleasesView(releases: entry.releases, unreadCount: entry.totalUnreadCount)
            default:
                MediumReleasesView(releases: entry.releases, unreadCount: entry.totalUnreadCount)
            }
        }
        .containerBackground(for: .widget) {
            Color(red: 0.08, green: 0.08, blue: 0.11)
        }
    }
}

private struct MediumReleasesView: View {
    let releases: [WidgetReleaseItem]
    let unreadCount: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Header
            HStack {
                HStack(spacing: 5) {
                    Image(systemName: "bell.badge.fill")
                        .foregroundColor(.purple)
                        .font(.system(size: 11))
                    Text("NEW CHAPTERS")
                        .font(.system(size: 9, weight: .black))
                        .foregroundColor(.white)
                }
                Spacer()
                if unreadCount > 0 {
                    Text("\(unreadCount) unread")
                        .font(.system(size: 9, weight: .bold))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.purple.opacity(0.3))
                        .foregroundColor(.purple)
                        .cornerRadius(4)
                }
            }

            if releases.isEmpty {
                VStack(spacing: 6) {
                    Spacer()
                    Image(systemName: "checkmark.circle")
                        .font(.system(size: 20))
                        .foregroundColor(.purple)
                    Text("All Caught Up!")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(.white)
                    Spacer()
                }
                .frame(maxWidth: .infinity)
            } else {
                VStack(spacing: 6) {
                    ForEach(releases.prefix(2)) { rel in
                        Link(destination: URL(string: "mangabar://read?mangaId=\(rel.mangaId)&chapterId=\(rel.chapterId)")!) {
                            HStack(spacing: 8) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(rel.mangaTitle)
                                        .font(.system(size: 12, weight: .bold))
                                        .foregroundColor(.white)
                                        .lineLimit(1)
                                    Text("Ch. \(rel.chapterNumber)" + (rel.scanlationGroup.map { " • \($0)" } ?? ""))
                                        .font(.system(size: 10))
                                        .foregroundColor(.secondary)
                                }
                                Spacer()
                                Image(systemName: "arrow.right.circle.fill")
                                    .font(.system(size: 14))
                                    .foregroundColor(.purple)
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 6)
                            .background(Color.white.opacity(0.04))
                            .cornerRadius(6)
                        }
                    }
                }
            }
        }
        .padding(12)
    }
}

private struct LargeReleasesView: View {
    let releases: [WidgetReleaseItem]
    let unreadCount: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "bell.badge.fill")
                        .foregroundColor(.purple)
                    Text("NEW CHAPTER RELEASES")
                        .font(.system(size: 10, weight: .black))
                        .foregroundColor(.white)
                }
                Spacer()
                if unreadCount > 0 {
                    Text("\(unreadCount) UNREAD")
                        .font(.system(size: 9, weight: .black))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.purple.opacity(0.3))
                        .foregroundColor(.purple)
                        .cornerRadius(4)
                }
            }

            if releases.isEmpty {
                VStack(spacing: 8) {
                    Spacer()
                    Image(systemName: "checkmark.seal.fill")
                        .font(.system(size: 32))
                        .foregroundColor(.purple)
                    Text("All Caught Up!")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.white)
                    Text("No unread chapters in your followed library.")
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                    Spacer()
                }
                .frame(maxWidth: .infinity)
            } else {
                VStack(spacing: 6) {
                    ForEach(releases.prefix(5)) { rel in
                        Link(destination: URL(string: "mangabar://read?mangaId=\(rel.mangaId)&chapterId=\(rel.chapterId)")!) {
                            HStack(spacing: 10) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 4)
                                        .fill(Color.purple.opacity(0.2))
                                        .frame(width: 24, height: 24)
                                    Image(systemName: "book.pages")
                                        .font(.system(size: 11))
                                        .foregroundColor(.purple)
                                }

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(rel.mangaTitle)
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundColor(.white)
                                        .lineLimit(1)
                                    Text("Chapter \(rel.chapterNumber)" + (rel.scanlationGroup.map { " • \($0)" } ?? ""))
                                        .font(.system(size: 10))
                                        .foregroundColor(.secondary)
                                }

                                Spacer()

                                Text("Read")
                                    .font(.system(size: 10, weight: .bold))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Color.purple)
                                    .foregroundColor(.white)
                                    .cornerRadius(4)
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 6)
                            .background(Color.white.opacity(0.04))
                            .cornerRadius(6)
                        }
                    }
                }
            }

            Spacer()
        }
        .padding(12)
    }
}

public struct NewReleasesWidget: Widget {
    public let kind: String = "NewReleasesWidget"

    public init() {}

    public var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: NewReleasesProvider()) { entry in
            NewReleasesWidgetView(entry: entry)
        }
        .configurationDisplayName("New Chapter Releases")
        .description("Stay up to date with newly released chapters from your library.")
        .supportedFamilies([.systemMedium, .systemLarge])
    }
}

import WidgetKit
import SwiftUI
import MangaBarKit

public struct CurrentlyReadingEntry: TimelineEntry {
    public let date: Date
    public let item: WidgetReadingItem?
    public let recentReads: [WidgetReadingItem]

    public init(date: Date = Date(), item: WidgetReadingItem?, recentReads: [WidgetReadingItem] = []) {
        self.date = date
        self.item = item
        self.recentReads = recentReads
    }
}

public struct CurrentlyReadingProvider: TimelineProvider {
    public init() {}

    public func placeholder(in context: Context) -> CurrentlyReadingEntry {
        CurrentlyReadingEntry(
            item: WidgetDataPayload.placeholder.currentlyReading,
            recentReads: WidgetDataPayload.placeholder.recentReads
        )
    }

    public func getSnapshot(in context: Context, completion: @escaping (CurrentlyReadingEntry) -> Void) {
        let payload = WidgetDataStore.shared.load() ?? WidgetDataPayload.placeholder
        completion(CurrentlyReadingEntry(item: payload.currentlyReading, recentReads: payload.recentReads))
    }

    public func getTimeline(in context: Context, completion: @escaping (Timeline<CurrentlyReadingEntry>) -> Void) {
        let payload = WidgetDataStore.shared.load()
        let entry = CurrentlyReadingEntry(
            date: Date(),
            item: payload?.currentlyReading,
            recentReads: payload?.recentReads ?? []
        )
        // Timeline reloads whenever the app saves reading progress via WidgetCenter
        let timeline = Timeline(entries: [entry], policy: .never)
        completion(timeline)
    }
}

public struct CurrentlyReadingWidgetView: View {
    public let entry: CurrentlyReadingEntry
    @Environment(\.widgetFamily) var family

    public var body: some View {
        Group {
            switch family {
            case .systemSmall:
                SmallReadingView(item: entry.item)
            case .systemMedium:
                MediumReadingView(item: entry.item)
            case .systemLarge:
                LargeReadingView(item: entry.item, recents: entry.recentReads)
            default:
                MediumReadingView(item: entry.item)
            }
        }
        .containerBackground(for: .widget) {
            Color(red: 0.08, green: 0.08, blue: 0.11)
        }
    }
}

// MARK: - Small View
private struct SmallReadingView: View {
    let item: WidgetReadingItem?

    var body: some View {
        if let item = item {
            Link(destination: URL(string: "mangabar://read?mangaId=\(item.mangaId)&chapterId=\(item.chapterId)")!) {
                ZStack(alignment: .bottomLeading) {
                    // Background Cover if available
                    if let path = item.coverLocalPath, let nsImage = NSImage(contentsOfFile: path) {
                        Image(nsImage: nsImage)
                            .resizable()
                            .scaledToFill()
                            .overlay(
                                LinearGradient(
                                    colors: [
                                        Color(red: 0.08, green: 0.08, blue: 0.11).opacity(0.4),
                                        Color(red: 0.08, green: 0.08, blue: 0.11).opacity(0.95)
                                    ],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("READING")
                                .font(.system(size: 8, weight: .black))
                                .padding(.horizontal, 5)
                                .padding(.vertical, 2)
                                .background(Color.purple.opacity(0.7))
                                .foregroundColor(.white)
                                .cornerRadius(4)
                            Spacer()
                        }

                        Spacer()

                        Text(item.mangaTitle)
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(.white)
                            .lineLimit(2)
                            .shadow(radius: 2)

                        Text("Ch. \(item.chapterNumber)")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(.white.opacity(0.8))

                        // Progress Bar
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                RoundedRectangle(cornerRadius: 2)
                                    .fill(Color.white.opacity(0.2))
                                    .frame(height: 3)

                                RoundedRectangle(cornerRadius: 2)
                                    .fill(
                                        LinearGradient(
                                            colors: [Color.purple, Color(red: 0.75, green: 0.35, blue: 1.0)],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    )
                                    .frame(width: max(4, geo.size.width * CGFloat(item.progressPercent)), height: 3)
                            }
                        }
                        .frame(height: 3)
                    }
                    .padding(12)
                }
            }
        } else {
            Link(destination: URL(string: "mangabar://dashboard")!) {
                VStack(spacing: 8) {
                    Image(systemName: "book.closed")
                        .font(.system(size: 28))
                        .foregroundColor(.purple)
                    Text("No Recent Manga")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(.white)
                    Text("Start reading in MangaBar")
                        .font(.system(size: 9))
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding()
            }
        }
    }
}

// MARK: - Medium View
private struct MediumReadingView: View {
    let item: WidgetReadingItem?

    var body: some View {
        if let item = item {
            Link(destination: URL(string: "mangabar://read?mangaId=\(item.mangaId)&chapterId=\(item.chapterId)")!) {
                HStack(spacing: 12) {
                    // Cover Image
                    if let path = item.coverLocalPath, let nsImage = NSImage(contentsOfFile: path) {
                        Image(nsImage: nsImage)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 80, height: 110)
                            .cornerRadius(8)
                            .shadow(color: .purple.opacity(0.3), radius: 6, x: 0, y: 3)
                    } else {
                        RoundedRectangle(cornerRadius: 8)
                            .fill(LinearGradient(colors: [.purple.opacity(0.4), .blue.opacity(0.3)], startPoint: .topLeading, endPoint: .bottomTrailing))
                            .frame(width: 80, height: 110)
                            .overlay(Image(systemName: "book.pages").font(.title2).foregroundColor(.white))
                    }

                    // Manga Info
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("CURRENTLY READING")
                                .font(.system(size: 9, weight: .black))
                                .foregroundColor(.purple)
                            Spacer()
                            Text(timeAgo(from: item.lastReadAt))
                                .font(.system(size: 9))
                                .foregroundColor(.secondary)
                        }

                        Text(item.mangaTitle)
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.white)
                            .lineLimit(2)

                        Text("Chapter \(item.chapterNumber)" + (item.chapterTitle.map { " • \($0)" } ?? ""))
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                            .lineLimit(1)

                        Spacer()

                        // Progress bar + Button
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(item.totalPages > 0 ? "Page \(item.pageIndex + 1) of \(item.totalPages)" : "Reading...")
                                    .font(.system(size: 9))
                                    .foregroundColor(.secondary)
                                Spacer()
                                if item.totalPages > 0 {
                                    Text("\(Int(item.progressPercent * 100))%")
                                        .font(.system(size: 9, weight: .bold))
                                        .foregroundColor(.purple)
                                }
                            }

                            ZStack(alignment: .leading) {
                                RoundedRectangle(cornerRadius: 2)
                                    .fill(Color.white.opacity(0.15))
                                    .frame(height: 4)

                                RoundedRectangle(cornerRadius: 2)
                                    .fill(LinearGradient(colors: [.purple, Color(red: 0.8, green: 0.4, blue: 1.0)], startPoint: .leading, endPoint: .trailing))
                                    .frame(width: 140 * CGFloat(max(0.05, item.progressPercent)), height: 4)
                            }
                        }
                    }
                }
                .padding(12)
            }
        } else {
            Link(destination: URL(string: "mangabar://dashboard")!) {
                HStack(spacing: 12) {
                    Image(systemName: "book.pages")
                        .font(.system(size: 36))
                        .foregroundColor(.purple)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("MangaBar")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.white)
                        Text("No active reading session. Tap to browse your library and pick up where you left off.")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                            .lineLimit(2)
                    }
                }
                .padding()
            }
        }
    }
}

// MARK: - Large View
private struct LargeReadingView: View {
    let item: WidgetReadingItem?
    let recents: [WidgetReadingItem]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Main Top Section
            MediumReadingView(item: item)
                .frame(maxHeight: 120)

            Divider()
                .background(Color.white.opacity(0.1))

            Text("RECENT READS")
                .font(.system(size: 9, weight: .black))
                .foregroundColor(.secondary)
                .padding(.horizontal, 4)

            // Recents list
            VStack(spacing: 6) {
                ForEach(recents.prefix(3)) { r in
                    Link(destination: URL(string: "mangabar://read?mangaId=\(r.mangaId)&chapterId=\(r.chapterId)")!) {
                        HStack(spacing: 8) {
                            Image(systemName: "book.closed")
                                .font(.system(size: 12))
                                .foregroundColor(.purple)
                            Text(r.mangaTitle)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(.white)
                                .lineLimit(1)
                            Spacer()
                            Text("Ch. \(r.chapterNumber)")
                                .font(.system(size: 10, weight: .bold))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.purple.opacity(0.2))
                                .foregroundColor(.purple)
                                .cornerRadius(4)
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 6)
                        .background(Color.white.opacity(0.04))
                        .cornerRadius(6)
                    }
                }
            }

            Spacer()
        }
        .padding(10)
    }
}

private func timeAgo(from date: Date) -> String {
    let interval = Int(-date.timeIntervalSinceNow)
    if interval < 60 { return "Just now" }
    if interval < 3600 { return "\(interval / 60)m ago" }
    if interval < 86400 { return "\(interval / 3600)h ago" }
    return "\(interval / 86400)d ago"
}

public struct CurrentlyReadingWidget: Widget {
    public let kind: String = "CurrentlyReadingWidget"

    public init() {}

    public var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: CurrentlyReadingProvider()) { entry in
            CurrentlyReadingWidgetView(entry: entry)
        }
        .configurationDisplayName("Currently Reading")
        .description("Track your current manga chapter, progress, and jump back in.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

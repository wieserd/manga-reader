import Foundation
import UserNotifications
import OSLog

public final class NotificationManager: NSObject, UNUserNotificationCenterDelegate, @unchecked Sendable {
    public static let shared = NotificationManager()

    public static let categoryIdentifier = "NEW_CHAPTER_CATEGORY"
    public static let openChapterAction = "OPEN_CHAPTER_ACTION"
    public static let markAsReadAction = "MARK_AS_READ_ACTION"

    private let logger = Logger(subsystem: "com.mangabar.app", category: "NotificationManager")
    private var sentNotificationIds = Set<String>()

    private var isTestEnvironment: Bool {
        NSClassFromString("XCTestCase") != nil ||
        ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil ||
        ProcessInfo.processInfo.processName.contains("Test") ||
        Bundle.main.bundleIdentifier == nil
    }

    public override init() {
        super.init()
        guard !isTestEnvironment else { return }
        setupCategories()
        UNUserNotificationCenter.current().delegate = self
    }

    public func requestAuthorization() async -> Bool {
        guard !isTestEnvironment else { return false }
        do {
            let options: UNAuthorizationOptions = [.alert, .badge, .sound]
            return try await UNUserNotificationCenter.current().requestAuthorization(options: options)
        } catch {
            logger.error("Failed to request notification permission: \(error.localizedDescription)")
            return false
        }
    }

    private func setupCategories() {
        let openAction = UNNotificationAction(
            identifier: Self.openChapterAction,
            title: "Read Chapter",
            options: [.foreground]
        )
        let markReadAction = UNNotificationAction(
            identifier: Self.markAsReadAction,
            title: "Mark as Read",
            options: []
        )
        let category = UNNotificationCategory(
            identifier: Self.categoryIdentifier,
            actions: [openAction, markReadAction],
            intentIdentifiers: [],
            options: []
        )
        UNUserNotificationCenter.current().setNotificationCategories([category])
    }

    public func notifyNewChapter(
        mangaTitle: String,
        mangaId: String,
        chapter: Chapter
    ) {
        let identifier = "manga_\(mangaId)_chapter_\(chapter.id)"
        guard !sentNotificationIds.contains(identifier) else { return }
        sentNotificationIds.insert(identifier)

        let content = UNMutableNotificationContent()
        content.title = "New chapter available"
        let chNumber = chapter.chapterNumber.map { "Chapter \($0)" } ?? "New Chapter"
        content.body = "\(mangaTitle) — \(chNumber)"
        content.sound = .default
        content.categoryIdentifier = Self.categoryIdentifier
        content.userInfo = [
            "mangaId": mangaId,
            "chapterId": chapter.id,
            "mangaTitle": mangaTitle,
            "chapterNumber": chapter.chapterNumber ?? ""
        ]

        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                self.logger.error("Error scheduling notification: \(error.localizedDescription)")
            }
        }
    }

    // MARK: - UNUserNotificationCenterDelegate

    public func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        return [.banner, .sound]
    }

    public func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse
    ) async {
        let userInfo = response.notification.request.content.userInfo
        guard let mangaId = userInfo["mangaId"] as? String,
              let chapterId = userInfo["chapterId"] as? String else { return }

        switch response.actionIdentifier {
        case Self.markAsReadAction:
            await MainActor.run {
                DatabaseManager.shared.markChapterRead(chapterID: chapterId, mangaDexID: mangaId, isRead: true)
            }
        case Self.openChapterAction, UNNotificationDefaultActionIdentifier:
            // Notification tapped: post notification for UI navigation
            NotificationCenter.default.post(
                name: .openChapterRequested,
                object: nil,
                userInfo: userInfo
            )
        default:
            break
        }
    }
}

extension Notification.Name {
    public static let openChapterRequested = Notification.Name("OpenChapterRequested")
}

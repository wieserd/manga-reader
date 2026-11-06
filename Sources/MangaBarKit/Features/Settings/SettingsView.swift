import SwiftUI
import ServiceManagement

public struct SettingsView: View {
    @AppStorage("readingMode") private var readingMode: String = "single"
    @AppStorage("readingDirection") private var readingDirection: String = "rtl"
    @AppStorage("dataSaver") private var useDataSaver: Bool = false
    @AppStorage("syncIntervalMinutes") private var syncIntervalMinutes: Int = 30
    @AppStorage("gridColumnsCount") private var columnsCount: Int = 5
    @AppStorage("notificationsEnabled") private var notificationsEnabled: Bool = true
    @AppStorage("launchAtLogin") private var launchAtLogin: Bool = false
    @AppStorage("menuBarPopoverWidth") private var popoverWidth: Double = 420
    @AppStorage("menuBarPopoverHeight") private var popoverHeight: Double = 520
    @AppStorage("menuBarDisplayMode") private var menuBarDisplayMode: String = "smart"

    @ObservedObject private var authManager = AuthenticationManager.shared
    @ObservedObject private var aniList = AniListTracker.shared
    @ObservedObject private var hotkeyManager = GlobalHotkeyManager.shared
    @State private var cacheSizeBytes: Int64 = 0
    @State private var apiKeyInput: String = ""
    @State private var usernameInput: String = ""
    @State private var aniListTokenInput: String = ""

    public init() {}

    public var body: some View {
        TabView {
            generalTab
                .tabItem {
                    Label("General", systemImage: "gear")
                }

            readerTab
                .tabItem {
                    Label("Reader", systemImage: "book")
                }

            updatesTab
                .tabItem {
                    Label("Updates", systemImage: "arrow.triangle.2.circlepath")
                }

            languagesTab
                .tabItem {
                    Label("Languages", systemImage: "globe")
                }

            storageTab
                .tabItem {
                    Label("Storage", systemImage: "internaldrive")
                }

            accountTab
                .tabItem {
                    Label("Account", systemImage: "person.crop.circle")
                }
        }
        .frame(width: 520, height: 380)
        .padding()
        .onAppear {
            updateCacheSize()
        }
    }

    private var generalTab: some View {
        Form {
            Section("System & Startup") {
                Toggle("Launch MangaBar at login", isOn: $launchAtLogin)
                    .onChange(of: launchAtLogin) {
                        configureLaunchAtLogin(enabled: launchAtLogin)
                    }

                Picker("Cover Grid Density", selection: $columnsCount) {
                    Text("3 Columns (Large)").tag(3)
                    Text("4 Columns (Medium-Large)").tag(4)
                    Text("5 Columns (Standard)").tag(5)
                    Text("6 Columns (Compact)").tag(6)
                }
            }

            Section("Global Hotkey") {
                Toggle("Enable Global Hotkey (⌥⇧M)", isOn: $hotkeyManager.isEnabled)
                Text("Press Option + Shift + M from any application to quickly toggle MangaBar.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Section("Desktop Floating Mini HUD") {
                Toggle("Show Floating Mini HUD", isOn: Binding(
                    get: { FloatingHUDManager.shared.isHUDVisible },
                    set: { newValue in
                        if newValue {
                            FloatingHUDManager.shared.showHUD()
                        } else {
                            FloatingHUDManager.shared.hideHUD()
                        }
                    }
                ))
                Text("A compact, floating player on your desktop showing current reading progress and chapter controls.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Section("Menu Bar Appearance") {
                Picker("Menu Bar Label", selection: $menuBarDisplayMode) {
                    Text("Smart (Unread count or reading progress)").tag("smart")
                    Text("Unread Count Badge Only").tag("unread")
                    Text("Currently Reading Chapter (e.g. Ch. 120)").tag("reading")
                    Text("Minimal (Icon Only)").tag("minimal")
                }
                Text("Customizes what is shown in the macOS menu bar next to the icon.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Section("Menu Bar Popover Size") {
                HStack {
                    Text("Current Dimensions:")
                    Spacer()
                    Text("\(Int(popoverWidth)) × \(Int(popoverHeight)) px")
                        .foregroundColor(.secondary)
                        .font(.system(.body, design: .monospaced))
                }

                HStack(spacing: 8) {
                    Button("Compact") {
                        popoverWidth = 360
                        popoverHeight = 440
                    }
                    Button("Standard") {
                        popoverWidth = 420
                        popoverHeight = 520
                    }
                    Button("Large") {
                        popoverWidth = 500
                        popoverHeight = 640
                    }
                    Button("Expanded") {
                        popoverWidth = 580
                        popoverHeight = 740
                    }
                }
                .controlSize(.small)

                Text("Tip: You can also drag the bottom-right corner of the menu bar window to resize it to any custom size.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Section("About MangaBar") {
                LabeledContent("Version", value: "1.0.0 (Sonoma+)")
                LabeledContent("Data Provider", value: "MangaDex (api.mangadex.org)")
                Text("MangaBar is an unofficial open-source desktop utility. It does not host or store any manga content.")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Button(role: .destructive) {
                    NSApplication.shared.terminate(nil)
                } label: {
                    Label("Quit MangaBar", systemImage: "power")
                }
            }

            Section("Legal Disclaimers") {
                Text("• No Hosting: MangaBar is purely a local client browser. It does not own, host, upload, or redistribute any media or copyrighted files.\n\n• Third-Party Endpoints: All images and metadata are fetched on-demand from third-party servers. The developers assume no responsibility for third-party content.\n\n• Non-Affiliation: MangaBar is not affiliated with, endorsed by, or associated with MangaDex, publishers, or scanlation groups.\n\n• Trademarks: All manga titles, artwork, and characters belong to their respective creators and publishers.")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
        .formStyle(.grouped)
    }

    private var readerTab: some View {
        Form {
            Section("Reading Modes") {
                Picker("Default Reading Mode", selection: $readingMode) {
                    Text("Single Page").tag("single")
                    Text("Double Page (Spread)").tag("double")
                    Text("Vertical Scrolling (Webtoon)").tag("vertical")
                }

                Picker("Reading Direction", selection: $readingDirection) {
                    Text("Right to Left (Standard Manga)").tag("rtl")
                    Text("Left to Right").tag("ltr")
                }

                Toggle("Use Data-Saver images (Compressed quality)", isOn: $useDataSaver)
            }
        }
        .formStyle(.grouped)
    }

    private var updatesTab: some View {
        Form {
            Section("Background Synchronization") {
                Picker("Sync Interval", selection: $syncIntervalMinutes) {
                    Text("Every 15 minutes").tag(15)
                    Text("Every 30 minutes (Default)").tag(30)
                    Text("Every 60 minutes").tag(60)
                    Text("Manual Only").tag(0)
                }
                .onChange(of: syncIntervalMinutes) {
                    MangaSyncService.shared.setSyncInterval(syncIntervalMinutes)
                }

                Toggle("Send notifications for new chapters", isOn: $notificationsEnabled)
                    .onChange(of: notificationsEnabled) {
                        if notificationsEnabled {
                            Task {
                                _ = await NotificationManager.shared.requestAuthorization()
                            }
                        }
                    }
            }
        }
        .formStyle(.grouped)
    }

    private var languagesTab: some View {
        Form {
            Section("Preferred Translated Languages") {
                Text("Select translation languages to monitor for chapter updates and filter feeds.")
                    .font(.caption)
                    .foregroundColor(.secondary)

                List {
                    ForEach(MangaLanguage.supportedLanguages) { lang in
                        Toggle(isOn: Binding(
                            get: { AppConfiguration.shared.preferredLanguages.contains(lang.code) },
                            set: { _ in AppConfiguration.shared.toggleLanguage(lang.code) }
                        )) {
                            HStack {
                                Text(lang.flag)
                                Text(lang.name)
                                Spacer()
                                Text(lang.code.uppercased())
                                    .font(.caption.monospaced())
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                }
                .frame(height: 220)
            }
        }
        .formStyle(.grouped)
    }

    private var storageTab: some View {
        Form {
            Section("Local Cache") {
                LabeledContent("Cached Images Size", value: ByteCountFormatter.string(fromByteCount: cacheSizeBytes, countStyle: .file))

                Button("Clear Image Cache") {
                    ImageCache.shared.clearCache()
                    updateCacheSize()
                }
                .buttonStyle(.bordered)
            }
        }
        .formStyle(.grouped)
    }

    private var accountTab: some View {
        Form {
            Section("MangaDex Credentials (Optional)") {
                if authManager.isAuthenticated {
                    LabeledContent("Logged In As", value: authManager.currentUsername ?? "User")
                    Button("Logout", role: .destructive) {
                        authManager.logout()
                    }
                } else {
                    Text("Connecting your MangaDex account is optional. Standard search, reading, and local library monitoring work without login.")
                        .font(.caption)
                        .foregroundColor(.secondary)

                    TextField("Username", text: $usernameInput)
                    SecureField("Personal API Key / Token", text: $apiKeyInput)

                    Button("Save Credentials") {
                        _ = authManager.login(personalApiKey: apiKeyInput, username: usernameInput)
                        apiKeyInput = ""
                    }
                    .disabled(apiKeyInput.isEmpty || usernameInput.isEmpty)
                }
            }

            Section("AniList Manga Tracker") {
                if aniList.isAuthenticated {
                    LabeledContent("AniList User", value: aniList.currentUser?.name ?? "Connected")
                    Toggle("Auto-scrobble reading progress", isOn: $aniList.autoScrobbleEnabled)

                    Button("Disconnect AniList", role: .destructive) {
                        aniList.logout()
                    }
                } else {
                    Text("Connect your AniList account to automatically sync chapters you read in MangaBar.")
                        .font(.caption)
                        .foregroundColor(.secondary)

                    SecureField("AniList Access Token", text: $aniListTokenInput)

                    HStack {
                        Button("Connect AniList") {
                            Task {
                                let success = await aniList.login(token: aniListTokenInput)
                                if success {
                                    aniListTokenInput = ""
                                }
                            }
                        }
                        .disabled(aniListTokenInput.trimmingCharacters(in: .whitespaces).isEmpty)

                        if let url = URL(string: "https://anilist.co/settings/developer") {
                            Link("Get Token from AniList ↗", destination: url)
                                .font(.caption)
                        }
                    }
                }
            }
        }
        .formStyle(.grouped)
    }

    private func updateCacheSize() {
        cacheSizeBytes = ImageCache.shared.diskCacheSizeInBytes()
    }

    private func configureLaunchAtLogin(enabled: Bool) {
        if #available(macOS 13.0, *) {
            do {
                if enabled {
                    try SMAppService.mainApp.register()
                } else {
                    try SMAppService.mainApp.unregister()
                }
            } catch {
                // Ignore service errors if not packaged as bundle
            }
        }
    }
}

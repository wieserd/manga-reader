<p align="center">
  <img src="assets/banner.jpg" alt="MangaBar — A native macOS manga companion, right in your menu bar." width="100%">
</p>

<p align="center">
  <strong>A lightweight, native macOS menu bar companion for discovering, tracking, and reading manga via MangaDex.</strong>
</p>

---

## Overview

**MangaBar** runs quietly in your macOS menu bar as a lightweight background agent. Inspired by utilities like Dropbox and Bartender, MangaBar lives in your top status bar without cluttering your Dock or app switcher, providing instant access to your manga library, latest chapter releases, search, and an integrated native reader.

---

## Features

- 🏮 **Native Menu Bar Experience**: Fast, lightweight popover with unread chapter release badges and instant search.
- ⌨️ **Global macOS Hotkey (`⌥⇧M`)**: Toggle MangaBar from anywhere in macOS instantly using Option + Shift + M, requiring zero Accessibility permissions.
- 💜 **Glowing Launch HUD**: A sleek, dark-violet glowing onboarding HUD popup on start that auto-dismisses after 3 seconds (or instantly on click) to guide you to the menu bar.
- ⚡️ **"Jump Back In" Quick Resume Card**: Instant 1-click continuation of your latest reading session directly from the Menu Bar popover, complete with cover artwork and exact page position.
- 🏷️ **Interactive Tag & Creator Discovery**: Click any genre/theme tag badge or author/artist name on any manga detail page to immediately run an in-app filter search.
- 📚 **Personal Library & Auto-Categorization**: Categorize manga by reading status (*Reading, Following, Plan to Read, Completed, On Hold, Dropped*) and create custom collections with local persistence powered by **SwiftData**. Clicking "Start Reading" or "Continue Reading" automatically transitions the title into the *Reading* section.
- 📖 **Native SwiftUI Reader**:
  - **Reading Modes**: Single Page, Double Page (spread), and Vertical Webtoon scrolling.
  - **Reading Directions**: Right-to-Left (traditional manga) and Left-to-Right.
  - **Continuous Seamless Chapter Transitions**: Reaching the final page or pressing Space/Arrows at the end of a chapter seamlessly transitions into the next chronological chapter without closing or reopening the reader.
  - **Auto-hiding Controls**: Immersive reading with keyboard navigation (Arrow keys, Space to advance, Esc to close).
  - **Reading Progress**: Remembers your last read page and chapter automatically.
- 📥 **Offline Chapter Downloads**: Download full chapters for offline reading (flights, travel, or slow connections) with dedicated storage tracking and management in the *Downloads* sidebar section.
- 🔄 **AniList Manga Tracker Integration**: Automatically scrobbles reading progress to your AniList account whenever you complete a chapter in the reader.
- 🌍 **Multi-Language Chapter Feed Filtering**: Choose from 17+ translation languages (English, German, Spanish, French, Japanese, etc.) in Settings and filter feeds per manga title.
- 💾 **Single Page Export**: Save any page directly to disk using macOS `NSSavePanel` (formatted as `MangaTitle_Chapter_001_Page_005.jpg`).
- 🔔 **Chapter Release Notifications**: Background monitoring checks followed titles on configurable intervals (15, 30, 60 minutes) and delivers native macOS notifications with direct *Read Chapter* and *Mark as Read* actions.
- 🗄 **Dual-Layer Image Caching**: Memory `NSCache` and disk caching with automatic cache size tracking and one-click cache clearing.
- 🛡 **API Rate Limiter & Compliance**: Centralized rate limiting with exponential backoff on HTTP 429 and full scanlation group & MangaDex attribution.

---

## Requirements

- **macOS:** macOS 14.0 Sonoma or later
- **Xcode / Swift:** Swift 6.0+ / Xcode 16.0+

---

## Installation & Building

### Option 1: Download Prebuilt Release (Recommended)

Prebuilt binaries are automatically compiled and packaged by GitHub Actions:

1. Go to the [**Releases**](https://github.com/wieserd/manga-reader/releases) page of the repository.
2. Download the latest `MangaBar.zip` asset.
3. Unzip the file and move `MangaBar.app` into your `/Applications` or `~/Downloads` folder.
4. Launch `MangaBar.app`.

---

### Option 2: Build from Source

You can build and package `MangaBar.app` locally using the automated build script:

```bash
cd MangaBar
./bundle_app.sh
```

This compiles a production release binary (`swift build -c release --disable-sandbox`), structures the `MangaBar.app` bundle directory, installs the high-resolution `AppIcon.icns`, and generates the `Info.plist` with background agent settings (`LSUIElement = true`).

#### Generating the App Icon (Optional)

The application icon is derived from the official banner artwork using a Python utility:

```bash
python3 scripts/generate_app_icon.py
```

This script uses Pillow (`PIL`) to crop the glowing squircle, apply Apple's continuous corner curvature (~22.37% radius), generate standard macOS drop shadows, and run `iconutil` to produce the multi-resolution `assets/AppIcon.icns` bundle (16x16 up to 1024x1024 Retina).

---

### Launching MangaBar

```bash
open MangaBar.app
```

On first launch, you will see a violet glowing launch HUD welcoming you and pointing out the `book.pages` icon in your top macOS menu bar.

---

## Usage

- **Open Popover:** Click the MangaBar icon in the top menu bar.
- **Open Full Window:** Click the window icon in the popover header or **Open Window** in the footer.
- **Open Preferences:** Click the `...` menu in the popover header and select **Preferences...**.
- **Quit Application:**
  - Click **Quit** in the bottom-right of the popover footer, or
  - Select **Quit MangaBar** from the `...` header menu (or press **⌘Q**), or
  - Click **Quit MangaBar** in Preferences.

### Keyboard Shortcuts

| Shortcut | Scope | Action |
|---|---|---|
| **⌥⇧M** (`Option + Shift + M`) | **System-Wide** | Toggle MangaBar Menu Bar Popover / Window |
| **Right Arrow** | Reader | Advance page (in Right-to-Left manga mode) / Previous page (in LTR mode) |
| **Left Arrow** | Reader | Previous page (in Right-to-Left manga mode) / Advance page (in LTR mode) |
| **Space** | Reader | Advance to next page (or trigger Next Chapter when at chapter end) |
| **Esc** | Reader | Close reader window |

---

## Running Automated Tests

MangaBar includes unit tests covering API request construction, JSON decoding, model mapping, SwiftData database persistence, rate limiter throttling, chapter transitions, and image caching:

```bash
swift test --disable-sandbox
```

---

## Project Structure

```text
MangaBar/
├── Package.swift
├── bundle_app.sh                          # Automated release bundle packager
├── assets/
│   ├── banner.jpg                         # Official project banner
│   ├── AppIcon.png                        # High-resolution master icon
│   └── AppIcon.icns                       # Multi-resolution macOS icon bundle
├── scripts/
│   └── generate_app_icon.py               # Python icon extraction & iconutil generator
├── Sources/
│   ├── MangaBar/                          # Executable Target
│   │   ├── MangaBarApp.swift              # MenuBarExtra main scene
│   │   └── AppDelegate.swift              # Lifecycle, Launch HUD & Notification handling
│   │
│   └── MangaBarKit/                       # Core Library Target
│       ├── Models/                        # Domain models & MangaDex DTOs
│       ├── Core/
│       │   ├── API/                       # APIClient, Endpoint builder, RateLimiter
│       │   ├── Database/                  # SwiftData entities & DatabaseManager
│       │   ├── Storage/                   # ImageCache, DownloadManager, ExportManager
│       │   ├── Notifications/             # UserNotifications integration
│       │   ├── Authentication/            # KeychainManager & Credentials
│       │   └── Synchronization/           # MangaSyncService background updates
│       │
│       ├── Features/
│       │   ├── Splash/                    # Glowing Violet Launch Screen HUD
│       │   ├── MenuBar/                   # MenuBar popover view & "Jump Back In" card
│       │   ├── Dashboard/                 # Dashboard & MainWindow navigation
│       │   ├── Search/                    # Search UI & debounced tag/author filter
│       │   ├── Library/                   # Library views, detail pages, collections
│       │   ├── Reader/                    # Native reader, continuous transitions & controls
│       │   └── Settings/                  # Preferences tabs
│       │
│       └── App/                           # AppConfiguration & WindowManager
│
└── Tests/
    └── MangaBarTests/                     # Comprehensive test suite
```

---

## CI / CD & Automated Releases

The repository contains two GitHub Actions workflows configured in `.github/workflows/`:

1. **`ci.yml`**: Runs on every push and pull request to `main`/`master`, validating compilation and running the full unit test suite on `macos-latest`.
2. **`release.yml`**: Triggers on tag pushes (e.g. `v1.0.0`) or manual workflow dispatch. It runs `./bundle_app.sh`, packages `MangaBar.zip`, and automatically attaches the release zip to the GitHub Release.

---

## Legal Disclaimers & Non-Affiliation

> [!IMPORTANT]
> **Please read this disclaimer carefully before using or contributing to MangaBar.**

1. **No Content Hosting or Distribution**:
   MangaBar is strictly a client-side user interface (browser utility). It does **not** host, store, upload, cache on remote servers, or distribute any manga, images, or media files.

2. **Third-Party Services & APIs**:
   All metadata, search indices, chapter listings, and images are retrieved on-demand directly from public, third-party endpoints operated by MangaDex (`api.mangadex.org`) and their MangaDex@Home distributed node network. The developers of MangaBar have no control over, do not monitor, and assume no legal responsibility for the content, availability, licensing, or copyright status of materials served by third-party providers.

3. **Non-Affiliation**:
   MangaBar is an independent, non-commercial open-source project. It is **not** affiliated, associated, authorized, endorsed by, or in any way officially connected with MangaDex, scanlation groups, or any manga publishers or authors.

4. **Copyright & Intellectual Property**:
   All trademarks, titles, character names, cover art, manga scans, and intellectual properties displayed through this software belong exclusively to their respective copyright holders, authors, and authorized publishers.

5. **DMCA & Takedown Notices**:
   Because MangaBar does not host any content and acts solely as a specialized viewer, any copyright inquiries, DMCA notices, or takedown requests must be directed to the third-party hosting service (MangaDex) or the original scanlation hosts.

6. **Educational & Personal Use Only**:
   This software is provided for personal, non-commercial, and educational use under the terms of the GNU General Public License v3.0. Users are strongly encouraged to support original authors and artists by purchasing officially licensed releases.

---

## MangaDex Policy Compliance & Attribution

MangaBar strictly adheres to [MangaDex's Acceptable Use Policy](https://api.mangadex.org/docs/):

1. **Credit MangaDex**: Attributed throughout the application (menu bar, reader overlay with direct link, and settings).
2. **Credit Scanlation Groups**: Every chapter list item and reader header displays the scanlation group responsible for the release.
3. **100% Free & Ad-Free**: MangaBar contains no advertisements, no tracking SDKs, no subscriptions, and no paid tiers. It is strictly free and open-source.

---

## License

This project is licensed under the [GNU General Public License v3.0 (GPL-3.0)](LICENSE).

Under this license:
- Anyone who modifies or distributes this project must keep the full source code open under GPLv3.
- Closed-source, proprietary derivatives or paid re-packaging are strictly prohibited.
- All manga content, artwork, and translations belong to their respective creators, publishers, and scanlation groups.

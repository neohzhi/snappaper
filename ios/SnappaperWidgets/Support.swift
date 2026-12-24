import SwiftUI
import UIKit
import WidgetKit

// MARK: - Shared constants

/// The widget extension's bundle id is "<app bundle id>.<extension name>" and the App Group is
/// "group.<app bundle id>". Dart passes the same value to HomeWidget.setAppGroupId
/// (HomeWidgetBridge.appGroupId). Enable that App Group on BOTH targets in Xcode.
enum AppShared {
    static var appGroupId: String {
        let id = Bundle.main.bundleIdentifier ?? "com.snappaper.app.SnappaperWidgets"
        let parts = id.split(separator: ".")
        let appId = parts.count > 1 ? parts.dropLast().joined(separator: ".") : id
        return "group." + appId
    }
    static let snapshotKey = "snappaper.widget.snapshot"
    static let scheme = "snappaper"
}

// MARK: - Data (same JSON the Android widgets read)

struct RecentDoc: Identifiable, Equatable {
    let id: String
    let title: String
    let pages: Int
    let updatedAt: Date
}

struct LibrarySnapshot: Equatable {
    var total: Int
    var favorites: Int
    var lastScanAt: Date?
    var recent: [RecentDoc]
    var recentShared: Bool = true

    static let empty = LibrarySnapshot(total: 0, favorites: 0, lastScanAt: nil, recent: [])

    /// Sample content for the widget gallery and placeholders.
    static var sample: LibrarySnapshot {
        let now = Date()
        return LibrarySnapshot(
            total: 42, favorites: 5, lastScanAt: now,
            recent: [
                RecentDoc(id: "1", title: "Rental agreement", pages: 4, updatedAt: now),
                RecentDoc(id: "2", title: "Receipt", pages: 1, updatedAt: now.addingTimeInterval(-86_400)),
                RecentDoc(id: "3", title: "Boarding pass", pages: 1, updatedAt: now.addingTimeInterval(-3 * 86_400)),
            ],
            recentShared: true
        )
    }

    static func load() -> LibrarySnapshot {
        guard
            let json = UserDefaults(suiteName: AppShared.appGroupId)?.string(forKey: AppShared.snapshotKey),
            let snapshot = LibrarySnapshot(json: json)
        else { return .empty }
        return snapshot
    }
}

extension LibrarySnapshot {
    /// Ceiling on listed documents: the same as `WidgetSnapshot.maxRecent` in the app.
    static let maxRecent = 10

    /// Reads the JSON the app writes. Unknown fields are ignored; bad input returns nil.
    init?(json: String) {
        guard
            let data = json.data(using: .utf8),
            let obj = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
        else { return nil }
        let total = max(0, (obj["total"] as? NSNumber)?.intValue ?? 0)
        let favorites = max(0, (obj["favorites"] as? NSNumber)?.intValue ?? 0)
        let last = (obj["lastScanAt"] as? NSNumber).map { Date(timeIntervalSince1970: $0.doubleValue / 1000) }
        let recentShared = (obj["recentShared"] as? Bool) ?? true
        var recent: [RecentDoc] = []
        if let arr = obj["recent"] as? [[String: Any]] {
            for r in arr.prefix(LibrarySnapshot.maxRecent) {
                guard let id = r["id"] as? String, !id.isEmpty else { continue }
                let title = String(((r["title"] as? String) ?? "").prefix(60))
                let pages = (r["pages"] as? NSNumber)?.intValue ?? 0
                let ms = (r["updatedAt"] as? NSNumber)?.doubleValue ?? 0
                recent.append(RecentDoc(id: id, title: title, pages: pages,
                                        updatedAt: Date(timeIntervalSince1970: ms / 1000)))
            }
        }
        self.init(total: total, favorites: favorites, lastScanAt: last, recent: recent, recentShared: recentShared)
    }
}

// MARK: - Taps: snappaper://widget/<name>?homeWidget=1

/// Names match the Android actions and LaunchActionKind in Dart. The `homeWidget` query item is what the
/// home_widget plugin looks for to recognise a widget tap on iOS.
enum WidgetLink {
    case scan, importFile, gallery, idCard, search, favorites, library
    case openDocument(String)

    var url: URL {
        var c = URLComponents()
        c.scheme = AppShared.scheme
        c.host = "widget"
        switch self {
        case .scan: c.path = "/scan"
        case .importFile: c.path = "/import_file"
        case .gallery: c.path = "/gallery"
        case .idCard: c.path = "/id_card"
        case .search: c.path = "/search"
        case .favorites: c.path = "/favorites"
        case .library: c.path = "/library"
        case .openDocument(let id):
            c.path = "/open_document"
            c.queryItems = [URLQueryItem(name: "homeWidget", value: "1"), URLQueryItem(name: "id", value: id)]
        }
        if c.queryItems == nil { c.queryItems = [URLQueryItem(name: "homeWidget", value: "1")] }
        return c.url ?? URL(string: "\(AppShared.scheme)://widget/library?homeWidget=1")!
    }
}

// MARK: - Labels

func dayLabel(_ date: Date) -> String {
    let cal = Calendar.current
    if cal.isDateInToday(date) { return "Today" }
    if cal.isDateInYesterday(date) { return "Yesterday" }
    let f = DateFormatter()
    let sameYear = cal.component(.year, from: date) == cal.component(.year, from: Date())
    f.setLocalizedDateFormatFromTemplate(sameYear ? "d MMM" : "d MMM y")
    return f.string(from: date)
}

func pagesLabel(_ n: Int) -> String { n == 1 ? "1 page" : "\(n) pages" }

func lastScanLabel(_ s: LibrarySnapshot) -> String {
    if s.total == 0 { return "Nothing scanned yet" }
    guard let d = s.lastScanAt else { return "" }
    return "Last scan · " + dayLabel(d)
}

// MARK: - Theme (brand green, light + dark; same values as the Android widgets)

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(red: CGFloat((hex >> 16) & 0xFF) / 255,
                  green: CGFloat((hex >> 8) & 0xFF) / 255,
                  blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
    }
}

extension Color {
    init(light: UInt32, dark: UInt32) {
        self.init(UIColor { $0.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light) })
    }
}

enum SPTheme {
    static let bgTop = Color(light: 0xF5FAF8, dark: 0x1F302D)
    static let bgBottom = Color(light: 0xE4F1EC, dark: 0x16221F)
    static let primary = Color(light: 0x0F766E, dark: 0x5BD6C9)
    static let onPrimary = Color(light: 0xFFFFFF, dark: 0x00201D)
    static let tonal = Color(light: 0xCDE5E1, dark: 0x2B4044)
    static let onTonal = Color(light: 0x0B4F4A, dark: 0xC4EFE9)
    static let text = Color(light: 0x12201F, dark: 0xE4EEEC)
    static let dim = Color(light: 0x41585A, dark: 0xB0C4C1)
}

extension View {
    /// Brand gradient background. iOS 17+ needs containerBackground; earlier versions pad and fill.
    @ViewBuilder
    func spBackground(clear: Bool = false) -> some View {
        if #available(iOS 17.0, *) {
            if clear {
                self.containerBackground(for: .widget) { Color.clear }
            } else {
                self.containerBackground(for: .widget) {
                    LinearGradient(colors: [SPTheme.bgTop, SPTheme.bgBottom],
                                   startPoint: .topLeading, endPoint: .bottomTrailing)
                }
            }
        } else if clear {
            self.frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            self.padding(14)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(
                    LinearGradient(colors: [SPTheme.bgTop, SPTheme.bgBottom],
                                   startPoint: .topLeading, endPoint: .bottomTrailing)
                )
        }
    }
}

// MARK: - Timeline

struct SnapshotEntry: TimelineEntry {
    let date: Date
    let snapshot: LibrarySnapshot
}

struct SnapshotProvider: TimelineProvider {
    func placeholder(in context: Context) -> SnapshotEntry {
        SnapshotEntry(date: Date(), snapshot: .sample)
    }

    func getSnapshot(in context: Context, completion: @escaping (SnapshotEntry) -> Void) {
        completion(SnapshotEntry(date: Date(), snapshot: context.isPreview ? .sample : .load()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SnapshotEntry>) -> Void) {
        let now = Date()
        let entry = SnapshotEntry(date: now, snapshot: .load())
        // The app reloads timelines whenever the library changes. This also refreshes "Today"/"Yesterday"
        // labels after midnight without looping on DST fall-back nights.
        let midnight = Calendar.current.date(
            byAdding: .day,
            value: 1,
            to: Calendar.current.startOfDay(for: now)
        ) ?? now.addingTimeInterval(86_400)
        completion(Timeline(entries: [entry], policy: .after(midnight)))
    }
}

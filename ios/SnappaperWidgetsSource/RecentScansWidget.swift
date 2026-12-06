import SwiftUI
import WidgetKit

/// The latest scans, tap one to open it. The only widget that shows document titles.
struct RecentScansWidget: Widget {
    let kind = "RecentScansWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: SnapshotProvider()) { entry in
            RecentScansView(snapshot: entry.snapshot)
        }
        .configurationDisplayName("Recent scans")
        .description("Your latest scans, one tap to open.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

struct RecentScansView: View {
    let snapshot: LibrarySnapshot
    @Environment(\.widgetFamily) private var family

    var body: some View {
        switch family {
        case .systemSmall: small.spBackground()
        case .systemLarge: list(rows: 3).spBackground()
        default: list(rows: 2).spBackground()
        }
    }

    /// Small widgets have one tap target: the latest scan (or the camera when there is none).
    private var small: some View {
        Group {
            if let doc = snapshot.recent.first {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Latest scan").font(.system(size: 12)).foregroundColor(SPTheme.dim)
                    Spacer(minLength: 0)
                    Text(doc.title.isEmpty ? "Untitled scan" : doc.title)
                        .font(.system(size: 16, weight: .bold)).foregroundColor(SPTheme.onTonal).lineLimit(3)
                    Text("\(pagesLabel(doc.pages)) · \(dayLabel(doc.updatedAt))")
                        .font(.system(size: 12)).foregroundColor(SPTheme.dim).lineLimit(1)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                .widgetURL(WidgetLink.openDocument(doc.id).url)
            } else {
                TileBody(symbol: "doc.viewfinder", label: "Scan your first page", primary: true,
                         iconSize: 32, labelSize: 13)
                    .widgetURL(WidgetLink.scan.url)
            }
        }
    }

    private func list(rows: Int) -> some View {
        VStack(spacing: 8) {
            HeaderRow(title: "Recent scans", subtitle: lastScanLabel(snapshot)) {
                CircleButton(symbol: "doc.viewfinder", primary: true, size: 42, link: .scan)
            }
            if snapshot.recent.isEmpty {
                EmptyPrompt()
            } else {
                VStack(spacing: 6) {
                    ForEach(snapshot.recent.prefix(rows)) { doc in DocRow(doc: doc) }
                }
            }
        }
    }
}

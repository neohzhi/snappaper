import SwiftUI
import WidgetKit

/// The latest scans, tap one to open it. The only widget that shows document titles.
struct RecentScansWidget: Widget {
    let kind = "RecentScansWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: SnapshotProvider()) { entry in
            RecentScansView(snapshot: entry.snapshot)
        }
        .configurationDisplayName(LocalizedStringKey("widget_recent_label"))
        .description(LocalizedStringKey("widget_recent_desc"))
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

struct RecentScansView: View {
    let snapshot: LibrarySnapshot
    @Environment(\.widgetFamily) private var family
    @ScaledMetric(relativeTo: .caption) private var captionSize: CGFloat = 12
    @ScaledMetric(relativeTo: .headline) private var smallTitleSize: CGFloat = 16

    private var l10n: WidgetL10n { WidgetL10n(localeTag: snapshot.localeTag) }

    var body: some View {
        switch family {
        case .systemSmall: small.spBackground()
        default: list.spBackground()
        }
    }

    /// Small widgets have one tap target: the latest scan (or the library when
    /// titles are withheld, or the camera when the library is empty).
    private var small: some View {
        let t = l10n
        let withheld = !snapshot.recentShared && snapshot.total > 0
        return Group {
            if let doc = snapshot.recent.first {
                VStack(alignment: .leading, spacing: 2) {
                    Text(t.string("widget_latest_scan")).font(.system(size: min(captionSize, 15))).foregroundColor(SPTheme.dim)
                        .lineLimit(1).minimumScaleFactor(0.8)
                    Spacer(minLength: 0)
                    Text(doc.title.isEmpty ? t.string("widget_untitled") : doc.title)
                        .font(.system(size: min(smallTitleSize, 20), weight: .bold)).foregroundColor(SPTheme.onTonal)
                        .lineLimit(3).minimumScaleFactor(0.8)
                    Text(t.rowMeta(pages: doc.pages, updatedAt: doc.updatedAt))
                        .font(.system(size: min(captionSize, 15))).foregroundColor(SPTheme.dim)
                        .lineLimit(1).minimumScaleFactor(0.8)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                .widgetURL(WidgetLink.openDocument(doc.id).url)
            } else if withheld {
                TileBody(symbol: "lock.doc", label: t.string("widget_withheld_title"), primary: false,
                         iconSize: 28, labelSize: 12)
                    .widgetURL(WidgetLink.library.url)
            } else {
                TileBody(symbol: "doc.viewfinder", label: t.string("widget_empty_title"), primary: true,
                         iconSize: 32, labelSize: 13)
                    .widgetURL(WidgetLink.scan.url)
            }
        }
    }

    /// Medium and large. The number of rows follows the real height (see `RecentListPlan`), so a
    /// large widget on a big phone lists more and a medium one on a small phone never clips.
    private var list: some View {
        GeometryReader { geo in
            listContent(in: geo.size)
        }
        .widgetURL(WidgetLink.library.url)
    }

    private func listContent(in size: CGSize) -> some View {
        let t = l10n
        let plan = RecentListPlan.plan(height: size.height, count: snapshot.recent.count)
        let withheld = !snapshot.recentShared && snapshot.total > 0
        return VStack(spacing: RecentListPlan.headerGap) {
            HeaderRow(title: t.string("widget_recent_label"), subtitle: t.lastScanLabel(snapshot)) {
                CircleButton(
                    symbol: "doc.viewfinder",
                    primary: true,
                    size: 42,
                    accessibilityLabel: t.string("widget_scan_cd"),
                    link: .scan
                )
            }
            if snapshot.recent.isEmpty {
                if withheld {
                    WithheldPrompt(l10n: t)
                } else {
                    EmptyPrompt(l10n: t)
                }
            } else {
                VStack(spacing: RecentListPlan.rowGap) {
                    ForEach(snapshot.recent.prefix(plan.rows)) { doc in
                        DocRow(doc: doc, l10n: t).frame(height: plan.rowHeight)
                    }
                    // Empty positions keep each row at the height it has in a full list.
                    Spacer(minLength: 0)
                }
            }
        }
        .frame(width: size.width, height: size.height)
    }
}

/// How many document rows fit in the widget. The same rules as `RecentPlan.kt` on Android.
struct RecentListPlan {
    static let headerGap: CGFloat = 8
    static let rowGap: CGFloat = 6
    /// Two text lines (14 pt + 12 pt) plus a little air.
    static let minRowHeight: CGFloat = 36
    static let maxRows = LibrarySnapshot.maxRecent
    private static let headerHeight: CGFloat = 44

    let rows: Int
    let rowHeight: CGFloat

    static func plan(height: CGFloat, count: Int) -> RecentListPlan {
        let room = height.isFinite ? height - headerHeight - headerGap : 0
        let fit = Int(((room + rowGap) / (minRowHeight + rowGap)).rounded(.down))
        let slots = max(1, min(fit, maxRows))
        let share = (room - rowGap * CGFloat(slots - 1)) / CGFloat(slots)
        return RecentListPlan(rows: min(slots, max(0, count)), rowHeight: max(minRowHeight, share))
    }
}

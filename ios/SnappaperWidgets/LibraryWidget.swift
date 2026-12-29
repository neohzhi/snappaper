import SwiftUI
import WidgetKit

/// Document count and shortcuts. Never shows a document title.
struct LibraryWidget: Widget {
    let kind = "LibraryWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: SnapshotProvider()) { entry in
            LibraryView(snapshot: entry.snapshot)
        }
        .configurationDisplayName(LocalizedStringKey("widget_library_label"))
        .description(LocalizedStringKey("widget_library_desc"))
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

struct LibraryView: View {
    let snapshot: LibrarySnapshot
    @Environment(\.widgetFamily) private var family
    @ScaledMetric(relativeTo: .subheadline) private var brandSize: CGFloat = 14
    @ScaledMetric(relativeTo: .largeTitle) private var countSize: CGFloat = 40
    @ScaledMetric(relativeTo: .footnote) private var labelSize: CGFloat = 13
    @ScaledMetric(relativeTo: .caption2) private var metaSize: CGFloat = 11

    private var l10n: WidgetL10n { WidgetL10n(localeTag: snapshot.localeTag) }

    var body: some View {
        switch family {
        case .systemSmall: small.spBackground()
        case .systemLarge: large.spBackground()
        default: medium.spBackground()
        }
    }

    private var header: some View {
        let t = l10n
        return HeaderRow(title: t.string("widget_app_name"), subtitle: t.lastScanLabel(snapshot)) {
            HStack(spacing: 8) {
                CircleButton(
                    symbol: "magnifyingglass",
                    size: 38,
                    accessibilityLabel: t.string("widget_search_cd"),
                    link: .search
                )
                CircleButton(
                    symbol: "doc.viewfinder",
                    primary: true,
                    size: 42,
                    accessibilityLabel: t.string("widget_scan_cd"),
                    link: .scan
                )
            }
        }
    }

    private var stats: some View {
        let t = l10n
        return HStack(spacing: 6) {
            StatTile(value: snapshot.total, label: t.docsLabel(snapshot.total), link: .library)
            StatTile(value: snapshot.favorites, label: t.string("widget_starred"), link: .favorites)
        }
    }

    private var small: some View {
        let t = l10n
        return VStack(alignment: .leading, spacing: 2) {
            Text(t.string("widget_app_name")).font(.system(size: min(brandSize, 18), weight: .bold)).foregroundColor(SPTheme.dim)
                .lineLimit(1).minimumScaleFactor(0.8)
            Spacer(minLength: 0)
            Text("\(snapshot.total)").font(.system(size: min(countSize, 48), weight: .bold)).foregroundColor(SPTheme.onTonal)
                .lineLimit(1).minimumScaleFactor(0.6)
            Text(t.docsLabel(snapshot.total))
                .font(.system(size: min(labelSize, 16))).foregroundColor(SPTheme.dim)
                .lineLimit(1).minimumScaleFactor(0.8)
            Text(t.lastScanLabel(snapshot)).font(.system(size: min(metaSize, 14))).foregroundColor(SPTheme.dim)
                .lineLimit(1).minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .widgetURL(WidgetLink.library.url)
    }

    private var medium: some View {
        VStack(spacing: 8) {
            header
            if snapshot.total == 0 { EmptyPrompt(l10n: l10n) } else { stats }
        }
        .widgetURL(WidgetLink.library.url)
    }

    private var large: some View {
        let t = l10n
        return VStack(spacing: 8) {
            header
            if snapshot.total == 0 { EmptyPrompt(l10n: t) } else { stats }
            HStack(spacing: 6) {
                Tile(
                    symbol: "square.and.arrow.down",
                    label: t.string("widget_import"),
                    iconSize: 24,
                    labelSize: 12,
                    accessibilityLabel: t.string("widget_import_cd"),
                    link: .importFile
                )
                Tile(
                    symbol: "person.text.rectangle",
                    label: t.string("widget_id"),
                    iconSize: 24,
                    labelSize: 12,
                    accessibilityLabel: t.string("widget_id_cd"),
                    link: .idCard
                )
                Tile(
                    symbol: "photo.on.rectangle",
                    label: t.string("widget_pdf"),
                    iconSize: 24,
                    labelSize: 12,
                    accessibilityLabel: t.string("widget_pdf_cd"),
                    link: .gallery
                )
            }
            .frame(height: 68)
        }
        .widgetURL(WidgetLink.library.url)
    }
}

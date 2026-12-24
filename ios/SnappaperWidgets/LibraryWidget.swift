import SwiftUI
import WidgetKit

/// Document count and shortcuts. Never shows a document title.
struct LibraryWidget: Widget {
    let kind = "LibraryWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: SnapshotProvider()) { entry in
            LibraryView(snapshot: entry.snapshot)
        }
        .configurationDisplayName("Library")
        .description("Document count and shortcuts.")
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

    var body: some View {
        switch family {
        case .systemSmall: small.spBackground()
        case .systemLarge: large.spBackground()
        default: medium.spBackground()
        }
    }

    private var header: some View {
        HeaderRow(title: "Snappaper", subtitle: lastScanLabel(snapshot)) {
            HStack(spacing: 8) {
                CircleButton(symbol: "magnifyingglass", size: 38, link: .search)
                CircleButton(symbol: "doc.viewfinder", primary: true, size: 42, link: .scan)
            }
        }
    }

    private var stats: some View {
        HStack(spacing: 6) {
            StatTile(value: snapshot.total, label: snapshot.total == 1 ? "document" : "documents", link: .library)
            StatTile(value: snapshot.favorites, label: "starred", link: .favorites)
        }
    }

    private var small: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("Snappaper").font(.system(size: min(brandSize, 18), weight: .bold)).foregroundColor(SPTheme.dim)
                .lineLimit(1).minimumScaleFactor(0.8)
            Spacer(minLength: 0)
            Text("\(snapshot.total)").font(.system(size: min(countSize, 48), weight: .bold)).foregroundColor(SPTheme.onTonal)
                .lineLimit(1).minimumScaleFactor(0.6)
            Text(snapshot.total == 1 ? "document" : "documents")
                .font(.system(size: min(labelSize, 16))).foregroundColor(SPTheme.dim)
                .lineLimit(1).minimumScaleFactor(0.8)
            Text(lastScanLabel(snapshot)).font(.system(size: min(metaSize, 14))).foregroundColor(SPTheme.dim)
                .lineLimit(1).minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .widgetURL(WidgetLink.library.url)
    }

    private var medium: some View {
        VStack(spacing: 8) {
            header
            if snapshot.total == 0 { EmptyPrompt() } else { stats }
        }
        .widgetURL(WidgetLink.library.url)
    }

    private var large: some View {
        VStack(spacing: 8) {
            header
            if snapshot.total == 0 { EmptyPrompt() } else { stats }
            HStack(spacing: 6) {
                Tile(symbol: "square.and.arrow.down", label: "Import", iconSize: 24, labelSize: 12, link: .importFile)
                Tile(symbol: "person.text.rectangle", label: "ID card", iconSize: 24, labelSize: 12, link: .idCard)
                Tile(symbol: "photo.on.rectangle", label: "To PDF", iconSize: 24, labelSize: 12, link: .gallery)
            }
            .frame(height: 68)
        }
        .widgetURL(WidgetLink.library.url)
    }
}

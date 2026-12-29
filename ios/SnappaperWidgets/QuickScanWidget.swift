import SwiftUI
import WidgetKit

private struct QuickScanEntry: TimelineEntry {
    let date: Date
    let localeTag: String?
}

private struct QuickScanProvider: TimelineProvider {
    func placeholder(in context: Context) -> QuickScanEntry {
        QuickScanEntry(date: Date(), localeTag: LibrarySnapshot.load().localeTag)
    }

    func getSnapshot(in context: Context, completion: @escaping (QuickScanEntry) -> Void) {
        completion(QuickScanEntry(date: Date(), localeTag: LibrarySnapshot.load().localeTag))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<QuickScanEntry>) -> Void) {
        completion(Timeline(
            entries: [QuickScanEntry(date: Date(), localeTag: LibrarySnapshot.load().localeTag)],
            policy: .never
        ))
    }
}

struct QuickScanWidget: Widget {
    let kind = "QuickScanWidget"

    private var families: [WidgetFamily] {
        var f: [WidgetFamily] = [.systemSmall, .systemMedium, .systemLarge]
        if #available(iOS 16.0, *) { f.append(.accessoryCircular) }
        return f
    }

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: QuickScanProvider()) { entry in
            QuickScanView(localeTag: entry.localeTag)
        }
        .configurationDisplayName(LocalizedStringKey("widget_quick_label"))
        .description(LocalizedStringKey("widget_quick_desc"))
        .supportedFamilies(families)
    }
}

struct QuickScanView: View {
    let localeTag: String?
    @Environment(\.widgetFamily) private var family

    private var l10n: WidgetL10n { WidgetL10n(localeTag: localeTag) }

    var body: some View {
        let t = l10n
        if #available(iOS 16.0, *), family == .accessoryCircular {
            ZStack {
                AccessoryWidgetBackground()
                Image(systemName: "doc.viewfinder").font(.system(size: 22, weight: .semibold))
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(t.string("widget_scan_cd"))
            .widgetURL(WidgetLink.scan.url)
            .spBackground(clear: true)
        } else if family == .systemSmall {
            // Small widgets allow one tap target: the whole widget scans.
            TileBody(
                symbol: "doc.viewfinder",
                label: t.string("widget_scan"),
                primary: true,
                iconSize: 38,
                labelSize: 15,
                accessibilityLabel: t.string("widget_scan_cd")
            )
            .widgetURL(WidgetLink.scan.url)
            .spBackground()
        } else if family == .systemLarge {
            VStack(spacing: 6) {
                HStack(spacing: 6) {
                    Tile(
                        symbol: "doc.viewfinder",
                        label: t.string("widget_scan"),
                        primary: true,
                        iconSize: 32,
                        labelSize: 14,
                        accessibilityLabel: t.string("widget_scan_cd"),
                        link: .scan
                    )
                    Tile(
                        symbol: "square.and.arrow.down",
                        label: t.string("widget_import"),
                        iconSize: 32,
                        labelSize: 14,
                        accessibilityLabel: t.string("widget_import_cd"),
                        link: .importFile
                    )
                }
                HStack(spacing: 6) {
                    Tile(
                        symbol: "person.text.rectangle",
                        label: t.string("widget_id"),
                        iconSize: 32,
                        labelSize: 14,
                        accessibilityLabel: t.string("widget_id_cd"),
                        link: .idCard
                    )
                    Tile(
                        symbol: "photo.on.rectangle",
                        label: t.string("widget_pdf"),
                        iconSize: 32,
                        labelSize: 14,
                        accessibilityLabel: t.string("widget_pdf_cd"),
                        link: .gallery
                    )
                }
            }
            .spBackground()
        } else {
            GeometryReader { geo in
                let gap: CGFloat = 6
                let unit = (geo.size.width - gap * 3) / 4.4
                HStack(spacing: gap) {
                    Tile(
                        symbol: "doc.viewfinder",
                        label: t.string("widget_scan"),
                        primary: true,
                        iconSize: 26,
                        accessibilityLabel: t.string("widget_scan_cd"),
                        link: .scan
                    )
                    .frame(width: unit * 1.4)
                    Tile(
                        symbol: "square.and.arrow.down",
                        label: t.string("widget_import"),
                        iconSize: 26,
                        accessibilityLabel: t.string("widget_import_cd"),
                        link: .importFile
                    )
                    .frame(width: unit)
                    Tile(
                        symbol: "person.text.rectangle",
                        label: t.string("widget_id"),
                        iconSize: 26,
                        accessibilityLabel: t.string("widget_id_cd"),
                        link: .idCard
                    )
                    .frame(width: unit)
                    Tile(
                        symbol: "photo.on.rectangle",
                        label: t.string("widget_pdf"),
                        iconSize: 26,
                        accessibilityLabel: t.string("widget_pdf_cd"),
                        link: .gallery
                    )
                    .frame(width: unit)
                }
            }
            .spBackground()
        }
    }
}

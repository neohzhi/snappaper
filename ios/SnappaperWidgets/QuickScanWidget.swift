import SwiftUI
import WidgetKit

private struct QuickScanEntry: TimelineEntry {
    let date: Date
}

private struct QuickScanProvider: TimelineProvider {
    func placeholder(in context: Context) -> QuickScanEntry {
        QuickScanEntry(date: Date())
    }

    func getSnapshot(in context: Context, completion: @escaping (QuickScanEntry) -> Void) {
        completion(QuickScanEntry(date: Date()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<QuickScanEntry>) -> Void) {
        completion(Timeline(entries: [QuickScanEntry(date: Date())], policy: .never))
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
        StaticConfiguration(kind: kind, provider: QuickScanProvider()) { _ in
            QuickScanView()
        }
        .configurationDisplayName("Quick scan")
        .description("One-tap scan, import and ID card.")
        .supportedFamilies(families)
    }
}

struct QuickScanView: View {
    @Environment(\.widgetFamily) private var family

    var body: some View {
        if #available(iOS 16.0, *), family == .accessoryCircular {
            ZStack {
                AccessoryWidgetBackground()
                Image(systemName: "doc.viewfinder").font(.system(size: 22, weight: .semibold))
            }
            .widgetURL(WidgetLink.scan.url)
            .spBackground(clear: true)
        } else if family == .systemSmall {
            // Small widgets allow one tap target: the whole widget scans.
            TileBody(symbol: "doc.viewfinder", label: "Scan", primary: true, iconSize: 38, labelSize: 15)
                .widgetURL(WidgetLink.scan.url)
                .spBackground()
        } else if family == .systemLarge {
            VStack(spacing: 6) {
                HStack(spacing: 6) {
                    Tile(symbol: "doc.viewfinder", label: "Scan", primary: true, iconSize: 32, labelSize: 14, link: .scan)
                    Tile(symbol: "square.and.arrow.down", label: "Import", iconSize: 32, labelSize: 14, link: .importFile)
                }
                HStack(spacing: 6) {
                    Tile(symbol: "person.text.rectangle", label: "ID card", iconSize: 32, labelSize: 14, link: .idCard)
                    Tile(symbol: "photo.on.rectangle", label: "To PDF", iconSize: 32, labelSize: 14, link: .gallery)
                }
            }
            .spBackground()
        } else {
            GeometryReader { geo in
                let gap: CGFloat = 6
                let unit = (geo.size.width - gap * 3) / 4.4
                HStack(spacing: gap) {
                    Tile(symbol: "doc.viewfinder", label: "Scan", primary: true, iconSize: 26, link: .scan)
                        .frame(width: unit * 1.4)
                    Tile(symbol: "square.and.arrow.down", label: "Import", iconSize: 26, link: .importFile)
                        .frame(width: unit)
                    Tile(symbol: "person.text.rectangle", label: "ID card", iconSize: 26, link: .idCard)
                        .frame(width: unit)
                    Tile(symbol: "photo.on.rectangle", label: "To PDF", iconSize: 26, link: .gallery)
                        .frame(width: unit)
                }
            }
            .spBackground()
        }
    }
}

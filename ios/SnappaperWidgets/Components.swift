import SwiftUI
import WidgetKit

/// Visual only (no link), so it can sit inside `widgetURL` on small widgets or inside a `Link`.
struct TileBody: View {
    let symbol: String
    let label: String
    var primary = false
    var iconSize: CGFloat = 22
    var labelSize: CGFloat = 11

    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: symbol).font(.system(size: iconSize, weight: .semibold))
            Text(label)
                .font(.system(size: labelSize, weight: .bold))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .foregroundColor(primary ? SPTheme.onPrimary : SPTheme.onTonal)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(primary ? SPTheme.primary : SPTheme.tonal)
        )
    }
}

struct Tile: View {
    let symbol: String
    let label: String
    var primary = false
    var iconSize: CGFloat = 22
    var labelSize: CGFloat = 11
    let link: WidgetLink

    var body: some View {
        Link(destination: link.url) {
            TileBody(symbol: symbol, label: label, primary: primary, iconSize: iconSize, labelSize: labelSize)
        }
    }
}

struct CircleButton: View {
    let symbol: String
    var primary = false
    var size: CGFloat = 40
    let link: WidgetLink

    var body: some View {
        Link(destination: link.url) {
            Image(systemName: symbol)
                .font(.system(size: size * 0.45, weight: .semibold))
                .foregroundColor(primary ? SPTheme.onPrimary : SPTheme.onTonal)
                .frame(width: size, height: size)
                .background(Circle().fill(primary ? SPTheme.primary : SPTheme.tonal))
        }
    }
}

/// Title + one line of detail on the left, buttons on the right.
struct HeaderRow<Trailing: View>: View {
    let title: String
    let subtitle: String
    let trailing: Trailing

    init(title: String, subtitle: String, @ViewBuilder trailing: () -> Trailing) {
        self.title = title
        self.subtitle = subtitle
        self.trailing = trailing()
    }

    var body: some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.system(size: 16, weight: .bold)).foregroundColor(SPTheme.text).lineLimit(1)
                Text(subtitle).font(.system(size: 12)).foregroundColor(SPTheme.dim).lineLimit(1)
            }
            Spacer(minLength: 4)
            trailing
        }
        .frame(height: 44)
    }
}

struct StatTile: View {
    let value: Int
    let label: String
    let link: WidgetLink

    var body: some View {
        Link(destination: link.url) {
            VStack(alignment: .leading, spacing: 0) {
                Text("\(value)").font(.system(size: 22, weight: .bold)).foregroundColor(SPTheme.onTonal)
                Text(label).font(.system(size: 12)).foregroundColor(SPTheme.dim).lineLimit(1)
            }
            .padding(.horizontal, 14)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(SPTheme.tonal))
        }
    }
}

struct DocRow: View {
    let doc: RecentDoc

    var body: some View {
        Link(destination: WidgetLink.openDocument(doc.id).url) {
            VStack(alignment: .leading, spacing: 1) {
                Text(doc.title.isEmpty ? "Untitled scan" : doc.title)
                    .font(.system(size: 14, weight: .bold)).foregroundColor(SPTheme.onTonal).lineLimit(1)
                Text("\(pagesLabel(doc.pages)) · \(dayLabel(doc.updatedAt))")
                    .font(.system(size: 12)).foregroundColor(SPTheme.dim).lineLimit(1)
            }
            .padding(.horizontal, 14)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(SPTheme.tonal))
        }
    }
}

/// "Scan your first page" prompt.
struct EmptyPrompt: View {
    var body: some View {
        Link(destination: WidgetLink.scan.url) {
            VStack(alignment: .leading, spacing: 1) {
                Text("Scan your first page").font(.system(size: 16, weight: .bold))
                Text("Tap to open the camera").font(.system(size: 12))
            }
            .foregroundColor(SPTheme.onPrimary)
            .padding(.horizontal, 16)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(SPTheme.primary))
        }
    }
}

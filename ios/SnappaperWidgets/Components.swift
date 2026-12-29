import SwiftUI
import WidgetKit

/// Applies WidgetKit accenting on iOS 16+ while keeping the iOS 15 deployment target.
extension View {
    @ViewBuilder
    func spAccentable() -> some View {
        if #available(iOS 16.0, *) {
            self.widgetAccentable()
        } else {
            self
        }
    }
}

private struct AdaptiveTileSurface<S: Shape>: View {
    let shape: S
    let fullColorFill: Color
    var primary = false

    @ViewBuilder
    var body: some View {
        if #available(iOS 16.0, *) {
            AdaptiveTileSurfaceModern(
                shape: shape,
                fullColorFill: fullColorFill,
                primary: primary
            )
        } else {
            shape.fill(fullColorFill)
        }
    }
}

@available(iOS 16.0, *)
private struct AdaptiveTileSurfaceModern<S: Shape>: View {
    let shape: S
    let fullColorFill: Color
    let primary: Bool
    @Environment(\.widgetRenderingMode) private var renderingMode

    var body: some View {
        if renderingMode == .fullColor {
            shape.fill(fullColorFill)
        } else {
            shape.fill(Color.primary.opacity(primary ? 0.22 : 0.12))
        }
    }
}

/// Visual only (no link), so it can sit inside `widgetURL` on small widgets or inside a `Link`.
struct TileBody: View {
    let symbol: String
    let label: String
    var primary = false
    var iconSize: CGFloat = 22
    var labelSize: CGFloat = 11
    var accessibilityLabel: String? = nil

    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: symbol)
                .font(.system(size: iconSize, weight: .semibold))
                .spAccentable()
            Text(label)
                .font(.system(size: labelSize, weight: .bold))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .foregroundColor(primary ? SPTheme.onPrimary : SPTheme.onTonal)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            AdaptiveTileSurface(
                shape: RoundedRectangle(cornerRadius: 16, style: .continuous),
                fullColorFill: primary ? SPTheme.primary : SPTheme.tonal,
                primary: primary
            )
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel ?? label)
    }
}

struct Tile: View {
    let symbol: String
    let label: String
    var primary = false
    var iconSize: CGFloat = 22
    var labelSize: CGFloat = 11
    var accessibilityLabel: String? = nil
    let link: WidgetLink

    var body: some View {
        Link(destination: link.url) {
            TileBody(
                symbol: symbol,
                label: label,
                primary: primary,
                iconSize: iconSize,
                labelSize: labelSize,
                accessibilityLabel: accessibilityLabel
            )
        }
    }
}

struct CircleButton: View {
    let symbol: String
    var primary = false
    var size: CGFloat = 40
    var accessibilityLabel: String? = nil
    let link: WidgetLink

    var body: some View {
        Link(destination: link.url) {
            Image(systemName: symbol)
                .font(.system(size: size * 0.45, weight: .semibold))
                .spAccentable()
                .foregroundColor(primary ? SPTheme.onPrimary : SPTheme.onTonal)
                .frame(width: size, height: size)
                .background(
                    AdaptiveTileSurface(
                        shape: Circle(),
                        fullColorFill: primary ? SPTheme.primary : SPTheme.tonal,
                        primary: primary
                    )
                )
        }
        .accessibilityLabel(accessibilityLabel ?? "")
    }
}

/// Title + one line of detail on the left, buttons on the right.
struct HeaderRow<Trailing: View>: View {
    let title: String
    let subtitle: String
    let trailing: Trailing
    @ScaledMetric(relativeTo: .headline) private var titleSize: CGFloat = 16
    @ScaledMetric(relativeTo: .caption) private var subtitleSize: CGFloat = 12

    init(title: String, subtitle: String, @ViewBuilder trailing: () -> Trailing) {
        self.title = title
        self.subtitle = subtitle
        self.trailing = trailing()
    }

    var body: some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.system(size: min(titleSize, 19), weight: .bold))
                    .foregroundColor(SPTheme.text)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text(subtitle)
                    .font(.system(size: min(subtitleSize, 14)))
                    .foregroundColor(SPTheme.dim)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            Spacer(minLength: 4)
            trailing
        }
        .frame(minHeight: 44)
    }
}

struct StatTile: View {
    let value: Int
    let label: String
    let link: WidgetLink
    @ScaledMetric(relativeTo: .title2) private var valueSize: CGFloat = 22
    @ScaledMetric(relativeTo: .caption) private var labelSize: CGFloat = 12

    var body: some View {
        Link(destination: link.url) {
            VStack(alignment: .leading, spacing: 0) {
                Text("\(value)")
                    .font(.system(size: min(valueSize, 28), weight: .bold))
                    .foregroundColor(SPTheme.onTonal)
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
                    .spAccentable()
                Text(label)
                    .font(.system(size: min(labelSize, 15)))
                    .foregroundColor(SPTheme.dim)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .padding(.horizontal, 14)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .background(
                AdaptiveTileSurface(
                    shape: RoundedRectangle(cornerRadius: 16, style: .continuous),
                    fullColorFill: SPTheme.tonal
                )
            )
        }
    }
}

struct DocRow: View {
    let doc: RecentDoc
    let l10n: WidgetL10n
    @ScaledMetric(relativeTo: .subheadline) private var titleSize: CGFloat = 14
    @ScaledMetric(relativeTo: .caption) private var metaSize: CGFloat = 12

    var body: some View {
        Link(destination: WidgetLink.openDocument(doc.id).url) {
            VStack(alignment: .leading, spacing: 1) {
                Text(doc.title.isEmpty ? l10n.string("widget_untitled") : doc.title)
                    .font(.system(size: min(titleSize, 17), weight: .bold))
                    .foregroundColor(SPTheme.onTonal)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                Text(l10n.rowMeta(pages: doc.pages, updatedAt: doc.updatedAt))
                    .font(.system(size: min(metaSize, 14)))
                    .foregroundColor(SPTheme.dim)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .padding(.horizontal, 14)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .background(
                AdaptiveTileSurface(
                    shape: RoundedRectangle(cornerRadius: 16, style: .continuous),
                    fullColorFill: SPTheme.tonal
                )
            )
        }
    }
}

/// "Scan your first page" prompt.
struct EmptyPrompt: View {
    let l10n: WidgetL10n
    @ScaledMetric(relativeTo: .headline) private var titleSize: CGFloat = 16
    @ScaledMetric(relativeTo: .caption) private var subtitleSize: CGFloat = 12

    var body: some View {
        Link(destination: WidgetLink.scan.url) {
            VStack(alignment: .leading, spacing: 1) {
                Text(l10n.string("widget_empty_title"))
                    .font(.system(size: min(titleSize, 19), weight: .bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text(l10n.string("widget_empty_meta"))
                    .font(.system(size: min(subtitleSize, 14)))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .foregroundColor(SPTheme.onPrimary)
            .padding(.horizontal, 16)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .background(
                AdaptiveTileSurface(
                    shape: RoundedRectangle(cornerRadius: 16, style: .continuous),
                    fullColorFill: SPTheme.primary,
                    primary: true
                )
            )
        }
    }
}

/// Shown when the user has documents but titles are withheld from the widget.
struct WithheldPrompt: View {
    let l10n: WidgetL10n
    @ScaledMetric(relativeTo: .headline) private var titleSize: CGFloat = 15
    @ScaledMetric(relativeTo: .caption) private var subtitleSize: CGFloat = 12

    var body: some View {
        Link(destination: WidgetLink.library.url) {
            VStack(alignment: .leading, spacing: 1) {
                Text(l10n.string("widget_withheld_title"))
                    .font(.system(size: min(titleSize, 18), weight: .bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text(l10n.string("widget_withheld_meta"))
                    .font(.system(size: min(subtitleSize, 14)))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .foregroundColor(SPTheme.onTonal)
            .padding(.horizontal, 16)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .background(
                AdaptiveTileSurface(
                    shape: RoundedRectangle(cornerRadius: 16, style: .continuous),
                    fullColorFill: SPTheme.tonal
                )
            )
        }
    }
}

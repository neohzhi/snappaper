import SwiftUI
import WidgetKit

@main
struct SnappaperWidgetsBundle: WidgetBundle {
    var body: some Widget {
        QuickScanWidget()
        LibraryWidget()
        RecentScansWidget()
    }
}

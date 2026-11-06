import WidgetKit
import SwiftUI

@main
struct MangaBarWidgetsBundle: WidgetBundle {
    var body: some Widget {
        CurrentlyReadingWidget()
        QuickSearchWidget()
        NewReleasesWidget()
    }
}

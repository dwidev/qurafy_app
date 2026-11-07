import WidgetKit
import SwiftUI

@main
struct QurafyWidgetsBundle: WidgetBundle {
    var body: some Widget {
        QurafyLiveActivityWidget()
        QurafyPrayerWidget()
        QurafyPrayerIconWidget()
        QurafyPrayerListWidget()
        QurafyPrayerFocusWidget()
        QurafyPrayerLockWidget()
        QurafyKhatamWidget()
        QurafyKhatamGroupWidget()
        QurafyDailyVerseWidget()
        QurafyDailyVerseFocusWidget()
        QurafyPrayerLockMinimalWidget()
        QurafyPrayerLockRangeWidget()
    }
}

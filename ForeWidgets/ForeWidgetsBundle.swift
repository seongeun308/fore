//
//  ForeWidgetsBundle.swift
//  ForeWidgets
//

import SwiftUI
import WidgetKit

@main
struct ForeWidgetsBundle: WidgetBundle {
    var body: some Widget {
        TodayLiveActivity()
        ReminderListWidget()
    }
}

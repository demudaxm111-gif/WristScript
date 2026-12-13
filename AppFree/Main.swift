import SwiftUI

@main struct WristScriptApp: App {
    var body: some Scene {
        WindowGroup {
            ScrollView {
                TimelineView(.everyMinute) { tick in
                    VStack(spacing: 8) {
                        if BundledSchedule.lessons.isEmpty {
                            Text("Расписание не найдено")
                        } else {
                            SchoolView(rows: BundledSchedule.lessons, now: tick.date)
                        }
                        Text("WristScript Free · 1.2")
                            .font(.caption2).foregroundStyle(.secondary)
                        #if os(watchOS)
                        Text("Зажми циферблат → Изменить → Расширения → WristScript")
                            .font(.caption2).foregroundStyle(.secondary)
                        #endif
                    }.padding(5)
                }
            }.preferredColorScheme(.dark)
        }
    }
}

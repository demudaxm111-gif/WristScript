import SwiftUI
import WidgetKit

struct Entry: TimelineEntry { let date: Date }
struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> Entry { Entry(date: .now) }
    func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) {
        completion(Entry(date: .now))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
        let start = Date()
        let cal = Calendar.current
        var dates: Set<Date> = [start]
        let horizon = start.addingTimeInterval(24 * 3600)
        for slot in Slot.upcoming(BundledSchedule.lessons, at: start) {
            for date in [slot.id, slot.end, cal.startOfDay(for: slot.id)]
                where date > start && date <= horizon {
                dates.insert(date)
            }
        }
        if let tomorrow = cal.date(byAdding: .day, value: 1, to: cal.startOfDay(for: start)) {
            dates.insert(tomorrow)
        }
        completion(Timeline(entries: dates.sorted().map { Entry(date: $0) },
                            policy: .after(horizon)))
    }
}
struct Face: View {
    @Environment(\.widgetFamily) var family
    let now: Date
    var body: some View {
        Group {
            if let slot = Slot.upcoming(BundledSchedule.lessons, at: now).first {
                switch family {
                case .accessoryCircular:
                    VStack(spacing: 0) {
                        Text(slot.lesson.icon).font(.system(size: 14))
                        Text(slot.lesson.room.isEmpty ? String(slot.lesson.times.prefix(5)) : slot.lesson.room)
                            .font(.system(size: 12, weight: .bold)).lineLimit(1).minimumScaleFactor(0.5)
                    }
                case .accessoryInline:
                    Text(slot.lesson.subject + " " + slot.lesson.room)
                default:
                    LessonFace(slot: slot, now: now)
                }
            } else {
                Text("Нет расписания")
            }
        }.containerBackground(for: .widget) { Color.clear }
    }
}
@main struct WristWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "WristScript", provider: Provider()) { entry in
            Face(now: entry.date)
        }.configurationDisplayName("WristScript")
            .description("Расписание без App Groups.")
            .supportedFamilies([.accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

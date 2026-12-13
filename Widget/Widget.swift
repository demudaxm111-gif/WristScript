import SwiftUI
import WidgetKit

struct Entry: TimelineEntry {
    let date: Date
    let card: Card
}
struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> Entry { Entry(date:.now, card:Card().resolved(.now)) }
    func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) {
        completion(Entry(date:.now,card:Card.load().resolved(.now)))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
        let c = Card.load()
        let start = Date()
        if let rows = c.lessons {
            let cal = Calendar.current
            var dates: Set<Date> = [start]
            for slot in Slot.upcoming(rows,at:start) where slot.offset < 4 {
                for date in [slot.id,slot.end,cal.startOfDay(for:slot.id)] where date > start {
                    dates.insert(date)
                }
            }
            if let tomorrow = cal.date(byAdding:.day,value:1,to:cal.startOfDay(for:start)) { dates.insert(tomorrow) }
            completion(Timeline(entries:dates.sorted().map { Entry(date:$0,card:c) },policy:.after(start.addingTimeInterval(21600))))
            return
        }
        let entries = (0..<(c.day ? 36 : 1)).map { i -> Entry in
            let d = start.addingTimeInterval(Double(i)*600)
            return Entry(date:d, card:c.resolved(d))
        }
        completion(Timeline(entries:entries,policy:.after(start.addingTimeInterval(c.day ? 21000 : 3600))))
    }
}
struct Face: View {
    @Environment(\.widgetFamily) var family
    let card: Card
    let now: Date
    var body: some View {
        Group {
            if let rows = card.lessons, let slot = Slot.upcoming(rows,at:now).first {
                switch family {
                case .accessoryCircular:
                    VStack(spacing:0) {
                        Text(slot.lesson.icon).font(.system(size:14))
                        Text(slot.lesson.room.isEmpty ? String(slot.lesson.times.prefix(5)) : slot.lesson.room)
                            .font(.system(size:12,weight:.bold)).lineLimit(1).minimumScaleFactor(0.6)
                    }
                case .accessoryInline: Text(slot.lesson.subject + " " + slot.lesson.room)
                default: LessonFace(slot:slot,now:now)
                }
            } else {
            switch family {
            case .accessoryCircular: Dial(c:card)
            case .accessoryInline: Text("\(card.title) \(card.value)")
            default: Panel(c:card)
            }
            }
        }.containerBackground(for:.widget) { Color.clear }
    }
}
@main struct WristWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind:"WristScript", provider:Provider()) { entry in
            Face(card:entry.card,now:entry.date)
        }.configurationDisplayName("WristScript")
         .description("Расписание, карточка или прогресс дня.")
         .supportedFamilies([.accessoryCircular,.accessoryRectangular,.accessoryInline])
    }
}

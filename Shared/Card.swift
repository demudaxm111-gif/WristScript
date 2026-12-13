import SwiftUI
import WidgetKit

struct Card: Codable, Equatable {
    var lessons: [Lesson]?
    var title = "Мой день"
    var value = ""
    var note = ""
    var percent = 50
    var day = true
    var sent = Date()
    static let group = "group.com.demudaxm.wristscript"
    static var storage: UserDefaults {
        #if os(watchOS)
        return UserDefaults(suiteName: group) ?? .standard
        #else
        return .standard
        #endif
    }
    static func load() -> Card {
        guard let data = storage.data(forKey: "card"),
              let result = try? JSONDecoder().decode(Card.self, from: data) else { return Card() }
        return result
    }
    func resolved(_ date: Date) -> Card {
        guard day, let interval = Calendar.current.dateInterval(of: .day, for: date) else { return self }
        var c = self
        c.percent = Int(date.timeIntervalSince(interval.start) / interval.duration * 100)
        c.value = "\(c.percent)%"
        c.note = date.formatted(.dateTime.weekday(.wide).day().month(.abbreviated).locale(Locale(identifier:"ru_RU")))
        return c
    }
    init() {}
    init?(url: URL) {
        guard url.scheme == "wristscript", url.host == "set",
              let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems else { return nil }
        func field(_ key: String, _ limit: Int) -> String {
            String((items.first { $0.name == key }?.value ?? "").prefix(limit))
        }
        value = field("value", 18)
        guard !value.isEmpty else { return nil }
        day = false
        title = field("title", 30)
        note = field("note", 48)
        percent = min(100, max(0, Int(field("percent", 6)) ?? 0))
    }
}
struct Dial: View {
    let c: Card
    var body: some View {
        ZStack {
            Circle().stroke(Color.secondary.opacity(0.35), lineWidth: 3)
            Circle().trim(from: 0, to: CGFloat(c.percent)/100)
                .stroke(Color.mint, style: StrokeStyle(lineWidth: 3,lineCap: .round))
                .rotationEffect(.degrees(-90)).widgetAccentable()
            Text(c.value).font(.system(size: 17,weight:.bold,design:.rounded))
                .lineLimit(1).minimumScaleFactor(0.45).padding(4)
        }.padding(2).aspectRatio(1,contentMode:.fit)
    }
}
struct Panel: View {
    let c: Card
    var body: some View {
        VStack(alignment:.leading,spacing:2) {
            HStack(spacing:4) {
                Text(c.title).font(.caption.bold()).foregroundStyle(.mint).widgetAccentable()
                Spacer(minLength:2)
                Text(c.value).font(.headline.monospacedDigit()).layoutPriority(1)
            }
            if !c.note.isEmpty { Text(c.note).font(.caption2).foregroundStyle(.secondary) }
            GeometryReader { g in
                Capsule().fill(.secondary.opacity(0.3)).overlay(alignment:.leading) {
                    Capsule().fill(.mint).frame(width:g.size.width*CGFloat(c.percent)/100).widgetAccentable()
                }
            }.frame(height:4).padding(.top,3)
        }.lineLimit(1).minimumScaleFactor(0.65)
    }
}

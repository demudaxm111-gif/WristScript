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
    static var sharedFile: URL? {
        #if os(watchOS)
        return FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group)?
            .appendingPathComponent("card.json")
        #else
        return nil
        #endif
    }
    static func decoded(_ data: Data?) -> Card? {
        guard let data else { return nil }
        return try? JSONDecoder().decode(Card.self, from: data)
    }
    // Read the same atomic file from the watch app and WidgetKit process.
    // The old suite is read only for migration from version 1.
    static func loadShared() -> Card? {
        guard let file = sharedFile else { return nil }
        let current = decoded(try? Data(contentsOf: file))
        let legacy = decoded(UserDefaults(suiteName: group)?.data(forKey: "card"))
        return [current, legacy].compactMap { $0 }.max { $0.sent < $1.sent }
    }
    static func load() -> Card {
        let local = decoded(UserDefaults.standard.data(forKey: "card"))
        #if os(watchOS)
        return [local, loadShared()].compactMap { $0 }.max { $0.sent < $1.sent } ?? Card()
        #else
        return local ?? Card()
        #endif
    }
    @discardableResult
    static func save(_ data: Data) -> Bool {
        guard decoded(data) != nil else { return false }
        UserDefaults.standard.set(data, forKey: "card")
        #if os(watchOS)
        guard let file = sharedFile else { return false }
        do {
            try data.write(to: file, options: .atomic)
            return true
        } catch { return false }
        #else
        return true
        #endif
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

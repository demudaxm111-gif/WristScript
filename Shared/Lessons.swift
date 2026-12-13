import Foundation

struct Lesson: Codable, Equatable {
    let day: Int
    let subject, room, icon: String
    let start, end: Int
    var times: String {
        String(format:"%02d:%02d–%02d:%02d",start/60,start%60,end/60,end%60)
    }
    var place: String { room.isEmpty ? "" : "каб. " + room }
    static func decode(_ data: Data) throws -> [Lesson] {
        guard data.count < 48000 else { throw CocoaError(.fileReadTooLarge) }
        let rows = try JSONDecoder().decode([Lesson].self,from:data)
        guard !rows.isEmpty, rows.count <= 100, rows.allSatisfy({
            (1...7).contains($0.day) && $0.start >= 0 && $0.start < $0.end && $0.end < 1440 &&
            !$0.subject.isEmpty && $0.subject.count <= 60 && $0.room.count <= 24 && $0.icon.count <= 4
        }) else { throw CocoaError(.fileReadCorruptFile) }
        return rows
    }
}
struct Slot: Identifiable {
    let lesson: Lesson
    let id, end: Date
    let offset, index, total: Int
    var dayName: String {
        if offset == 0 { return "Сегодня" }
        if offset == 1 { return "Завтра" }
        return ["В понедельник","Во вторник","В среду","В четверг","В пятницу","В субботу","В воскресенье"][lesson.day-1]
    }
    func label(_ date: Date) -> String {
        if date >= id { return "Сейчас" }
        return offset == 0 ? "Дальше" : dayName
    }
    static func upcoming(_ lessons: [Lesson], at date: Date) -> [Slot] {
        let cal = Calendar.current
        var result = [Slot]()
        for offset in 0...7 {
            guard let day = cal.date(byAdding:.day,value:offset,to:cal.startOfDay(for:date)) else { continue }
            let weekday = (cal.component(.weekday,from:day)+5)%7+1
            let rows = lessons.filter { $0.day == weekday }.sorted { $0.start < $1.start }
            func time(_ m: Int) -> Date {
                cal.date(bySettingHour:m/60,minute:m%60,second:0,of:day) ?? day
            }
            for (i,l) in rows.enumerated() where time(l.end) > date {
                result.append(Slot(lesson:l,id:time(l.start),end:time(l.end),offset:offset,index:i,total:rows.count))
            }
        }
        return result
    }
}

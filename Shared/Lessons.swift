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

// Read only literal timetable rows. Never evaluate imported JavaScript.
extension Lesson {
    static func imported(_ data: Data) throws -> [Lesson] {
        if let rows = try? decode(data) { return rows }
        guard data.count < 1000000,
              let source = (try JSONSerialization.jsonObject(with:data) as? [String:Any])?["script"] as? String else {
            throw CocoaError(.fileReadCorruptFile)
        }
        func matches(_ pattern: String, _ input: String) throws -> [[String]] {
            let regex = try NSRegularExpression(pattern:pattern)
            let ns = input as NSString
            return regex.matches(in:input,range:NSRange(location:0,length:ns.length)).map { match in
                (1..<match.numberOfRanges).map { ns.substring(with:match.range(at:$0)) }
            }
        }
        func block(_ key: String) throws -> String {
            try matches(#"(?s)const\s+"# + key + #"\s*=\s*(.*?);"#,source).first?.first ?? ""
        }
        func times(_ key: String) throws -> [[String]] {
            try matches(#"\[\s*"(\d{1,2}):(\d\d)"\s*,\s*"(\d{1,2}):(\d\d)"\s*\]"#,block(key))
        }
        let week = try times("TIMES_WEEK")
        let weekend = try times("TIMES_SAT")
        let themes = try matches(#""([^"\n]+)"\s*:\s*\{\s*e:\s*"([^"]+)""#,block("THEMES"))
        var rows = [Lesson]()
        for day in try matches(#"(?ms)^\s*([1-6]):\s*\[(.*?)^\s*\],"#,block("SCHEDULE")) {
            let table = day[0] == "6" ? weekend : week
            for row in try matches(#"\[\s*([1-9])\s*,\s*"([^"]+)"\s*,\s*"([^"]*)"\s*\]"#,day[1]) {
                let index = (Int(row[0]) ?? 0)-1
                guard table.indices.contains(index) else { throw CocoaError(.fileReadCorruptFile) }
                let t = table[index].compactMap { Int($0) }
                guard t.count == 4 else { throw CocoaError(.fileReadCorruptFile) }
                let icon = themes.first { $0[0] == row[1] }?[1] ?? themes.first { row[1].hasPrefix($0[0]+" ") }?[1] ?? "📚"
                rows.append(Lesson(day:Int(day[0]) ?? 0,subject:row[1],room:row[2],icon:icon,start:t[0]*60+t[1],end:t[2]*60+t[3]))
            }
        }
        return try decode(JSONEncoder().encode(rows))
    }
}

// Compact text for the one-line watch-face complication. Full lesson titles
// remain available in the rectangular complication and the app.
extension Lesson {
    var compactSubject: String {
        switch subject {
        case "Информатика": return "Инф"
        case "Русский язык": return "Рус"
        case "Биология": return "Био"
        case "ПРМЗ": return "ПРМЗ"
        case "Разговоры": return "Разг"
        case "История": return "Ист"
        case "Английсикй": return "Анг"
        case "Английский": return "Анг"
        case "Английский язык": return "Анг"
        case "Литература": return "Лит"
        case "Изо": return "ИЗО"
        case "Математика": return "Мат"
        case "Горизонты": return "Гор"
        case "Физра": return "Физ"
        case "География": return "Гео"
        case "Мат.Логика": return "Лог"
        case "Труд": return "Труд"
        case "Музыка": return "Муз"
        default: return String(subject.prefix(3))
        }
    }
    var compactRoom: String {
        if room == "спортзал №1" { return "зал1" }
        return room.count <= 4 ? room : ""
    }
    var inlineTitle: String {
        let detail = compactRoom.isEmpty ? String(times.prefix(5)) : compactRoom
        return compactSubject + " " + detail
    }
}

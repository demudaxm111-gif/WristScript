import SwiftUI
import WidgetKit

struct LessonFace: View {
    let slot: Slot
    let now: Date
    var body: some View {
        VStack(alignment:.leading,spacing:1) {
            HStack(spacing:3) {
                Text(slot.label(now)).foregroundStyle(.yellow).widgetAccentable()
                Spacer(minLength:1)
                Text(slot.lesson.place)
            }.font(.system(size:12,weight:.medium))
            Text(slot.lesson.icon + " " + slot.lesson.subject)
                .font(.system(size:15,weight:.bold))
            Text(slot.lesson.times).font(.system(size:14,weight:.semibold,design:.rounded)).monospacedDigit()
        }.lineLimit(1).minimumScaleFactor(0.65)
    }
}
struct SchoolView: View {
    let rows: [Lesson]
    let now: Date
    var body: some View {
        let slots = Slot.upcoming(rows,at:now)
        if let s = slots.first {
            VStack(alignment:.leading,spacing:7) {
                LessonFace(slot:s,now:now)
                HStack(spacing:4) {
                    ForEach(0..<s.total,id:\.self) { i in
                        Capsule().fill(i == s.index ? Color.yellow : Color.white.opacity(i < s.index ? 0.8 : 0.25))
                            .frame(width:i == s.index ? 13 : 5,height:5)
                    }
                }
                if s.offset == 0 {
                    HStack(spacing:3) {
                        Text(now < s.id ? "До начала" : "До конца")
                        Text(now < s.id ? s.id : s.end,style:.timer).monospacedDigit()
                    }.foregroundStyle(.yellow).font(.caption2)
                }
            }.padding(9).frame(maxWidth:.infinity,alignment:.leading)
                .background(LinearGradient(colors:[Color(red:0.08,green:0.12,blue:0.19),Color(red:0.21,green:0.34,blue:0.49)],startPoint:.topLeading,endPoint:.bottomTrailing),in:RoundedRectangle(cornerRadius:15))
                .foregroundStyle(.white)
            VStack(alignment:.leading,spacing:6) {
                Text("ДАЛЬШЕ").font(.caption2.bold()).foregroundStyle(.secondary)
                ForEach(Array(slots.dropFirst().prefix(3))) { item in
                    VStack(alignment:.leading,spacing:2) {
                        if item.offset != s.offset { Text(item.dayName).foregroundStyle(.yellow).font(.caption2) }
                        Text(item.lesson.icon + " " + item.lesson.subject).font(.caption.bold())
                        Text(String(item.lesson.times.prefix(5)) + (item.lesson.room.isEmpty ? "" : " · " + item.lesson.place))
                            .foregroundStyle(.secondary).font(.caption2)
                    }
                }
            }.frame(maxWidth:.infinity,alignment:.leading).padding(6)
        }
    }
}

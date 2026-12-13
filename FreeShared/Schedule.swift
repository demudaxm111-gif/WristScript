import Foundation

enum BundledSchedule {
    static let lessons: [Lesson] = {
        guard let url = Bundle.main.url(forResource: "PersonalSchedule", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let rows = try? Lesson.decode(data) else { return [] }
        return rows
    }()
}

import SwiftUI
import UniformTypeIdentifiers
import WatchConnectivity
import WidgetKit

final class LinkSession: NSObject, ObservableObject, WCSessionDelegate {
    @Published var card = Card.load()
    @Published var status = ""
    private var pending: Data?
    override init() {
        super.init()
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }
    func session(_ session: WCSession, activationDidCompleteWith state: WCSessionActivationState, error: Error?) {
        DispatchQueue.main.async {
            guard state == .activated else {
                self.status = error?.localizedDescription ?? "Нет связи с часами"
                return
            }
            #if os(iOS)
            self.flush()
            #else
            self.receive(session.receivedApplicationContext)
            self.publishToWidget()
            #endif
        }
    }
    #if os(iOS)
    func sessionDidBecomeInactive(_ session: WCSession) {}
    func sessionDidDeactivate(_ session: WCSession) { session.activate() }
    func send() {
        card.sent = Date()
        pending = try? JSONEncoder().encode(card)
        if let data = pending { Card.save(data) }
        status = "Подключение…"
        flush()
    }
    func flush() {
        guard let data = pending, WCSession.isSupported(), WCSession.default.activationState == .activated else { return }
        guard WCSession.default.isWatchAppInstalled else {
            status = "Установи WristScript на часы и отправь ещё раз"
            return
        }
        do {
            try WCSession.default.updateApplicationContext(["card":data])
            pending = nil
            status = "В очереди на передачу. Открой WristScript на часах."
        } catch { status = error.localizedDescription }
    }
    #else
    func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String : Any]) {
        DispatchQueue.main.async { self.receive(applicationContext) }
    }
    func receive(_ context: [String:Any]) {
        guard let data = context["card"] as? Data,
              let next = try? JSONDecoder().decode(Card.self,from:data) else { return }
        // Do not overwrite a newer local card with an older queued context.
        if let saved = Card.decoded(UserDefaults.standard.data(forKey:"card")),
           saved.sent > next.sent {
            card = Card.load()
        } else {
            card = next
        }
        publishToWidget()
    }
    func publishToWidget() {
        guard let data = try? JSONEncoder().encode(card) else { return }
        let shared = Card.save(data)
        status = shared ? "" : "Нет доступа к виджету: проверь App Groups и подпись приложения часов и расширения."
        if shared {
            WidgetCenter.shared.reloadTimelines(ofKind:"WristScript")
        }
    }
    #endif
}

@main struct WristScriptApp: App {
    @StateObject private var link = LinkSession()
    @Environment(\.scenePhase) private var scenePhase
    var body: some Scene {
        WindowGroup {
            #if os(iOS)
            Editor(link:link)
            #else
            ScrollView {
                TimelineView(.everyMinute) { tick in
                    let c = link.card.resolved(tick.date)
                    VStack(spacing:8) {
                        if let lessons = c.lessons {
                            SchoolView(rows:lessons,now:tick.date)
                        } else {
                        Dial(c:c).frame(height:65)
                        Text(c.title).font(.headline)
                        Text(c.value).font(.title3.bold())
                        Text(c.note).font(.caption)
                        if !c.day {
                            Text(c.sent,style:.time).foregroundStyle(.secondary).font(.caption2)
                        }
                        }
                        if !link.status.isEmpty { Text(link.status) }
                        Text("Зажми циферблат → Изменить → Расширения → WristScript")
                            .font(.caption2).foregroundStyle(.secondary)
                    }.multilineTextAlignment(.center)
                }
            }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active { link.publishToWidget() }
            }
            .onAppear { link.publishToWidget() }
            #endif
        }
    }
}
#if os(iOS)
struct Editor: View {
    @ObservedObject var link: LinkSession
    @State private var importing = false
    var body: some View {
        NavigationStack {
            Form {
                Section("Уроки") {
                    Button("Импортировать расписание") { importing = true }
                    if let rows = link.card.lessons {
                        TimelineView(.everyMinute) { tick in
                            VStack { SchoolView(rows:rows,now:tick.date) }
                        }
                        Button("К обычной карточке") { link.card.lessons = nil }
                    }
                }
                if link.card.lessons == nil {
                Section("На циферблате") {
                    TimelineView(.everyMinute) { tick in
                        let c = link.card.resolved(tick.date)
                        HStack(spacing:20) {
                            Dial(c:c).frame(width:68,height:68)
                            Panel(c:c)
                        }.padding(.vertical,12)
                    }
                }.listRowBackground(Color.black)
                Section {
                    Picker("Источник",selection:$link.card.day) {
                        Text("Прогресс дня").tag(true)
                        Text("Свои данные").tag(false)
                    }.pickerStyle(.segmented)
                    if !link.card.day {
                        TextField("Заголовок",text:$link.card.title)
                        TextField("Значение",text:$link.card.value)
                        TextField("Подпись",text:$link.card.note)
                        Stepper("Шкала · \(link.card.percent)%",value:$link.card.percent,in:0...100)
                    }
                } footer: {
                    Text(link.card.day ? "Прогресс считается на часах." : "Для круга лучше 3–4 знака. Лимиты для заголовка, значения и подписи — 30, 18 и 48 знаков.")
                }
                }
                Section {
                    Button(action:link.send) {
                        Label("Отправить на часы",systemImage:"applewatch.radiowaves.left.and.right")
                            .frame(maxWidth:.infinity)
                    }.disabled(link.card.lessons == nil && !link.card.day && (link.card.value.isEmpty || link.card.value.count > 18 || link.card.title.count > 30 || link.card.note.count > 48))
                } footer: {
                    Text(link.status)
                }
                Section("Как добавить") {
                    Text("Открой WristScript на часах. Удерживай циферблат, нажми «Изменить», смахни до расширений и выбери WristScript в свободной ячейке.")
                }
            }.navigationTitle("WristScript").tint(.mint).preferredColorScheme(.dark)
        }.fileImporter(isPresented:$importing,allowedContentTypes:[.data]) { result in
            do {
                let url = try result.get()
                let access = url.startAccessingSecurityScopedResource()
                defer { if access { url.stopAccessingSecurityScopedResource() } }
                let rows = try Lesson.imported(Data(contentsOf:url))
                link.card = Card()
                link.card.lessons = rows
                link.status = "Уроков: \(rows.count). Нажми «Отправить на часы»."
            } catch { link.status = "Не удалось открыть расписание. Выбери .scriptable или JSON." }
        }.onOpenURL { url in
            if let next = Card(url:url) {
                link.card = next
                link.status = "Проверь данные и нажми «Отправить на часы»."
            } else { link.status = "В ссылке нет значения для виджета." }
        }
    }
}
#endif

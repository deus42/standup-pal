import Foundation
import Testing
@testable import StandUpPal

@MainActor
@Suite("Reminders all day, and the pet's chatter")
struct ChatTests {
    private func day(_ weekday: Int) throws -> Date {
        try #require(Clock.calendar.nextDate(after: Date(), matching: DateComponents(weekday: weekday), matchingPolicy: .nextTime))
    }

    private func at(_ day: Date, _ h: Int, _ m: Int = 0) -> Date { Clock.date(on: day, minute: h * 60 + m) }

    private func due(_ now: Date, _ r: RuntimeState, _ s: AppSettings = AppSettings(),
                     awaySince: Date? = nil, nextJoke: Date? = nil) -> ChatMoment? {
        PetChat.due(now: now, phase: DayRhythm.phase(at: now, settings: s), settings: s, runtime: r,
                    awaySince: awaySince, nextJoke: nextJoke)
    }

    @Test func alwaysOnRemindsAroundTheClockEveryDay() {
        var s = AppSettings()
        #expect(Scheduler.standupMinutes(s).count == 9 && !Scheduler.remindsOn(weekday: 7, s))
        s.remindAlways = true
        #expect(Scheduler.standupMinutes(s) == (0..<24).map { $0 * 60 + 55 })
        #expect(Scheduler.remindsOn(weekday: 7, s) && Scheduler.remindsOn(weekday: 1, s))
        #expect(Scheduler.eyeBreakMinutes(s).contains(2 * 60 + 30) && Scheduler.eyeBreakMinutes(s).contains(21 * 60 + 30))
        // The quiet lunch still holds.
        s.lunchEnabled = true
        #expect(!Scheduler.standupMinutes(s).contains(13 * 60 + 55) && Scheduler.standupMinutes(s).count == 23)
    }

    @Test func helloComesOncePerDayAndNeverAtNight() throws {
        let monday = try day(2)
        var r = RuntimeState()
        #expect(due(at(monday, 8, 30), r) == .hello)
        #expect(due(at(monday, 2), r) == nil)
        r.chatHelloAt = at(monday, 8, 30)
        #expect(due(at(monday, 10), r) == nil)
        #expect(due(at(Clock.addDays(1, to: monday), 8), r) == .hello)
        // It fits the time of day.
        let s = AppSettings()
        #expect(PetChat.lines(for: .hello, at: at(monday, 8), settings: s) == PetChat.helloMorning)
        #expect(PetChat.lines(for: .hello, at: at(monday, 13), settings: s) == PetChat.helloDay)
        #expect(PetChat.lines(for: .hello, at: at(monday, 18), settings: s) == PetChat.helloEvening)
    }

    @Test func goodbyeAfterAWorkdayAndHaveAGoodWeekendOnFriday() throws {
        let monday = try day(2), friday = try day(6)
        var r = RuntimeState()
        r.chatHelloAt = at(monday, 9, 10)
        #expect(due(at(monday, 18, 20), r) == .goodbye)
        #expect(due(at(monday, 19, 30), r) == nil)
        #expect(PetChat.lines(for: .goodbye, at: at(monday, 18), settings: AppSettings()) == PetChat.goodbye)
        #expect(PetChat.lines(for: .goodbye, at: at(friday, 18), settings: AppSettings()) == PetChat.weekend)
        r.chatGoodbyeDay = Clock.dayKey(monday)
        #expect(due(at(monday, 18, 30), r) == nil)
        // Just sat down after work: no goodbye.
        var late = RuntimeState()
        late.chatHelloAt = at(monday, 18, 10)
        #expect(due(at(monday, 18, 20), late) == nil)
    }

    @Test func lunchIsCalledOnceInItsWindow() throws {
        let monday = try day(2)
        var s = AppSettings()
        var r = RuntimeState()
        r.chatHelloAt = at(monday, 9)
        #expect(due(at(monday, 13, 10), r, s) == nil)
        s.lunchEnabled = true
        #expect(due(at(monday, 13, 10), r, s) == .lunch)
        #expect(due(at(monday, 13, 40), r, s) == nil)
        r.chatLunchDay = Clock.dayKey(monday)
        #expect(due(at(monday, 13, 10), r, s) == nil)
    }

    @Test func welcomeBackAfterALongBreakAndJokesOnTime() throws {
        let monday = try day(2)
        var r = RuntimeState()
        r.chatHelloAt = at(monday, 9)
        let now = at(monday, 11)
        #expect(due(now, r, awaySince: at(monday, 10, 20)) == .back)
        #expect(due(now, r, awaySince: at(monday, 10, 45)) == nil)
        #expect(due(now, r) == nil)
        #expect(due(now, r, nextJoke: at(monday, 10, 59)) == .joke)
        #expect(due(now, r, nextJoke: at(monday, 11, 30)) == nil)
        #expect(due(at(monday, 23), r, nextJoke: at(monday, 22)) == nil)
    }

    @Test func everyLineHasItsOwnKey() {
        let keys = PetChat.all.map(\.key)
        #expect(Set(keys).count == keys.count && keys.allSatisfy { $0.hasPrefix("chat-") })
        #expect(PetChat.all.allSatisfy { !$0.en.isEmpty && !$0.uk.isEmpty && !$0.ru.isEmpty })
    }

    @Test func oldDataDecodesAndTheVoiceStaysPerMac() throws {
        let s = try JSONDecoder().decode(AppSettings.self, from: Data(#"{"dailyGoal":7}"#.utf8))
        #expect(!s.remindAlways && s.petChats && s.petChatsAloud)
        let r = try JSONDecoder().decode(RuntimeState.self, from: Data(#"{"dayKey":"2026-11-05"}"#.utf8))
        #expect(r.chatHelloAt == nil && r.chatLunchDay.isEmpty && r.chatGoodbyeDay.isEmpty)
        var shared = AppSettings()
        shared.petChatsAloud = false
        shared.remindAlways = true
        let adopted = shared.keepingLocalChoices(of: AppSettings())
        #expect(adopted.petChatsAloud && adopted.remindAlways)
    }
}

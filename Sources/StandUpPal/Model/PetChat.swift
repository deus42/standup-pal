import Foundation

/// Moments the pet speaks up on its own: hello when you first sit down, welcome back after
/// a long break, lunch, goodbye after work, and now and then a joke.
enum ChatMoment: String, CaseIterable {
    case hello, back, lunch, goodbye, joke
}

/// One thing the pet can say. Lines are fixed (no names or times) because the Ukrainian
/// ones play as pre-rendered clips named after `key` (`scripts/render-voice.py`).
struct ChatLine: Equatable {
    let key: String
    let en: String
    let uk: String
    let ru: String

    func text(in lang: Lang = L10n.lang) -> String { tr(en, uk, ru, in: lang) }
}

enum PetChat {
    /// Back counts after this long away, with the screen asleep or locked in between.
    static let longBreak: TimeInterval = 30 * 60
    /// Roughly this long between jokes, and after anything else the pet said.
    static let jokeGap: ClosedRange<TimeInterval> = 100 * 60...140 * 60
    /// Never two lines closer than this.
    static let minGap: TimeInterval = 3 * 60
    static let lunchWindowMinutes = 30
    static let goodbyeWindowMinutes = 60

    /// The moment due now, if any. The caller has checked that you're at the Mac.
    /// `awaySince` is when you were last seen, when the screen rested since then.
    static func due(now: Date, phase: DayPhase, settings s: AppSettings, runtime r: RuntimeState,
                    awaySince: Date?, nextJoke: Date?) -> ChatMoment? {
        guard phase != .night else { return nil }
        let day = Clock.dayKey(now)
        let m = Clock.minuteOfDay(now)
        let workday = s.workDays.contains(Clock.weekday(now))
        guard let hello = r.chatHelloAt, Clock.dayKey(hello) == day else { return .hello }
        // Goodbye only after a day you were here for.
        if workday, r.chatGoodbyeDay != day, Clock.minuteOfDay(hello) < s.workEndMinute,
           m >= s.workEndMinute, m < s.workEndMinute + goodbyeWindowMinutes {
            return .goodbye
        }
        if s.lunchEnabled, Scheduler.remindsOn(weekday: Clock.weekday(now), s), r.chatLunchDay != day,
           m >= s.lunchStartMinute, m < s.lunchStartMinute + lunchWindowMinutes {
            return .lunch
        }
        if let awaySince, now.timeIntervalSince(awaySince) >= longBreak { return .back }
        if let nextJoke, now >= nextJoke { return .joke }
        return nil
    }

    static func lines(for moment: ChatMoment, at now: Date, settings s: AppSettings) -> [ChatLine] {
        switch moment {
        case .hello:
            let m = Clock.minuteOfDay(now)
            return m < 12 * 60 ? helloMorning : m < 17 * 60 ? helloDay : helloEvening
        case .back: return back
        case .lunch: return lunch
        case .goodbye:
            // Before a day off it's the weekend.
            return s.workDays.contains(Clock.weekday(Clock.addDays(1, to: now))) ? goodbye : weekend
        case .joke: return jokes
        }
    }

    static var all: [ChatLine] {
        helloMorning + helloDay + helloEvening + back + lunch + goodbye + weekend + jokes
    }

    // MARK: Lines
    // Ukrainian and Russian avoid gendered verb forms and adjectives for the pet and you.

    static let helloMorning = [
        ChatLine(key: "chat-morning-1", en: "Good morning! ☀️ Let's make it a good day.",
                 uk: "Доброго ранку! ☀️ Хай день буде добрим.", ru: "Доброе утро! ☀️ Пусть день будет добрым."),
        ChatLine(key: "chat-morning-2", en: "Morning! Coffee first, then we conquer the world. ☕",
                 uk: "Доброго ранку! Спершу кава, а потім підкоримо світ. ☕",
                 ru: "Доброе утро! Сначала кофе, а потом покорим мир. ☕"),
        ChatLine(key: "chat-morning-3", en: "Hi, hi! I've been waiting for you. 🌅",
                 uk: "Привіт-привіт! Я вже на тебе чекаю. 🌅", ru: "Привет-привет! Я уже тебя жду. 🌅"),
        ChatLine(key: "chat-morning-4", en: "Good morning! Stretch like a cat before you sit down. 🐈",
                 uk: "Доброго ранку! Потягнися, як кіт, перш ніж сідати. 🐈",
                 ru: "Доброе утро! Потянись, как кот, прежде чем садиться. 🐈"),
    ]

    static let helloDay = [
        ChatLine(key: "chat-day-1", en: "Hi! So good to see you. 👋",
                 uk: "Привіт! Як добре, що ти тут. 👋", ru: "Привет! Как хорошо, что ты тут. 👋"),
        ChatLine(key: "chat-day-2", en: "Good afternoon! Let's make the rest of the day count. ✨",
                 uk: "Доброго дня! Зробімо решту дня класною. ✨", ru: "Добрый день! Сделаем остаток дня классным. ✨"),
    ]

    static let helloEvening = [
        ChatLine(key: "chat-evening-1", en: "Good evening! 🌙 Just don't stay up too late, okay?",
                 uk: "Добрий вечір! 🌙 Тільки не засиджуйся допізна, добре?",
                 ru: "Добрый вечер! 🌙 Только не засиживайся допоздна, хорошо?"),
        ChatLine(key: "chat-evening-2", en: "Evening! Switching to cosy mode. 🧸",
                 uk: "Добрий вечір! Вмикаю затишний режим. 🧸", ru: "Добрый вечер! Включаю уютный режим. 🧸"),
    ]

    static let back = [
        ChatLine(key: "chat-back-1", en: "Welcome back! I kept an eye on your chair. 🪑",
                 uk: "З поверненням! Твій стілець під наглядом. 🪑", ru: "С возвращением! Твой стул под присмотром. 🪑"),
        ChatLine(key: "chat-back-2", en: "There you are! It was boring without you. 💚",
                 uk: "Ось і ти! Без тебе було нудно. 💚", ru: "Вот и ты! Без тебя было скучно. 💚"),
        ChatLine(key: "chat-back-3", en: "Back already? Nice break! 🙌",
                 uk: "Уже тут? Класна перерва! 🙌", ru: "Уже здесь? Классный перерыв! 🙌"),
        ChatLine(key: "chat-back-4", en: "Welcome back! Shall we carry on? 🚀",
                 uk: "З поверненням! Продовжуємо? 🚀", ru: "С возвращением! Продолжаем? 🚀"),
    ]

    static let lunch = [
        ChatLine(key: "chat-lunch-1", en: "Lunch time! Enjoy your meal. 🍲",
                 uk: "Час обідати! Смачного. 🍲", ru: "Время обеда! Приятного аппетита. 🍲"),
        ChatLine(key: "chat-lunch-2", en: "Step away from the screen and eat something tasty. 🥗",
                 uk: "Відійди від екрана й з'їж щось смачненьке. 🥗",
                 ru: "Отойди от экрана и съешь что-нибудь вкусненькое. 🥗"),
        ChatLine(key: "chat-lunch-3", en: "Lunch break! Even pets need snacks. 🍪",
                 uk: "Обідня перерва! Навіть улюбленцям потрібні смаколики. 🍪",
                 ru: "Обеденный перерыв! Даже питомцам нужны вкусняшки. 🍪"),
    ]

    static let goodbye = [
        ChatLine(key: "chat-bye-1", en: "That's a wrap! See you tomorrow. 👋",
                 uk: "На сьогодні все! До завтра. 👋", ru: "На сегодня всё! До завтра. 👋"),
        ChatLine(key: "chat-bye-2", en: "Work's done. Time to rest! 🏠",
                 uk: "Робочий день скінчився. Час відпочивати! 🏠", ru: "Рабочий день окончен. Пора отдыхать! 🏠"),
        ChatLine(key: "chat-bye-3", en: "Put work aside and go do something nice. 🌇",
                 uk: "Відклади справи й займися чимось приємним. 🌇", ru: "Отложи дела и займись чем-нибудь приятным. 🌇"),
        ChatLine(key: "chat-bye-4", en: "Great work today. Bye-bye! 💚",
                 uk: "Сьогодні була класна робота. Бувай! 💚", ru: "Сегодня была классная работа. Пока! 💚"),
    ]

    static let weekend = [
        ChatLine(key: "chat-weekend-1", en: "Have a great weekend! 🎉", uk: "Гарних вихідних! 🎉", ru: "Хороших выходных! 🎉"),
        ChatLine(key: "chat-weekend-2", en: "Weekend mode on. See you soon! 🏖️",
                 uk: "Режим вихідних увімкнено. До зустрічі! 🏖️", ru: "Режим выходных включён. До встречи! 🏖️"),
    ]

    static let jokes = [
        ChatLine(key: "chat-joke-1", en: "Fun fact: your chair will miss you less than you think. 🪑",
                 uk: "Цікавий факт: стілець сумуватиме за тобою менше, ніж здається. 🪑",
                 ru: "Интересный факт: стул будет скучать по тебе меньше, чем кажется. 🪑"),
        ChatLine(key: "chat-joke-2", en: "A sip of water? Not for me, I'm made of pixels. 💧",
                 uk: "Може, ковток води? Мені не можна, я з пікселів. 💧",
                 ru: "Может, глоток воды? Мне нельзя, я из пикселей. 💧"),
        ChatLine(key: "chat-joke-3", en: "Shoulders up by your ears? Drop them. Ahh, better. 😌",
                 uk: "Плечі біля вух? Опусти їх. О, так краще. 😌", ru: "Плечи у ушей? Опусти их. О, так лучше. 😌"),
        ChatLine(key: "chat-joke-4", en: "Blink! Your eyes asked me to pass that on. 👁️",
                 uk: "Кліпни! Очі попросили тобі це передати. 👁️", ru: "Моргни! Глаза попросили тебе это передать. 👁️"),
        ChatLine(key: "chat-joke-5", en: "While you type, I do squats. We make a great team. 💪",
                 uk: "Поки ти друкуєш, я роблю присідання. Ми чудова команда. 💪",
                 ru: "Пока ты печатаешь, я делаю приседания. Мы отличная команда. 💪"),
        ChatLine(key: "chat-joke-6", en: "Deep breath in… and out. Free upgrade installed. ✨",
                 uk: "Глибокий вдих… і видих. Безкоштовне оновлення встановлено. ✨",
                 ru: "Глубокий вдох… и выдох. Бесплатное обновление установлено. ✨"),
        ChatLine(key: "chat-joke-7", en: "Posture check! Less croissant, more baguette. 🥖",
                 uk: "Перевірка постави! Менше круасана, більше багета. 🥖",
                 ru: "Проверка осанки! Меньше круассана, больше багета. 🥖"),
        ChatLine(key: "chat-joke-8", en: "If you need me, I'll be stretching. As always.",
                 uk: "Якщо що, я тут, розтягуюсь. Як завжди.", ru: "Если что, я тут, тянусь. Как всегда."),
        ChatLine(key: "chat-joke-9", en: "Your to-do list called. It says: break first. 📋",
                 uk: "Дзвонив твій список справ. Каже: спершу перерва. 📋",
                 ru: "Звонил твой список дел. Говорит: сначала перерыв. 📋"),
        ChatLine(key: "chat-joke-10", en: "Tiny reminder: you're doing great. That's all. 💚",
                 uk: "Маленьке нагадування: у тебе все виходить. От і все. 💚",
                 ru: "Маленькое напоминание: у тебя всё получается. Вот и всё. 💚"),
        ChatLine(key: "chat-joke-11", en: "Look out the window for a moment. The world is still there. 🌳",
                 uk: "Глянь у вікно. Світ досі на місці. 🌳", ru: "Глянь в окно. Мир всё ещё на месте. 🌳"),
        ChatLine(key: "chat-joke-12", en: "My legs are tiny, but my dreams of a walk are huge. 🚶",
                 uk: "Лапки в мене маленькі, а мрії про прогулянку великі. 🚶",
                 ru: "Лапки у меня маленькие, а мечты о прогулке большие. 🚶"),
        ChatLine(key: "chat-joke-13", en: "Wiggle your toes. Nobody will know. 🦶",
                 uk: "Поворуши пальцями ніг. Ніхто не дізнається. 🦶", ru: "Пошевели пальцами ног. Никто не узнает. 🦶"),
    ]
}

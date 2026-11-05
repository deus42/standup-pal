import SwiftUI

/// Small healthy habits around the stand-ups: eye breaks, the weekly card, the pet's
/// day (outfits and bedtime) and its chatter.
struct HabitsSettings: View {
    @EnvironmentObject var store: AppStore
    let actions: AppActions

    var body: some View {
        HStack(alignment: .top, spacing: 18) {
            VStack(spacing: 16) {
                SettingsGroup(title: tr("Eye breaks", "Перерви для очей", "Перерывы для глаз"),
                              footer: tr("The 20-20-20 rule: regularly look about 6 metres away for 20 seconds. A small card counts down, without sound, and never during a call.",
                                         "Правило 20-20-20: регулярно дивись приблизно на 6 метрів удалину 20 секунд. Маленька картка рахує час, без звуку і ніколи під час дзвінка.",
                                         "Правило 20-20-20: регулярно смотри примерно на 6 метров вдаль 20 секунд. Маленькая карточка считает время, без звука и никогда во время звонка.")) {
                    SettingsToggle(title: tr("Remind me to rest my eyes", "Нагадувати дати очам відпочити", "Напоминать дать глазам отдохнуть"),
                                   isOn: $store.settings.eyeBreaksEnabled)
                    SettingsRow(title: tr("How often", "Як часто", "Как часто")) {
                        Picker("", selection: $store.settings.eyeBreakMinutes) {
                            ForEach([20, 30, 45, 60], id: \.self) { Text(Clock.everyLabel($0)).tag($0) }
                        }
                        .labelsHidden()
                        .fixedSize()
                    }
                    .disabled(!store.settings.eyeBreaksEnabled)
                    SettingsRow(title: tr("Today", "Сьогодні", "Сегодня"), divider: false) {
                        HStack(spacing: 10) {
                            Text("\(store.today.eyeBreaks) 👀").monospacedDigit().foregroundStyle(.secondary)
                            Button(tr("Try now", "Спробувати", "Попробовать")) { actions.previewEyeBreak() }
                                .buttonStyle(PillButtonStyle(compact: true))
                                .fixedSize()
                        }
                    }
                }
                SettingsGroup(title: tr("Weekly summary", "Підсумок тижня", "Итог недели"),
                              footer: tr("A card with your week, ready to save or post. It opens on Friday after work.",
                                         "Картка з твоїм тижнем, яку можна зберегти чи запостити. Відкривається в п'ятницю після роботи.",
                                         "Карточка с твоей неделей, которую можно сохранить или запостить. Открывается в пятницу после работы.")) {
                    SettingsToggle(title: tr("Show it every Friday", "Показувати щоп'ятниці", "Показывать каждую пятницу"),
                                   isOn: $store.settings.weeklySummary)
                    SettingsRow(title: tr("This week so far", "Цей тиждень", "Эта неделя"), divider: false) {
                        Button(tr("Open the card", "Відкрити картку", "Открыть карточку")) { actions.showWeekly() }
                            .buttonStyle(PillButtonStyle(compact: true))
                            .fixedSize()
                    }
                }
            }
            VStack(spacing: 16) {
                SettingsGroup(title: tr("Pet's day", "День улюбленця", "День питомца"),
                              footer: tr("At bedtime the pet shuts its laptop and goes to bed, and while you're still at the Mac it asks you to log off, every half hour.",
                                         "О відбої улюбленець закриває ноутбук і йде спати, а поки ти за компом, щопівгодини проситиме відключатися.",
                                         "В отбой питомец закрывает ноутбук и идёт спать, а пока ты за компом, каждые полчаса будет просить отключаться.")) {
                    SettingsToggle(title: tr("Dress for the time of day", "Одяг за часом доби", "Одежда по времени суток"),
                                   subtitle: tr("A tie at work, pyjamas and coffee at home", "Краватка на роботі, піжама й кава вдома",
                                                "Галстук на работе, пижама и кофе дома"),
                                   isOn: $store.settings.dayOutfits)
                    SettingsRow(title: tr("Bedtime", "Відбій", "Отбой")) {
                        Picker("", selection: $store.settings.bedtimeMinute) {
                            ForEach(bedtimeChoices, id: \.self) { Text(Clock.time(minute: $0)).tag($0) }
                        }
                        .labelsHidden()
                        .fixedSize()
                    }
                    SettingsRow(title: tr("Send me to bed too", "Відправляти спати й мене", "Отправлять спать и меня"), divider: false) {
                        HStack(spacing: 10) {
                            Button(tr("Show", "Показати", "Показать")) { actions.previewBedtime() }
                                .buttonStyle(PillButtonStyle(compact: true))
                                .fixedSize()
                            Toggle("", isOn: $store.settings.bedtimeNudge)
                                .labelsHidden()
                                .toggleStyle(.switch)
                                .controlSize(.small)
                        }
                    }
                }
                SettingsGroup(title: tr("Chatter", "Балачки", "Болтовня"),
                              footer: tr("Hello when you sit down, welcome back after a break, lunch, goodbye after work and the odd joke. In a bubble over the Dock pet or a small card, never during a call.",
                                         "Привітання, коли сідаєш за Mac, «з поверненням» після перерви, обід, прощання після роботи й часом жарт. У бульбашці над улюбленцем на Dock або на маленькій картці, ніколи під час дзвінка.",
                                         "Приветствие, когда садишься за Mac, «с возвращением» после перерыва, обед, прощание после работы и иногда шутка. В пузыре над питомцем на Dock или на маленькой карточке, никогда во время звонка.")) {
                    SettingsToggle(title: tr("Let the pet talk", "Хай улюбленець балакає", "Пусть питомец болтает"),
                                   isOn: $store.settings.petChats)
                    SettingsRow(title: tr("Out loud (this Mac only)", "Вголос (лише на цьому Mac)", "Вслух (только на этом Mac)"),
                                divider: false) {
                        HStack(spacing: 10) {
                            Button(tr("Try", "Спробувати", "Попробовать")) { actions.previewChat() }
                                .buttonStyle(PillButtonStyle(compact: true))
                                .fixedSize()
                            Toggle("", isOn: $store.settings.petChatsAloud)
                                .labelsHidden()
                                .toggleStyle(.switch)
                                .controlSize(.small)
                        }
                    }
                    .disabled(!store.settings.petChats)
                }
            }
        }
    }

    private var bedtimeChoices: [Int] {
        let current = store.settings.bedtimeMinute
        return DayRhythm.bedtimeChoices.contains(current) ? DayRhythm.bedtimeChoices : (DayRhythm.bedtimeChoices + [current]).sorted()
    }
}

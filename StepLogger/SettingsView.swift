import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @ObservedObject private var notifier = NotificationManager.shared

    @AppStorage(NotifyKeys.reminderEnabled) private var reminderEnabled = false
    @AppStorage(NotifyKeys.reminderHour) private var hour = 21
    @AppStorage(NotifyKeys.reminderMinute) private var minute = 0
    @AppStorage(NotifyKeys.reminderSteps) private var reminderSteps = 3_000
    @AppStorage(NotifyKeys.newsOptIn) private var newsOptIn = false

    private var time: Binding<Date> {
        Binding {
            Calendar.current.date(bySettingHour: hour, minute: minute, second: 0, of: .now) ?? .now
        } set: { date in
            let c = Calendar.current.dateComponents([.hour, .minute], from: date)
            hour = c.hour ?? 21
            minute = c.minute ?? 0
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                if notifier.authStatus == .denied {
                    Section {
                        Label("通知已被關閉", systemImage: "bell.slash")
                            .foregroundStyle(.orange)
                        Button("前往「設定」開啟通知") {
                            if let url = URL(string: UIApplication.openNotificationSettingsURLString) { openURL(url) }
                        }
                    }
                }

                Section {
                    Toggle("每日補登提醒", isOn: $reminderEnabled)
                    if reminderEnabled {
                        DatePicker("提醒時間", selection: time, displayedComponents: .hourAndMinute)
                        Picker("常用步數", selection: $reminderSteps) {
                            ForEach(AddEntryView.stepPresets, id: \.self) { Text("\($0.formatted()) 步").tag($0) }
                        }
                    }
                } header: {
                    Text("提醒")
                } footer: {
                    Text("時間到會通知你「今天有沒有沒帶手機去運動？」。只有你按下通知上的「補登」才會寫入，按「今天沒有」或不理它就什麼都不會發生。")
                }

                Section {
                    Toggle("接收最新消息與活動通知", isOn: $newsOptIn)
                } header: {
                    Text("最新消息")
                } footer: {
                    Text("開啟後，作者偶爾會推送新功能、活動等消息。隨時可以在這裡關閉。版本更新等重要通知不受這個開關影響。")
                }
            }
            .navigationTitle("設定")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { Button("完成") { dismiss() } }
            }
            .task { await notifier.refreshStatus() }
            .onChange(of: reminderEnabled) { _, on in
                Task {
                    if on, notifier.authStatus != .authorized {
                        if !(await notifier.requestPermission()) { reminderEnabled = false }
                    }
                    notifier.rescheduleReminder()
                }
            }
            .onChange(of: hour) { _, _ in notifier.rescheduleReminder() }
            .onChange(of: minute) { _, _ in notifier.rescheduleReminder() }
            .onChange(of: reminderSteps) { _, _ in notifier.rescheduleReminder() }
            .onChange(of: newsOptIn) { _, on in
                Task {
                    if on, notifier.authStatus != .authorized {
                        if !(await notifier.requestPermission()) { newsOptIn = false }
                    }
                    PushService.syncTopics()
                }
            }
        }
    }
}

#Preview {
    SettingsView()
}

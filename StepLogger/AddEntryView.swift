import SwiftUI

struct AddEntryView: View {
    @EnvironmentObject private var health: HealthKitManager

    static let stepPresets = [100, 500, 1_000, 3_000, 10_000]
    /// 一般步行大約每分鐘 100 步，用來自動估算時間
    static let estimatedStepsPerMinute = 100
    static let maxMinutes = 600

    @Environment(\.scenePhase) private var scenePhase
    @State private var stepsText = ""
    @State private var customSteps = false
    @State private var minutes = 1
    @State private var autoDuration = true
    @State private var showDurationEditor = false
    @State private var isSaving = false

    @ObservedObject private var notifier = NotificationManager.shared
    @State private var showSettings = false
    @State private var showHistory = false
    @State private var showAbout = false
    @State private var showAlert = false
    @State private var alertTitle = ""
    @State private var alertMessage = ""

    @FocusState private var focus: Field?
    private enum Field { case steps }

    private var steps: Int? {
        guard let value = Int(stepsText.filter(\.isNumber)), value > 0 else { return nil }
        return value
    }

    private var duration: Int? { steps == nil ? nil : minutes }

    /// 依步數估算走了幾分鐘
    static func estimatedMinutes(for steps: Int) -> Int {
        let m = Int((Double(steps) / Double(estimatedStepsPerMinute)).rounded(.up))
        return min(max(m, 1), maxMinutes)
    }

    private func setMinutes(_ value: Int) {
        minutes = min(max(value, 1), Self.maxMinutes)
        autoDuration = false
    }

    private var durationText: String {
        minutes >= 60 ? "\(minutes / 60) 小時\(minutes % 60 == 0 ? "" : " \(minutes % 60) 分鐘")" : "\(minutes) 分鐘"
    }

    /// 步數相對時長過多時的提示
    private var paceHint: String? {
        guard let steps, let duration else { return nil }
        guard steps > duration * HealthKitManager.maxStepsPerMinute else { return nil }
        let needed = Int((Double(steps) / Double(HealthKitManager.maxStepsPerMinute)).rounded(.up))
        return "\(steps.formatted()) 步至少需要走 \(needed) 分鐘，請把時間調長一點。"
    }

    private var canSave: Bool {
        health.canWrite && steps != nil && duration != nil && paceHint == nil && !isSaving
    }

    var body: some View {
        NavigationStack {
            Form {
                // 今天總步數
                Section {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("今天總步數")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Text(health.todayTotal.map { $0.formatted() } ?? "—")
                            .font(.system(size: 46, weight: .heavy, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(
                                LinearGradient(colors: [.pink, .orange], startPoint: .leading, endPoint: .trailing)
                            )
                            .contentTransition(.numericText())
                            .animation(.snappy, value: health.todayTotal)
                        Text("包含 iPhone、Apple Watch 與補登的所有步數，下拉可重新整理")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                }

                if !health.canWrite {
                    Section { AuthorizationBanner() }
                }

                // 步數
                Section {
                    chipGrid {
                        ForEach(Self.stepPresets, id: \.self) { value in
                            chip(value.formatted(), selected: !customSteps && steps == value) {
                                customSteps = false
                                stepsText = String(value)
                                focus = nil
                            }
                        }
                        chip("自訂", selected: customSteps) {
                            customSteps = true
                            stepsText = ""
                            focus = .steps
                        }
                    }
                    if customSteps {
                        TextField("輸入步數", text: $stepsText)
                            .keyboardType(.numberPad)
                            .focused($focus, equals: .steps)
                            .font(.title2.monospacedDigit())
                    }
                } header: {
                    Text("步數")
                } footer: {
                    if steps != nil {
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text("將記錄為剛剛 \(durationText)內走完\(autoDuration ? "（自動估算）" : "")")
                            Button(showDurationEditor ? "收起" : "調整") {
                                withAnimation { showDurationEditor.toggle() }
                            }
                            .font(.footnote.bold())
                        }
                    } else {
                        Text("請只補登實際走過、但裝置沒有記錄到的步數。")
                    }
                }

                if showDurationEditor, steps != nil {
                    Section {
                        Stepper {
                            Text(durationText).font(.title3.bold().monospacedDigit())
                        } onIncrement: {
                            setMinutes(minutes + (minutes < 10 ? 1 : 5))
                        } onDecrement: {
                            setMinutes(minutes - (minutes <= 10 ? 1 : 5))
                        }
                        if !autoDuration, let steps {
                            Button("改回自動估算（約 \(Self.estimatedMinutes(for: steps)) 分鐘）") {
                                autoDuration = true
                                minutes = Self.estimatedMinutes(for: steps)
                            }
                            .font(.subheadline)
                        }
                    } header: {
                        Text("走了多久")
                    } footer: {
                        if let paceHint { Text(paceHint).foregroundStyle(.orange) }
                    }
                }

                Section {
                    Button(action: save) {
                        HStack {
                            Spacer()
                            if isSaving { ProgressView() } else { Text("寫入「健康」").bold() }
                            Spacer()
                        }
                    }
                    .disabled(!canSave)
                }

                // 意見回饋與評分固定在畫面底部（SupportBar），這裡只放打賞
                if TipConfig.enabled { SupportSection() }
            }
            .navigationTitle("補登步數")
            .scrollDismissesKeyboard(.interactively)
            .refreshable { await health.reload() }
            .onChange(of: steps) { _, newSteps in
                if autoDuration, let newSteps {
                    minutes = Self.estimatedMinutes(for: newSteps)
                }
            }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active { Task { await health.reload() } }
            }
            .toolbar {
                ToolbarItemGroup(placement: .topBarLeading) {
                    Button { showAbout = true } label: { Image(systemName: "info.circle") }
                        .accessibilityLabel("關於")
                    Button { showSettings = true } label: { Image(systemName: "bell") }
                        .accessibilityLabel("提醒與通知設定")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showHistory = true } label: { Image(systemName: "list.bullet") }
                        .accessibilityLabel("補登紀錄")
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("完成") { focus = nil }
                }
            }
            .sheet(isPresented: $showHistory) { HistoryView().environmentObject(health) }
            .sheet(isPresented: $showAbout) { AboutView() }
            .sheet(isPresented: $showSettings) { SettingsView() }
            .onAppear(perform: consumeNotificationActions)
            .onAppear {
                guard let screen = DemoMode.screen else { return }
                preselect(3_000)
                if screen == "settings" {
                    UserDefaults.standard.set(true, forKey: NotifyKeys.reminderEnabled)
                }
                Task { @MainActor in
                    try? await Task.sleep(for: .seconds(1.5))   // 等主畫面出現後再開啟 sheet
                    if screen == "history" { showHistory = true }
                    if screen == "settings" { showSettings = true }
                }
            }
            .onChange(of: notifier.pendingQuickLog) { _, _ in consumeNotificationActions() }
            .onChange(of: notifier.pendingPreselect) { _, _ in consumeNotificationActions() }
            .alert(alertTitle, isPresented: $showAlert) {
                Button("好", role: .cancel) {}
            } message: {
                Text(alertMessage)
            }
        }
    }

    // MARK: - 元件

    private func chipGrid<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 80), spacing: 8)], spacing: 8, content: content)
            .padding(.vertical, 4)
    }

    private func chip(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.bold().monospacedDigit())
                .frame(maxWidth: .infinity, minHeight: 36)
        }
        .buttonStyle(.bordered)
        .tint(selected ? .pink : .gray)
    }

    // MARK: - 通知按鈕

    private func preselect(_ value: Int) {
        customSteps = !Self.stepPresets.contains(value)
        stepsText = String(value)
        autoDuration = true
        minutes = Self.estimatedMinutes(for: value)
    }

    private func consumeNotificationActions() {
        if let value = notifier.pendingPreselect {
            notifier.pendingPreselect = nil
            preselect(value)
        }
        if let value = notifier.pendingQuickLog {
            notifier.pendingQuickLog = nil
            preselect(value)
            save()   // 使用者已在通知上按「補登」確認
        }
    }

    // MARK: - 寫入

    private func save() {
        guard let steps, let duration else { return }
        focus = nil
        isSaving = true
        let end = Date.now
        let start = end.addingTimeInterval(-Double(duration) * 60)
        Task {
            defer { isSaving = false }
            do {
                try await health.addEntry(steps: steps, start: start, end: end)
                alertTitle = "已寫入"
                alertMessage = "已將 \(steps.formatted()) 步（\(duration) 分鐘）寫入「健康」。"
            } catch {
                alertTitle = "無法寫入"
                alertMessage = error.localizedDescription
            }
            showAlert = true
        }
    }
}

#Preview {
    AddEntryView().environmentObject(HealthKitManager())
}

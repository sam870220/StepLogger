import SwiftUI

struct AddEntryView: View {
    @EnvironmentObject private var health: HealthKitManager

    static let stepPresets = [100, 500, 1_000, 3_000, 10_000]
    static let durationPresets = [15, 30, 60]

    @State private var stepsText = ""
    @State private var customSteps = false
    @State private var minutes = 30
    @State private var customMinutesText = ""
    @State private var customDuration = false
    @State private var isSaving = false

    @State private var showHistory = false
    @State private var showAbout = false
    @State private var showAlert = false
    @State private var alertTitle = ""
    @State private var alertMessage = ""

    @FocusState private var focus: Field?
    private enum Field { case steps, minutes }

    private var steps: Int? {
        guard let value = Int(stepsText.filter(\.isNumber)), value > 0 else { return nil }
        return value
    }

    private var duration: Int? {
        if customDuration {
            guard let value = Int(customMinutesText.filter(\.isNumber)), value > 0 else { return nil }
            return min(value, 600)
        }
        return minutes
    }

    /// 步數相對時長過多時的提示
    private var paceHint: String? {
        guard let steps, let duration else { return nil }
        guard steps > duration * HealthKitManager.maxStepsPerMinute else { return nil }
        let needed = Int((Double(steps) / Double(HealthKitManager.maxStepsPerMinute)).rounded(.up))
        return "\(steps.formatted()) 步至少需要走 \(needed) 分鐘，請選擇較長的時間。"
    }

    private var canSave: Bool {
        health.canWrite && steps != nil && duration != nil && paceHint == nil && !isSaving
    }

    var body: some View {
        NavigationStack {
            Form {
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
                }

                // 走了多久（結束時間為現在）
                Section {
                    chipGrid {
                        ForEach(Self.durationPresets, id: \.self) { value in
                            chip("\(value) 分", selected: !customDuration && minutes == value) {
                                customDuration = false
                                minutes = value
                                focus = nil
                            }
                        }
                        chip("自訂", selected: customDuration) {
                            customDuration = true
                            customMinutesText = ""
                            focus = .minutes
                        }
                    }
                    if customDuration {
                        TextField("輸入分鐘數（最多 600）", text: $customMinutesText)
                            .keyboardType(.numberPad)
                            .focused($focus, equals: .minutes)
                            .font(.title3.monospacedDigit())
                    }
                } header: {
                    Text("走了多久")
                } footer: {
                    if let paceHint {
                        Text(paceHint).foregroundStyle(.orange)
                    } else {
                        Text("以「剛剛走完」計算。請只補登實際走過、但裝置沒有記錄到的步數。")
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

                SupportSection()
            }
            .navigationTitle("補登步數")
            .scrollDismissesKeyboard(.interactively)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { showAbout = true } label: { Image(systemName: "info.circle") }
                        .accessibilityLabel("關於")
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

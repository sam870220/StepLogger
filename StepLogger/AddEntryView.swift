import SwiftUI

struct AddEntryView: View {
    @EnvironmentObject private var health: HealthKitManager

    @State private var stepsText = ""
    @State private var start = Calendar.current.date(byAdding: .minute, value: -30, to: .now) ?? .now
    @State private var end = Date.now
    @State private var activity: ActivityKind = .treadmill
    @State private var note = ""
    @State private var isSaving = false

    @State private var showAlert = false
    @State private var alertTitle = ""
    @State private var alertMessage = ""
    @FocusState private var focused: Bool

    private var steps: Int? { Int(stepsText.filter(\.isNumber)) }

    private var earliest: Date {
        Calendar.current.date(byAdding: .day, value: -HealthKitManager.maxDaysBack, to: .now) ?? .now
    }

    static let presets = [100, 500, 1_000, 3_000, 10_000]

    private var isCustom: Bool {
        guard let steps else { return focused }
        return !Self.presets.contains(steps)
    }

    /// 步數相對時長過多時，提示至少需要多少分鐘
    private var paceHint: String? {
        guard let steps else { return nil }
        let minutes = max(1, Int((end.timeIntervalSince(start) / 60).rounded(.up)))
        guard steps > minutes * HealthKitManager.maxStepsPerMinute else { return nil }
        let needed = Int((Double(steps) / Double(HealthKitManager.maxStepsPerMinute)).rounded(.up))
        return "\(steps.formatted()) 步至少需要 \(needed) 分鐘，請調整下方的開始／結束時間。"
    }

    @ViewBuilder
    private func presetButton(_ value: Int) -> some View {
        let selected = steps == value
        Button {
            stepsText = String(value)
            focused = false
        } label: {
            Text(value.formatted())
                .font(.subheadline.bold().monospacedDigit())
                .frame(maxWidth: .infinity, minHeight: 36)
        }
        .buttonStyle(.bordered)
        .tint(selected ? .pink : .gray)
    }

    private var durationText: String {
        let minutes = max(0, Int(end.timeIntervalSince(start) / 60))
        return minutes >= 60 ? "\(minutes / 60) 小時 \(minutes % 60) 分鐘" : "\(minutes) 分鐘"
    }

    var body: some View {
        NavigationStack {
            Form {
                if !health.canWrite {
                    Section { AuthorizationBanner() }
                }

                Section {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 88), spacing: 8)], spacing: 8) {
                        ForEach(Self.presets, id: \.self) { value in
                            presetButton(value)
                        }
                        Button {
                            stepsText = ""
                            focused = true
                        } label: {
                            Text("自訂")
                                .font(.subheadline.bold())
                                .frame(maxWidth: .infinity, minHeight: 36)
                        }
                        .buttonStyle(.bordered)
                        .tint(isCustom ? .pink : .gray)
                    }
                    .padding(.vertical, 4)

                    TextField("輸入自訂步數", text: $stepsText)
                        .keyboardType(.numberPad)
                        .focused($focused)
                        .font(.title2.monospacedDigit())
                } header: {
                    Text("步數")
                } footer: {
                    if let hint = paceHint {
                        Text(hint).foregroundStyle(.orange)
                    } else {
                        Text("單筆上限 \(HealthKitManager.maxStepsPerEntry.formatted()) 步，且每分鐘不超過 \(HealthKitManager.maxStepsPerMinute) 步。")
                    }
                }

                Section("時間") {
                    DatePicker("開始", selection: $start, in: earliest...Date.now)
                    DatePicker("結束", selection: $end, in: start...Date.now)
                    LabeledContent("時長", value: durationText)
                }

                Section("活動") {
                    Picker("類型", selection: $activity) {
                        ForEach(ActivityKind.allCases) { Text($0.rawValue).tag($0) }
                    }
                    TextField("備註（選填）", text: $note, axis: .vertical)
                        .lineLimit(1...3)
                }

                Section {
                    Button(action: save) {
                        HStack {
                            Spacer()
                            if isSaving { ProgressView() } else { Text("寫入「健康」").bold() }
                            Spacer()
                        }
                    }
                    .disabled(!health.canWrite || steps == nil || isSaving)
                } footer: {
                    Text("請只補登你實際走過、但 iPhone 或 Apple Watch 沒有記錄到的步數（例如沒帶手機去運動）。若該時段已有裝置記錄，「健康」會依資料來源優先順序避免重複計算。")
                }
            }
            .navigationTitle("補登步數")
            .scrollDismissesKeyboard(.interactively)
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("完成") { focused = false }
                }
            }
            .onChange(of: start) { _, newStart in
                if end < newStart { end = newStart }
            }
            .alert(alertTitle, isPresented: $showAlert) {
                Button("好", role: .cancel) {}
            } message: {
                Text(alertMessage)
            }
        }
    }

    private func save() {
        guard let steps else { return }
        focused = false
        isSaving = true
        Task {
            defer { isSaving = false }
            do {
                try await health.addEntry(steps: steps, start: start, end: end, activity: activity, note: note)
                alertTitle = "已寫入"
                alertMessage = "已將 \(steps.formatted()) 步寫入「健康」。"
                stepsText = ""
                note = ""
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

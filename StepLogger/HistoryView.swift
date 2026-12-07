import SwiftUI

struct HistoryView: View {
    @EnvironmentObject private var health: HealthKitManager
    @State private var pendingDelete: StepEntry?
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            List {
                if let total = health.todayTotal {
                    Section {
                        LabeledContent("今天總步數（所有來源）") {
                            Text(total.formatted()).font(.headline.monospacedDigit())
                        }
                    }
                }

                Section {
                    if health.entries.isEmpty {
                        ContentUnavailableView(
                            "還沒有補登紀錄",
                            systemImage: "figure.walk",
                            description: Text("在「補登」頁新增後，會顯示在這裡。")
                        )
                    } else {
                        ForEach(health.entries) { entry in
                            EntryRow(entry: entry)
                                .swipeActions {
                                    Button("刪除", role: .destructive) { pendingDelete = entry }
                                }
                        }
                    }
                } header: {
                    Text("本 app 寫入的紀錄")
                } footer: {
                    if !health.entries.isEmpty {
                        Text("向左滑可刪除。刪除後，「健康」app 中的對應資料也會一併移除。")
                    }
                }
            }
            .navigationTitle("補登紀錄")
            .refreshable { await health.reload() }
            .confirmationDialog(
                "要刪除這筆紀錄嗎？",
                isPresented: Binding(get: { pendingDelete != nil }, set: { if !$0 { pendingDelete = nil } }),
                titleVisibility: .visible,
                presenting: pendingDelete
            ) { entry in
                Button("刪除 \(entry.steps.formatted()) 步", role: .destructive) {
                    Task {
                        do { try await health.delete(entry) }
                        catch { errorMessage = error.localizedDescription }
                    }
                }
            }
            .alert("無法刪除", isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
                Button("好", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "")
            }
        }
    }
}

private struct EntryRow: View {
    let entry: StepEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("\(entry.steps.formatted()) 步")
                    .font(.headline.monospacedDigit())
                Spacer()
                Text(entry.activity)
                    .font(.caption)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(.pink.opacity(0.15), in: Capsule())
            }
            Text("\(entry.start.formatted(date: .abbreviated, time: .shortened)) – \(entry.end.formatted(date: .omitted, time: .shortened))")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            if !entry.note.isEmpty {
                Text(entry.note).font(.footnote).foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 2)
    }
}

#Preview {
    HistoryView().environmentObject(HealthKitManager())
}

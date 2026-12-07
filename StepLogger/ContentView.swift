import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var health: HealthKitManager

    var body: some View {
        Group {
            if health.isAvailable {
                TabView {
                    AddEntryView()
                        .tabItem { Label("補登", systemImage: "plus.circle.fill") }
                    HistoryView()
                        .tabItem { Label("紀錄", systemImage: "list.bullet") }
                    AboutView()
                        .tabItem { Label("關於", systemImage: "info.circle") }
                }
            } else {
                ContentUnavailableView(
                    "無法使用「健康」",
                    systemImage: "heart.slash",
                    description: Text("此裝置不支援 HealthKit，請在 iPhone 上使用。")
                )
            }
        }
        .task {
            health.refreshAuthorizationStatus()
            await health.reload()
        }
    }
}

/// 尚未授權時顯示的提示
struct AuthorizationBanner: View {
    @EnvironmentObject private var health: HealthKitManager
    @State private var errorMessage: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("需要「健康」寫入權限", systemImage: "heart.text.square.fill")
                .font(.headline)
                .foregroundStyle(.pink)

            if health.authStatus == .sharingDenied {
                Text("你先前拒絕了寫入權限。請到「設定」>「健康」>「資料存取與裝置」>「步數補登」，開啟「步數」的寫入權限。")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                Text("本 app 只會寫入你手動補登的步數，資料只存在你的 iPhone 與「健康」app 中。")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Button("授權存取") {
                    Task {
                        do { try await health.requestAuthorization() }
                        catch { errorMessage = error.localizedDescription }
                    }
                }
                .buttonStyle(.borderedProminent)
                .tint(.pink)
            }

            if let errorMessage {
                Text(errorMessage).font(.footnote).foregroundStyle(.red)
            }
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    ContentView().environmentObject(HealthKitManager())
}

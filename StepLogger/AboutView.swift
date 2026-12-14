import SwiftUI

struct AboutView: View {
    @Environment(\.dismiss) private var dismiss

    private var version: String {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let b = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(v) (\(b))"
    }

    var body: some View {
        NavigationStack {
            List {
                Section("用途") {
                    Text("「步數補登」讓你把 iPhone 或 Apple Watch 沒有記錄到的真實步數（例如跑步機運動、沒帶手機外出）手動寫入「健康」app。所有補登資料都會標示為「手動輸入」，並可在右上角的「補登紀錄」查看與刪除。")
                }

                Section("使用原則") {
                    Label("只補登你實際走過的步數", systemImage: "checkmark.circle")
                    Label("單筆上限 \(HealthKitManager.maxStepsPerEntry.formatted()) 步，每分鐘不超過 \(HealthKitManager.maxStepsPerMinute) 步", systemImage: "gauge.with.dots.needle.33percent")
                    Label("只能補登最近 \(HealthKitManager.maxDaysBack) 天", systemImage: "calendar")
                    Label("不可用於保險、公司健康獎勵或任何回饋活動作假", systemImage: "exclamationmark.triangle")
                }

                Section("隱私權政策") {
                    Text(PrivacyPolicy.text)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                SupportSection()

                Section("聯絡作者") {
                    Link(destination: URL(string: "mailto:jkfhahaha@gmail.com?subject=%E6%AD%A5%E6%95%B8%E8%A3%9C%E7%99%BB%20%E6%84%8F%E8%A6%8B%E5%9B%9E%E9%A5%8B")!) {
                        Label("jkfhahaha@gmail.com", systemImage: "envelope")
                    }
                }

                Section {
                    LabeledContent("版本", value: version)
                }
            }
            .navigationTitle("關於")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }
}

enum PrivacyPolicy {
    static let text = """
    1. 本 app 只存取「健康」中的「步數」資料：寫入你手動補登的步數，並讀取步數以顯示今日總步數。
    2. 所有「健康」資料只存放在你的裝置與 Apple「健康」app 中。本 app 沒有伺服器，不會上傳、出售或分享任何健康資料給第三方。
    3. 「健康」資料不會被用於廣告、行銷或資料探勘，也不會提供給廣告服務。
    4. 本 app 使用 Google AdMob 顯示廣告。AdMob 可能會蒐集裝置識別碼、廣告互動與大略位置（依 IP），用來顯示及衡量廣告。只有在你於「允許追蹤」視窗同意後，才會使用廣告識別碼（IDFA）提供個人化廣告；你可隨時到「設定」>「隱私權與安全性」>「追蹤」變更。
    5. 若你開啟提醒或通知，本 app 會使用 Google Firebase 雲端推播傳送通知，Firebase 會使用推播權杖與安裝識別碼來送達訊息。「最新消息與活動」通知只有在你於設定中主動開啟後才會收到，可隨時關閉。
    6. 你可以隨時在本 app 的「紀錄」頁刪除補登資料，或到「設定」>「健康」>「資料存取與裝置」撤銷權限。
    7. 為了提醒你更新，本 App 開啟時會連線至 Apple App Store 查詢最新版本號，只傳送本 App 的識別碼，不含任何個人或健康資料。
    8. 若有任何問題，請來信 jkfhahaha@gmail.com。
    """
}

#Preview {
    AboutView()
}

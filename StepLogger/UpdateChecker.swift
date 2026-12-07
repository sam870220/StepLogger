import SwiftUI

/// 向 App Store 查詢最新版本；若 App Store 上的版本比目前安裝的新，就要求使用者更新。
/// 只傳送 App 的 Bundle ID，不含任何個人或健康資料。
@MainActor
final class UpdateChecker: ObservableObject {
    struct StoreVersion: Equatable {
        let version: String
        let url: URL
        let notes: String?
    }

    @Published private(set) var requiredUpdate: StoreVersion?

    /// 上架地區（App Store 國家代碼）
    private let storeCountry = "tw"

    var currentVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0"
    }

    func check() async {
        guard let bundleID = Bundle.main.bundleIdentifier,
              var components = URLComponents(string: "https://itunes.apple.com/lookup") else { return }
        components.queryItems = [
            URLQueryItem(name: "bundleId", value: bundleID),
            URLQueryItem(name: "country", value: storeCountry),
            URLQueryItem(name: "t", value: String(Int(Date().timeIntervalSince1970))) // 避免快取
        ]
        guard let url = components.url else { return }

        let request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 10)
        do {
            let (data, _) = try await URLSession.shared.data(for: request)
            let response = try JSONDecoder().decode(LookupResponse.self, from: data)
            // 還沒上架、或查不到時不擋使用者
            guard let app = response.results.first,
                  let storeURL = URL(string: app.trackViewUrl) else {
                requiredUpdate = nil
                return
            }
            if Self.isVersion(app.version, newerThan: currentVersion) {
                requiredUpdate = StoreVersion(version: app.version, url: storeURL, notes: app.releaseNotes)
            } else {
                requiredUpdate = nil
            }
        } catch {
            // 沒有網路時不擋使用者，下次開啟再檢查
        }
    }

    /// 比較 1.2.10 與 1.2.9 這類版本號
    nonisolated static func isVersion(_ a: String, newerThan b: String) -> Bool {
        let lhs = a.split(separator: ".").map { Int($0) ?? 0 }
        let rhs = b.split(separator: ".").map { Int($0) ?? 0 }
        for i in 0..<max(lhs.count, rhs.count) {
            let l = i < lhs.count ? lhs[i] : 0
            let r = i < rhs.count ? rhs[i] : 0
            if l != r { return l > r }
        }
        return false
    }
}

private struct LookupResponse: Decodable {
    let results: [Item]

    struct Item: Decodable {
        let version: String
        let trackViewUrl: String
        let releaseNotes: String?
    }
}

/// 強制更新畫面（無法關閉）
struct ForceUpdateView: View {
    let update: UpdateChecker.StoreVersion
    let currentVersion: String
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(spacing: 20) {
            Spacer()
            Image(systemName: "arrow.down.app.fill")
                .font(.system(size: 72))
                .foregroundStyle(.pink)
            Text("請更新至最新版本")
                .font(.title2.bold())
            Text("目前版本 \(currentVersion) → 最新版本 \(update.version)")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            if let notes = update.notes, !notes.isEmpty {
                ScrollView {
                    Text(notes)
                        .font(.footnote)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(maxHeight: 180)
                .padding()
                .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 12))
            }

            Spacer()

            Button {
                openURL(update.url)
            } label: {
                Text("前往 App Store 更新")
                    .bold()
                    .frame(maxWidth: .infinity, minHeight: 50)
            }
            .buttonStyle(.borderedProminent)
            .tint(.pink)
        }
        .padding(24)
        .interactiveDismissDisabled()
    }
}

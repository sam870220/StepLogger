import SwiftUI
import StoreKit

// MARK: - 打賞設定

/// App 內購買的「消耗性項目」產品 ID，需在 App Store Connect 建立同名項目
enum TipConfig {
    /// 簽署「付費 App 協議」並在 App Store Connect 建好打賞項目後，改成 true 即可開放打賞
    static let enabled = false
    static let productIDs = [
        "steplogger.tip.small",   // 例如 NT$30：請作者喝杯咖啡
        "steplogger.tip.medium",  // 例如 NT$90：請作者吃頓午餐
        "steplogger.tip.large"    // 例如 NT$300：大力支持
    ]
    static let feedbackEmail = "jkfhahaha@gmail.com"
}

// MARK: - 主畫面上的「支持作者／意見回饋」區塊

struct SupportSection: View {
    @State private var showTipJar = false
    @Environment(\.openURL) private var openURL
    @Environment(\.requestReview) private var requestReview

    var body: some View {
        Section("支持與回饋") {
            if TipConfig.enabled {
            Button {
                showTipJar = true
            } label: {
                HStack(spacing: 12) {
                    Text("☕️").font(.system(size: 34))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("支持作者").font(.headline)
                        Text("覺得好用？請作者喝杯咖啡").font(.subheadline).opacity(0.9)
                    }
                    Spacer()
                    Image(systemName: "chevron.right").font(.subheadline.bold())
                }
                .foregroundStyle(.white)
                .padding(.vertical, 12)
                .padding(.horizontal, 14)
                .frame(maxWidth: .infinity)
                .background(
                    LinearGradient(colors: [.pink, .orange], startPoint: .leading, endPoint: .trailing),
                    in: RoundedRectangle(cornerRadius: 14)
                )
            }
            .buttonStyle(.plain)
            .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
            .listRowBackground(Color.clear)
            }

            Button {
                if let url = FeedbackMail.url() { openURL(url) }
            } label: {
                Label("意見回饋", systemImage: "envelope")
            }

            Button {
                requestReview()
            } label: {
                Label("為 App 評分", systemImage: "star")
            }
        }
        .sheet(isPresented: $showTipJar) { TipJarView() }
    }
}

// MARK: - 主畫面底部固定的「意見回饋／評分」列

struct SupportBar: View {
    @Environment(\.openURL) private var openURL
    @Environment(\.requestReview) private var requestReview

    var body: some View {
        HStack(spacing: 12) {
            Button {
                if let url = FeedbackMail.url() { openURL(url) }
            } label: {
                Label("意見回饋", systemImage: "envelope")
                    .frame(maxWidth: .infinity, minHeight: 32)
            }
            Button {
                requestReview()
            } label: {
                Label("評分", systemImage: "star")
                    .frame(maxWidth: .infinity, minHeight: 32)
            }
        }
        .buttonStyle(.bordered)
        .tint(.pink)
        .padding(.horizontal, 16)
        .padding(.vertical, 6)
        .background(Color(.systemGroupedBackground))
    }
}

// MARK: - 意見回饋信件

enum FeedbackMail {
    static func url() -> URL? {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "?"
        let build = info?["CFBundleVersion"] as? String ?? "?"
        let body = """


        ──────────
        App 版本：\(version) (\(build))
        iOS 版本：\(UIDevice.current.systemVersion)
        裝置：\(UIDevice.current.model)
        """
        var c = URLComponents()
        c.scheme = "mailto"
        c.path = TipConfig.feedbackEmail
        c.queryItems = [
            URLQueryItem(name: "subject", value: "步數補登 意見回饋"),
            URLQueryItem(name: "body", value: body)
        ]
        return c.url
    }
}

// MARK: - 打賞頁

struct TipJarView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var products: [Product] = []
    @State private var isLoading = true
    @State private var purchasingID: String?
    @State private var thankYou = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(spacing: 10) {
                        Text("☕️").font(.system(size: 56))
                        Text("謝謝你使用「步數補登」").font(.title3.bold())
                        Text("這個 App 由個人開發與維護。打賞完全自願，不會解鎖任何功能，所有功能都免費提供。你的支持會讓我更有動力持續改進！")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                }

                Section("選擇打賞金額") {
                    if isLoading {
                        HStack { Spacer(); ProgressView(); Spacer() }
                    } else if products.isEmpty {
                        Text("目前無法載入打賞項目。打賞功能只能在 App Store 下載的正式版使用，請稍後再試。")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(products) { product in
                            Button {
                                Task { await buy(product) }
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(product.displayName).font(.headline)
                                        if !product.description.isEmpty {
                                            Text(product.description).font(.caption).foregroundStyle(.secondary)
                                        }
                                    }
                                    Spacer()
                                    if purchasingID == product.id {
                                        ProgressView()
                                    } else {
                                        Text(product.displayPrice)
                                            .font(.subheadline.bold())
                                            .padding(.horizontal, 14)
                                            .padding(.vertical, 6)
                                            .background(.pink, in: Capsule())
                                            .foregroundStyle(.white)
                                    }
                                }
                            }
                            .buttonStyle(.plain)
                            .disabled(purchasingID != nil)
                        }
                    }
                }

                Section {
                    Text("付款由 Apple 處理，會從你的 Apple ID 扣款。打賞為一次性付款，不會自動續訂。")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("支持作者")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { Button("關閉") { dismiss() } }
            }
            .task { await load() }
            .alert("謝謝你的支持！❤️", isPresented: $thankYou) {
                Button("不客氣", role: .cancel) {}
            } message: {
                Text("你的打賞已經收到，我會繼續努力把 App 做得更好。")
            }
            .alert("無法完成付款", isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
                Button("好", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "")
            }
        }
    }

    private func load() async {
        defer { isLoading = false }
        if let loaded = try? await Product.products(for: TipConfig.productIDs) {
            products = loaded.sorted { $0.price < $1.price }
        }
    }

    private func buy(_ product: Product) async {
        purchasingID = product.id
        defer { purchasingID = nil }
        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                if case .verified(let transaction) = verification {
                    await transaction.finish()
                    thankYou = true
                } else {
                    errorMessage = "無法驗證這筆交易，請稍後再試。"
                }
            case .pending, .userCancelled:
                break
            @unknown default:
                break
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

/// 處理 App 不在前景時完成的交易（例如需要家長同意的付款）
enum TipTransactionObserver {
    static func start() {
        Task.detached {
            for await update in Transaction.updates {
                if case .verified(let transaction) = update {
                    await transaction.finish()
                }
            }
        }
    }
}

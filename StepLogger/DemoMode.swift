import Foundation

/// 只在 Debug 編譯、且以 `-demo <畫面>` 啟動時生效，用來自動產生 App Store 截圖。
/// 正式版（Release）永遠不會進入示範模式。
enum DemoMode {
    static let screen: String? = {
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        if let i = args.firstIndex(of: "-demo"), i + 1 < args.count { return args[i + 1] }
        #endif
        return nil
    }()

    static var isOn: Bool { screen != nil }
}

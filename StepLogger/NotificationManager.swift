import SwiftUI
import UserNotifications
import FirebaseCore
import FirebaseMessaging

// MARK: - 設定值（存在 UserDefaults）

enum NotifyKeys {
    static let reminderEnabled = "reminderEnabled"
    static let reminderHour = "reminderHour"
    static let reminderMinute = "reminderMinute"
    static let reminderSteps = "reminderSteps"
    static let newsOptIn = "newsOptIn"   // 行銷／最新消息推播，必須使用者主動開啟
}

// MARK: - 本機提醒 + 推播權限

@MainActor
final class NotificationManager: ObservableObject {
    static let shared = NotificationManager()

    static let reminderID = "daily-reminder"
    static let categoryID = "REMINDER"
    static let logAction = "LOG"
    static let skipAction = "SKIP"

    /// 使用者在通知上按「補登」時，要寫入的步數
    @Published var pendingQuickLog: Int?
    /// 使用者點通知本體時，預先選好的步數
    @Published var pendingPreselect: Int?
    @Published private(set) var authStatus: UNAuthorizationStatus = .notDetermined

    private var defaults: UserDefaults { .standard }

    var reminderSteps: Int {
        let v = defaults.integer(forKey: NotifyKeys.reminderSteps)
        return v > 0 ? v : 3_000
    }

    func refreshStatus() async {
        authStatus = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
    }

    /// 只有在使用者開啟提醒或最新消息時才詢問權限
    @discardableResult
    func requestPermission() async -> Bool {
        let granted = (try? await UNUserNotificationCenter.current()
            .requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        await refreshStatus()
        if granted { UIApplication.shared.registerForRemoteNotifications() }
        return granted
    }

    func registerCategory() {
        let log = UNNotificationAction(
            identifier: Self.logAction,
            title: "補登 \(reminderSteps.formatted()) 步",
            options: [.foreground]
        )
        let skip = UNNotificationAction(identifier: Self.skipAction, title: "今天沒有", options: [])
        let category = UNNotificationCategory(identifier: Self.categoryID, actions: [log, skip], intentIdentifiers: [])
        UNUserNotificationCenter.current().setNotificationCategories([category])
    }

    /// 依目前設定重新排定每日提醒
    func rescheduleReminder() {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [Self.reminderID])
        registerCategory()
        guard defaults.bool(forKey: NotifyKeys.reminderEnabled) else { return }

        let content = UNMutableNotificationContent()
        content.title = "今天有沒有沒帶手機去運動？"
        content.body = "有的話按「補登 \(reminderSteps.formatted()) 步」，沒有就略過。只補登你實際走過的步數。"
        content.sound = .default
        content.categoryIdentifier = Self.categoryID

        var time = DateComponents()
        time.hour = defaults.object(forKey: NotifyKeys.reminderHour) as? Int ?? 21
        time.minute = defaults.object(forKey: NotifyKeys.reminderMinute) as? Int ?? 0
        let trigger = UNCalendarNotificationTrigger(dateMatching: time, repeats: true)
        center.add(UNNotificationRequest(identifier: Self.reminderID, content: content, trigger: trigger))
    }

    func handle(actionIdentifier: String, categoryIdentifier: String) {
        guard categoryIdentifier == Self.categoryID else { return }
        switch actionIdentifier {
        case Self.logAction: pendingQuickLog = reminderSteps
        case UNNotificationDefaultActionIdentifier: pendingPreselect = reminderSteps
        default: break
        }
    }
}

// MARK: - 遠端推播（Firebase Cloud Messaging）

/// 加入 GoogleService-Info.plist 之前，推播會自動停用，App 其他功能照常運作。
enum PushService {
    private(set) static var isConfigured = false

    static func configureIfAvailable() {
        guard Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist") != nil else { return }
        FirebaseApp.configure()
        isConfigured = true
    }

    static func setAPNSToken(_ token: Data) {
        guard isConfigured else { return }
        Messaging.messaging().apnsToken = token
    }

    /// updates：版本更新等功能通知；news：最新消息與活動（需使用者同意）
    static func syncTopics() {
        guard isConfigured else { return }
        let messaging = Messaging.messaging()
        messaging.subscribe(toTopic: "updates")
        if UserDefaults.standard.bool(forKey: NotifyKeys.newsOptIn) {
            messaging.subscribe(toTopic: "news")
        } else {
            messaging.unsubscribe(fromTopic: "news")
        }
    }
}

// MARK: - App Delegate（接收推播與通知按鈕）

final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate, MessagingDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        PushService.configureIfAvailable()
        if PushService.isConfigured { Messaging.messaging().delegate = self }
        UNUserNotificationCenter.current().delegate = self
        Task { @MainActor in
            NotificationManager.shared.registerCategory()
            await NotificationManager.shared.refreshStatus()
            if NotificationManager.shared.authStatus == .authorized {
                application.registerForRemoteNotifications()
            }
        }
        return true
    }

    func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        PushService.setAPNSToken(deviceToken)
    }

    func messaging(_ messaging: Messaging, didReceiveRegistrationToken fcmToken: String?) {
        PushService.syncTopics()
    }

    // App 在前景時也顯示通知
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification) async
        -> UNNotificationPresentationOptions {
        [.banner, .list, .sound]
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        let action = response.actionIdentifier
        let category = response.notification.request.content.categoryIdentifier
        await MainActor.run {
            NotificationManager.shared.handle(actionIdentifier: action, categoryIdentifier: category)
        }
    }
}

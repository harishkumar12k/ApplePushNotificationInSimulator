import Combine
import OSLog
import UIKit
import UserNotifications

@MainActor
final class NotificationHandler: NSObject, ObservableObject {
    static let shared = NotificationHandler()

    static let actionableCategory = "PUSH_ACTIONS"
    private let logger = Logger(
        subsystem: "com.personal.ApplePushNotificationInSimulator",
        category: "RemoteNotifications"
    )
    private let notificationCenter = UNUserNotificationCenter.current()
    private let notificationCounts = NotificationCountStore.shared

    @Published private(set) var permissionSummary = "Checking…"
    @Published private(set) var lastEvent: String?

    private override init() {
        super.init()
        notificationCenter.delegate = self
        registerActionableNotificationCategory()
    }

    func requestStandardAuthorization() async {
        do {
            let granted = try await notificationCenter.requestAuthorization(options: [.alert, .badge, .sound])
            permissionSummary = granted ? "Authorized" : "Not authorized"
        } catch {
            permissionSummary = "Authorization error: \(error.localizedDescription)"
        }
        await refreshPermissionSummary()
    }

    func requestProvisionalAuthorization() async {
        do {
            let granted = try await notificationCenter.requestAuthorization(
                options: [.alert, .badge, .sound, .provisional]
            )
            permissionSummary = granted ? "Provisional / authorized" : "Not authorized"
        } catch {
            permissionSummary = "Authorization error: \(error.localizedDescription)"
        }
        await refreshPermissionSummary()
    }

    func refreshPermissionSummary() async {
        let settings = await notificationCenter.notificationSettings()
        switch settings.authorizationStatus {
        case .authorized: permissionSummary = "Authorized"
        case .provisional: permissionSummary = "Provisional"
        case .ephemeral: permissionSummary = "Ephemeral"
        case .denied: permissionSummary = "Denied"
        case .notDetermined: permissionSummary = "Not requested"
        @unknown default: permissionSummary = "Unknown"
        }
    }

    func registerActionableNotificationCategory() {
        // The payload's `category` value must match this identifier for iOS to show these actions.
        let open = UNNotificationAction(
            identifier: "OPEN_ACTION",
            title: "Open",
            options: [.foreground]
        )
        let save = UNNotificationAction(
            identifier: "SAVE_ACTION",
            title: "Save",
            options: []
        )
        let category = UNNotificationCategory(
            identifier: Self.actionableCategory,
            actions: [open, save],
            intentIdentifiers: []
        )
        notificationCenter.setNotificationCategories([category])
    }

    func scheduleLocalNotification() async {
        let settings = await notificationCenter.notificationSettings()
        if settings.authorizationStatus == .notDetermined {
            await requestStandardAuthorization()
        }
        guard permissionSummary == "Authorized" || permissionSummary == "Provisional" else {
            lastEvent = "Enable notification permission to schedule a visible local alert."
            return
        }

        let content = UNMutableNotificationContent()
        content.title = "Local notification"
        content.body = "Scheduled on this device — no APNs server required."
        content.sound = .default
        content.categoryIdentifier = Self.actionableCategory
        content.userInfo["sampleType"] = NotificationSample.local.rawValue

        let request = UNNotificationRequest(
            identifier: UUID().uuidString,
            content: content,
            trigger: UNTimeIntervalNotificationTrigger(timeInterval: 3, repeats: false)
        )
        do {
            try await notificationCenter.add(request)
            lastEvent = "Local notification scheduled for 3 seconds from now."
        } catch {
            lastEvent = "Could not schedule local notification: \(error.localizedDescription)"
        }
    }

    func handleSilentRemoteNotification(
        _ userInfo: [AnyHashable: Any],
        completion: (UIBackgroundFetchResult) -> Void
    ) {
        logger.notice("Received remote notification callback.")
        // Silent pushes carry no alert, and iOS may throttle background delivery.
        let aps = userInfo["aps"] as? [String: Any]
        guard aps?["content-available"] as? Int == 1 else {
            completion(.noData)
            return
        }

        recordReceivedNotification(from: userInfo, identifier: userInfo["notificationId"] as? String ?? UUID().uuidString)
        lastEvent = "Silent notification callback handled; background work can run here."
        completion(.newData)
    }

    func simulateSilentHandlerLocally() {
        let userInfo: [AnyHashable: Any] = [
            "aps": ["content-available": 1],
            "sampleType": NotificationSample.silent.rawValue,
            "notificationId": UUID().uuidString
        ]
        handleSilentRemoteNotification(userInfo) { [weak self] _ in
            self?.lastEvent = "Silent handler simulated locally; OS background delivery was not tested."
        }
    }

    func remoteNotificationRegistrationSucceeded() {
        logger.notice("Registered with the system for remote notifications.")
        lastEvent = "Registered for remote notifications."
    }

    func remoteNotificationRegistrationFailed(_ error: Error) {
        logger.error("Remote notification registration failed: \(error.localizedDescription, privacy: .public)")
        lastEvent = "Remote notification registration failed: \(error.localizedDescription)"
    }

    func refreshDeliveredNotificationCounts() async {
        let deliveredNotifications = await notificationCenter.deliveredNotifications()
        for notification in deliveredNotifications {
            recordReceivedNotification(
                from: notification.request.content.userInfo,
                identifier: notification.request.identifier
            )
        }
    }

    private func recordReceivedNotification(from userInfo: [AnyHashable: Any], identifier: String) {
        let sampleType = userInfo["sampleType"] as? String
        let sample = sampleType.flatMap(NotificationSample.init(rawValue:)) ?? .standard
        notificationCounts.recordReceived(sample, notificationID: identifier)
    }
}

extension NotificationHandler: UNUserNotificationCenterDelegate {
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        recordReceivedNotification(
            from: notification.request.content.userInfo,
            identifier: notification.request.identifier
        )
        lastEvent = "Foreground notification received: \(notification.request.content.title)"
        completionHandler([.banner, .list, .sound])
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        recordReceivedNotification(
            from: response.notification.request.content.userInfo,
            identifier: response.notification.request.identifier
        )
        lastEvent = "Notification action selected: \(response.actionIdentifier)"
        completionHandler()
    }
}

@MainActor
final class NotificationAppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        _ = NotificationHandler.shared
        Logger(
            subsystem: "com.personal.ApplePushNotificationInSimulator",
            category: "RemoteNotifications"
        ).notice("App delegate launched; requesting remote-notification registration.")
        application.registerForRemoteNotifications()
        return true
    }

    func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        NotificationHandler.shared.remoteNotificationRegistrationSucceeded()
    }

    func application(
        _ application: UIApplication,
        didFailToRegisterForRemoteNotificationsWithError error: Error
    ) {
        NotificationHandler.shared.remoteNotificationRegistrationFailed(error)
    }

    func application(
        _ application: UIApplication,
        didReceiveRemoteNotification userInfo: [AnyHashable: Any],
        fetchCompletionHandler completionHandler: @escaping (UIBackgroundFetchResult) -> Void
    ) {
        NotificationHandler.shared.handleSilentRemoteNotification(userInfo, completion: completionHandler)
    }
}

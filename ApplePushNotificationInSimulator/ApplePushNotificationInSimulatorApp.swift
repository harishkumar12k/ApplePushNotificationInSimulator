import SwiftUI

@main
struct ApplePushNotificationInSimulatorApp: App {
    @UIApplicationDelegateAdaptor(NotificationAppDelegate.self) private var appDelegate
    @StateObject private var notifications = NotificationHandler.shared
    @StateObject private var notificationCounts = NotificationCountStore.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(notifications)
                .environmentObject(notificationCounts)
        }
    }
}

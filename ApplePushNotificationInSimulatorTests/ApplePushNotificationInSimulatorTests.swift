//
//  ApplePushNotificationInSimulatorTests.swift
//  ApplePushNotificationInSimulatorTests
//
//  Created by Harish Kumar on 05/12/26.
//

import Foundation
import Testing
@testable import ApplePushNotificationInSimulator

struct ApplePushNotificationInSimulatorTests {

    @Test @MainActor func everyExampleIsAValidSimulatorPayload() throws {
        let bundle = Bundle(for: NotificationAppDelegate.self)

        #expect(NotificationSample.allCases.count == 14)

        for sample in NotificationSample.allCases {
            let data = try sample.payloadData(in: bundle)
            #expect(data.count <= 4_096)

            let payload = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
            #expect(payload["Simulator Target Bundle"] as? String == "com.personal.ApplePushNotificationInSimulator")
            #expect(payload["aps"] as? [String: Any] != nil)
            #expect(payload["sampleType"] as? String == sample.rawValue)
        }
    }

    @Test @MainActor func notificationCountsPersistDeduplicateAndClear() throws {
        let suiteName = "NotificationCountStoreTests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = NotificationCountStore(defaults: defaults)
        #expect(store.recordReceived(.standard, notificationID: "message-1"))
        #expect(!store.recordReceived(.standard, notificationID: "message-1"))
        #expect(store.count(for: .standard) == 1)

        let restoredStore = NotificationCountStore(defaults: defaults)
        #expect(restoredStore.count(for: .standard) == 1)
        #expect(!restoredStore.recordReceived(.standard, notificationID: "message-1"))

        restoredStore.clearCount(for: .standard)
        #expect(restoredStore.count(for: .standard) == 0)
        #expect(restoredStore.recordReceived(.standard, notificationID: "message-2"))
        restoredStore.clearAllCounts()
        #expect(restoredStore.count(for: .standard) == 0)
    }

    @Test @MainActor func localSilentHandlerSimulationIncrementsItsCount() {
        let counts = NotificationCountStore.shared
        let initialCount = counts.count(for: .silent)

        NotificationHandler.shared.simulateSilentHandlerLocally()

        #expect(counts.count(for: .silent) == initialCount + 1)
    }
}

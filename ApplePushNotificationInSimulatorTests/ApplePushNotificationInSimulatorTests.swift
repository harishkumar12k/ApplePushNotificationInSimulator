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
        }
    }
}

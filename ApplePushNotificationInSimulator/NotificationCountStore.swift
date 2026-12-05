import Combine
import Foundation

@MainActor
final class NotificationCountStore: ObservableObject {
    static let shared = NotificationCountStore()

    private let defaults: UserDefaults
    private let countsKey = "notificationCounts"
    private let seenIDsKey = "countedNotificationIDs"
    private var seenIDs: [String: Set<String>]

    @Published private var counts: [String: Int]

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        counts = defaults.dictionary(forKey: countsKey) as? [String: Int] ?? [:]
        let savedIDs = defaults.dictionary(forKey: seenIDsKey) as? [String: [String]] ?? [:]
        seenIDs = savedIDs.mapValues(Set.init)
    }

    func count(for sample: NotificationSample) -> Int {
        counts[sample.rawValue, default: 0]
    }

    @discardableResult
    func recordReceived(_ sample: NotificationSample, notificationID: String) -> Bool {
        var sampleIDs = seenIDs[sample.rawValue, default: []]
        guard sampleIDs.insert(notificationID).inserted else {
            return false
        }

        seenIDs[sample.rawValue] = sampleIDs
        counts[sample.rawValue, default: 0] += 1
        persist()
        return true
    }

    func clearCount(for sample: NotificationSample) {
        counts[sample.rawValue] = 0
        persist()
    }

    func clearAllCounts() {
        counts = [:]
        persist()
    }

    private func persist() {
        defaults.set(counts, forKey: countsKey)
        defaults.set(seenIDs.mapValues(Array.init), forKey: seenIDsKey)
    }
}

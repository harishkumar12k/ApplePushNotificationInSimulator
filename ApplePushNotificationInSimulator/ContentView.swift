import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var notifications: NotificationHandler
    @EnvironmentObject private var notificationCounts: NotificationCountStore
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text("No APNs server is needed for the simulator-ready examples. Grant notification permission, then drag an `.apns` file onto the running Simulator.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Button("Allow notifications") {
                        Task { await notifications.requestStandardAuthorization() }
                    }
                    Button("Try provisional (quiet) permission") {
                        Task { await notifications.requestProvisionalAuthorization() }
                    }
                    Button("Schedule a local notification") {
                        Task { await notifications.scheduleLocalNotification() }
                    }
                    Button("Simulate silent handler locally", systemImage: "moon.zzz") {
                        notifications.simulateSilentHandlerLocally()
                    }
                    LabeledContent("Permission", value: notifications.permissionSummary)
                    if let lastEvent = notifications.lastEvent {
                        LabeledContent("Last event", value: lastEvent)
                    }
                } header: {
                    Text("Try it in this app")
                } footer: {
                    Text("The silent-handler button tests the app code only; Simulator does not invoke the silent background callback for this payload. Local notifications are scheduled on this device.")
                }

                Section("Payload examples") {
                    sampleLink(.standard)
                    sampleLink(.silent)
                    sampleLink(.rich)
                    sampleLink(.interactive)
                    sampleLink(.liveActivity)
                    sampleLink(.broadcast)
                    sampleLink(.timeSensitive)
                    sampleLink(.critical)
                    sampleLink(.provisional)
                    sampleLink(.voip)
                    sampleLink(.location)
                    sampleLink(.complication)
                    sampleLink(.fileProvider)
                    sampleLink(.local)
                }
            }
            .navigationTitle("Push Lab")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Clear all", systemImage: "trash", role: .destructive) {
                        notificationCounts.clearAllCounts()
                    }
                    .disabled(!NotificationSample.allCases.contains { notificationCounts.count(for: $0) > 0 })
                }
            }
            .task {
                await notifications.refreshPermissionSummary()
                await notifications.refreshDeliveredNotificationCounts()
            }
            .onChange(of: scenePhase) { _, phase in
                guard phase == .active else { return }
                Task {
                    await notifications.refreshDeliveredNotificationCounts()
                }
            }
        }
    }

    private func sampleLink(_ sample: NotificationSample) -> some View {
        NavigationLink(destination: NotificationSampleDetail(sample: sample)) {
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(sample.title)
                    Spacer()
                    CountBadge(count: notificationCounts.count(for: sample))
                }
                Text(sample.filename)
                    .font(.caption.monospaced())
                    .foregroundStyle(.secondary)
            }
        }
    }
}

private struct NotificationSampleDetail: View {
    @EnvironmentObject private var notificationCounts: NotificationCountStore
    let sample: NotificationSample
    @State private var payloadText = "Loading payload…"
    @State private var loadError: String?

    var body: some View {
        List {
            Section("Received") {
                HStack {
                    Text("Count")
                    Spacer()
                    CountBadge(count: notificationCounts.count(for: sample))
                }
                Button("Clear \(sample.title) count", systemImage: "xmark.circle", role: .destructive) {
                    notificationCounts.clearCount(for: sample)
                }
                .disabled(notificationCounts.count(for: sample) == 0)
            }
            Section("What this demonstrates") {
                Text(sample.explanation)
                Label(sample.simulatorStatus.detail, systemImage: sample.simulatorStatus == .simulator ? "checkmark.circle" : "info.circle")
                    .font(.subheadline)
                    .foregroundStyle(sample.simulatorStatus == .simulator ? .green : .secondary)
            }
            Section("Payload: \(sample.filename)") {
                Text(payloadText)
                    .font(.system(.caption, design: .monospaced))
                    .textSelection(.enabled)
                if let loadError {
                    Text(loadError).foregroundStyle(.red)
                }
            }
            Section {
                Text("For a supported example, locate the file in the project’s `ApplePushNotificationInSimulator/PushNotificationPayloads` folder and drop it onto the booted Simulator. The `Simulator Target Bundle` field routes it to this app.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle(sample.title)
        .navigationBarTitleDisplayMode(.inline)
        .task { loadPayload() }
    }

    private func loadPayload() {
        do {
            let data = try sample.payloadData()
            let object = try JSONSerialization.jsonObject(with: data)
            let formatted = try JSONSerialization.data(withJSONObject: object, options: [.prettyPrinted, .sortedKeys])
            payloadText = String(decoding: formatted, as: UTF8.self)
        } catch {
            loadError = error.localizedDescription
            payloadText = ""
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(NotificationHandler.shared)
        .environmentObject(NotificationCountStore.shared)
}

private struct CountBadge: View {
    let count: Int

    var body: some View {
        Text(count, format: .number)
            .font(.caption.weight(.semibold).monospacedDigit())
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(.quaternary, in: Capsule())
            .accessibilityLabel("\(count) notifications received")
    }
}

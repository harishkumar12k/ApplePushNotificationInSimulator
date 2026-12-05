import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var notifications: NotificationHandler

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
                    LabeledContent("Permission", value: notifications.permissionSummary)
                    if let lastEvent = notifications.lastEvent {
                        LabeledContent("Last event", value: lastEvent)
                    }
                } header: {
                    Text("Try it in this app")
                } footer: {
                    Text("Local notifications are scheduled on this device. Remote payload examples are separate and are delivered by Simulator when you drop their files.")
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
            .task {
                await notifications.refreshPermissionSummary()
            }
        }
    }

    private func sampleLink(_ sample: NotificationSample) -> some View {
        NavigationLink(destination: NotificationSampleDetail(sample: sample)) {
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(sample.title)
                    Spacer()
                    Text(sample.simulatorStatus.label)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(sample.simulatorStatus == .simulator ? .green : .secondary)
                }
                Text(sample.filename)
                    .font(.caption.monospaced())
                    .foregroundStyle(.secondary)
            }
        }
    }
}

private struct NotificationSampleDetail: View {
    let sample: NotificationSample
    @State private var payloadText = "Loading payload…"
    @State private var loadError: String?

    var body: some View {
        List {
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
}

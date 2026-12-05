import Foundation

enum SimulatorSupport {
    case simulator
    case limited

    var detail: String {
        switch self {
        case .simulator:
            "The application remote-push payload can be delivered locally with Simulator. The app still needs the relevant permission or feature setup."
        case .limited:
            "A payload illustrates the concept, but this push type or behavior needs APNs headers, an entitlement, an extension, or a system API that a dropped .apns file cannot provide."
        }
    }
}

enum NotificationSample: String, CaseIterable, Identifiable, Hashable {
    case standard
    case silent
    case rich
    case interactive
    case liveActivity
    case broadcast
    case timeSensitive
    case critical
    case provisional
    case voip
    case location
    case complication
    case fileProvider
    case local

    var id: String { rawValue }

    var title: String {
        switch self {
        case .standard: "Remote (standard)"
        case .silent: "Silent (background)"
        case .rich: "Rich notification"
        case .interactive: "Interactive (actionable)"
        case .liveActivity: "Live Activity"
        case .broadcast: "Broadcast"
        case .timeSensitive: "Time Sensitive"
        case .critical: "Critical Alert"
        case .provisional: "Provisional (quiet)"
        case .voip: "VoIP"
        case .location: "Location"
        case .complication: "Complication"
        case .fileProvider: "File Provider"
        case .local: "Local notification"
        }
    }

    var filename: String { rawValue + ".apns" }

    func payloadData(in bundle: Bundle = .main) throws -> Data {
        guard let url = bundle.url(
            forResource: filename,
            withExtension: nil
        ) else {
            throw CocoaError(.fileNoSuchFile)
        }
        return try Data(contentsOf: url)
    }

    var simulatorStatus: SimulatorSupport {
        switch self {
        case .standard, .interactive, .timeSensitive, .provisional:
            .simulator
        case .silent:
            .limited
        case .rich, .liveActivity, .broadcast, .critical, .voip, .location, .complication, .fileProvider, .local:
            .limited
        }
    }

    var explanation: String {
        switch self {
        case .standard:
            "A visible alert with a title, body, sound, and badge. This is the basic remote-notification payload."
        case .silent:
            "The content-available flag asks iOS to wake an eligible app without displaying an alert. In this Simulator runtime, simctl push accepts this payload but does not invoke the app's background callback. Use the in-app local simulation to test handler logic; real background delivery must be tested with APNs on a device."
        case .rich:
            "mutable-content lets a Notification Service Extension modify an alert before display. An extension and downloadable media are needed to render an image or other attachment."
        case .interactive:
            "The category key connects the delivered alert to actions registered by the app. Open the alert and try its actions."
        case .liveActivity:
            "A Live Activity update uses an event and content-state payload, and requires an app that creates a Live Activity and obtains its push token."
        case .broadcast:
            "Broadcast delivery is a provider-side APNs feature routed by an APNs request header and channel ID; a payload file cannot initiate that request."
        case .timeSensitive:
            "The interruption-level key marks a notification as time sensitive. Users control whether this can break through Focus in notification settings."
        case .critical:
            "Critical sound requires Apple's Critical Alerts entitlement and explicit user authorization. The sample does not grant either."
        case .provisional:
            "Quiet delivery is a notification authorization state, not a special APNs payload. Use the provisional-permission button above to try it without an alert prompt."
        case .voip:
            "VoIP pushes require PushKit, a VoIP token, the voip push type/topic, and APNs. Simulator's local push injection does not support VoIP pushes."
        case .location:
            "Location-triggered notifications are local notifications scheduled with a location trigger. They require location authorization and a real location event; they are not an APNs push type."
        case .complication:
            "Watch complication pushes require a watchOS complication target and the complication APNs push type. Simulator's local push injection does not support them."
        case .fileProvider:
            "File Provider notifications need a File Provider extension and its APNs topic/push type. Simulator's local push injection does not support them."
        case .local:
            "A local notification is created by the app, not APNs. Use the schedule button above; this .apns file is only a companion payload example."
        }
    }
}

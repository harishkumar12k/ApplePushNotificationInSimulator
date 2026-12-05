# ApplePushNotificationInSimulator

A small iOS app and a set of `.apns` examples for learning about notification payloads. The app requests notification permission, registers actionable-notification actions, displays notifications received while it is in the foreground, records action selections, handles silent-push callbacks, and can schedule a local notification. No APNs provider or server is needed for local Simulator testing.

## Try a notification in Simulator

1. Build and run the app in an iOS Simulator at least once.
2. Choose **Allow notifications** for standard authorization, or try **Try provisional (quiet) permission** first. iOS persists the choice; reinstall the app to reset it. Time-sensitive behavior is controlled by iOS notification and Focus settings.
3. Keep the Simulator booted, then drag a supported `.apns` file from `ApplePushNotificationInSimulator/PushNotificationPayloads` onto the Simulator window. The payload targets this app's bundle identifier.
4. Open **Settings > Notifications > ApplePushNotificationInSimulator** in the Simulator if you need to change a previous permission decision.

Alternatively, send a payload with Xcode's command-line tools:

```sh
xcrun simctl push booted ApplePushNotificationInSimulator/PushNotificationPayloads/standard.apns
```

The `.apns` format adds a `Simulator Target Bundle` field to the JSON APNs payload. Simulator can inject application remote notifications locally; it does not contact APNs. The app's notification delegate displays eligible alerts while the app is in the foreground, and its notification category demonstrates Open and Save actions.

## Notification counts and appearance

The payload list and each detail page show per-type received counts. Counts persist between launches; use **Clear all** in the list or **Clear [type] count** on a detail page to reset them. A notification identifier is counted once, even if it is first received in the foreground and then opened. Counts can update when the app handles a foreground notification, a silent-push callback, an opened notification, or when it reconciles notifications still present in Notification Center. iOS does not notify a suspended app of every ordinary alert delivery, so background alerts that are dismissed before the app next runs cannot always be counted.

The interface uses the system color scheme and adaptive SwiftUI lists, and the app supports portrait and landscape orientations.

The in-app **Simulate silent handler locally** action runs the silent handler directly and increments its count. It is only a unit/demo path: it does not test the OS waking a suspended app. The app delegate callback requires actual remote delivery; `simctl push` in the tested Simulator runtime doesn't invoke it for the silent-only payload.

## Examples and platform limits

| Example | What it demonstrates | Local `.apns` delivery |
| --- | --- | --- |
| `standard.apns` | Alert, sound, badge, custom data | Supported |
| `silent.apns` | `content-available` and background callback | `simctl push` accepts the payload but does not invoke the background callback in the tested Simulator runtime. The in-app simulation tests handler/count logic only. Verify real background delivery with APNs on a device. |
| `rich.apns` | `mutable-content` for a Notification Service Extension | Payload delivery only; rich media needs an extension and media download |
| `interactive.apns` | Category-based notification actions | Supported; actions are registered by this app |
| `liveActivity.apns` | Live Activity update event and content state | Requires a Live Activity and its push token |
| `broadcast.apns` | Broadcast-style alert payload | APNs broadcast request headers and channel are not represented by `.apns` |
| `timeSensitive.apns` | `time-sensitive` interruption level | Payload supported; user authorization and Focus settings control behavior |
| `critical.apns` | Critical sound payload | Requires Apple's Critical Alerts entitlement and user authorization |
| `provisional.apns` | Ordinary alert under quiet provisional authorization | Payload supported; quiet delivery comes from app authorization, not the payload |
| `voip.apns` | Example call-related payload | Requires PushKit and APNs VoIP token/topic; Simulator local injection does not support VoIP |
| `location.apns` | Example location-event content | Location notifications are scheduled locally using a location trigger, not sent as APNs pushes |
| `complication.apns` | Example complication data | Requires a watchOS complication target and APNs complication push type |
| `fileProvider.apns` | Example File Provider update data | Requires a File Provider extension and its APNs push type/topic |
| `local.apns` | Companion alert payload | Dropping it sends a remote notification; use the in-app button to schedule a real local notification |

These are learning payloads, not a way to bypass iOS capabilities, entitlements, permission prompts, or APNs request headers. Simulator's local push feature is intended for app remote notifications; it cannot reproduce every specialized push service. The rich example's media URL is illustrative and does not host an asset.

For real devices or production delivery, register with APNs and use an APNs provider. See [Testing push notifications on the iOS simulator](https://www.avanderlee.com/workflow/testing-push-notifications-ios-simulator/) and Apple's [remote notification payload documentation](https://developer.apple.com/documentation/usernotifications/generating-a-remote-notification).

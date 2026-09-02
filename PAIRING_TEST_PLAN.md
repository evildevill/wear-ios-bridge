# Physical Pairing Test Plan

BLE peripheral mode, system bonding, ANCS, HealthKit, CallKit, and background survival require a real iPhone and watch. Simulator-only results are not release evidence.

## Hardware Matrix

Record OS/build numbers and results for each available family.

| Watch family | Watch/OS | iPhone/iOS | Factory setup source | Result |
|---|---|---|---|---|
| Pixel Watch | | | Android | Not run |
| Galaxy Watch | | | Android | Not run |
| Other Wear OS | | | Android | Not run |

## 1. Build Artifacts

```bash
xcodebuild \
  -project WearOSoniOS.xcodeproj \
  -scheme WearOSoniOS \
  -destination 'generic/platform=iOS Simulator' \
  CODE_SIGNING_ALLOWED=NO \
  build

cd WearOSCompanion
./gradlew testDebugUnitTest assembleDebug
```

Expected:

- iOS build succeeds with SwiftProtobuf resolved.
- Kotlin framing tests pass.
- APK exists at `WearOSCompanion/app/build/outputs/apk/debug/app-debug.apk`.

## 2. Bootstrap And Install

1. Complete the watch's normal OEM setup with Android.
2. Install the Wear OS APK while ADB or Android Studio can still reach the watch.
3. Install the iOS app on a physical iPhone from Xcode with HealthKit enabled for its signing identifier.
4. Remove any stale pairing between the test iPhone and watch before the first clean run.
5. Keep both devices awake and within one meter.

Do not record a pass if the test silently relies on an old app version or an old bond.

## 3. App Bridge And System Bond

1. Launch iPhone Bridge on iPhone and allow Bluetooth.
2. Confirm the iPhone reports `Waiting for watch` and advertises `FFF0`.
3. Launch iPhone Bridge on the watch and allow Bluetooth, Activity Recognition, body sensors, and background body sensors when offered.
4. Tap Reconnect.
5. Confirm the Bluetooth pairing prompt on both devices.
6. Confirm the watch progresses through connecting, service discovery, and securing.
7. Confirm the watch displays `Connected securely`.
8. Confirm the iPhone dashboard shows the watch manufacturer/model and battery when available.

Pass criteria:

- The system bond completes.
- The app session completes exactly one P-256 handshake.
- `device_hello` reaches iPhone before feature payloads.
- No decrypt or GATT write failures occur.

## 4. Framing And Backpressure

1. Create at least 50 contacts with several long names, phone numbers, and thumbnails.
2. Run a full contact sync.
3. Request several notification icons while contact frames are still draining.
4. Keep the watch screen asleep for part of the transfer.

Pass criteria:

- Every `WOB1` frame remains within the negotiated ATT payload size.
- CoreBluetooth backpressure pauses and resumes without dropping remaining frames.
- Android's GATT queue completes each write before starting the next.
- Contact count on watch matches iPhone.

## 5. ANCS Notifications

1. On iPhone, open Settings > Bluetooth > watch info.
2. Enable Share System Notifications.
3. Confirm the watch changes from setup guidance to `Sharing enabled` only after both ANCS subscriptions succeed.
4. Send the built-in test notification from iPhone.
5. Send short and long notifications from at least three real apps.
6. Modify a notification when the source app supports it.
7. Dismiss one notification on iPhone.
8. Exercise positive/negative actions when labels are supplied.

Pass criteria:

- Fragmented ANCS attributes are assembled correctly.
- Add/modify uses one history row per ANCS UID.
- Removal marks the iOS history row dismissed.
- Available action labels work from the watch.
- Third-party icons remain generic when App Store Icon Lookup is disabled.

## 6. Health To Apple Health

1. Grant Apple Health write access for steps, heart rate, active energy, distance, resting heart rate, VO2 max, and flights as requested.
2. Produce passive health data on the watch.
3. Run Sync health & contacts.
4. Confirm the watch receives `Saved to Apple Health` acknowledgements.
5. Record Apple Health totals.
6. Disconnect/reconnect and sync again without generating new activity.
7. Restart both apps and repeat.

Pass criteria:

- Heart-rate samples arrive with plausible timestamps and ranges.
- Daily cumulative watch metrics are transmitted as deltas.
- Reconnect and process restart do not duplicate daily totals.
- Denied Health permission produces a failure acknowledgement, not a false success state.

## 7. Contacts

1. Test full access, limited access on iOS 18+, and denied access.
2. Run a full sync.
3. Add, edit, and delete one contact, then run incremental sync.
4. Restart the watch companion.

Pass criteria:

- Full sync uses 20-contact batches and clears stale watch contacts on batch one.
- Incremental sync sends only actual changes.
- Denied permission is reported on the watch.
- The compact contact subset survives watch-app restart.
- Local watch contacts are excluded from Android backup.

## 8. Calls

1. Place one incoming and one outgoing call on the physical iPhone.
2. Observe ringing/connecting, connected, and ended transitions.

Pass criteria:

- State changes appear on both devices once per call.
- The UI uses generic incoming/outgoing labels when iOS does not provide caller identity.
- No answer/reject control is offered for cellular calls.

## 9. Apple Music

1. Deny Music access and confirm the app shows permission-needed state.
2. Grant Music access.
3. Start a library/Apple Music song in the Music app.
4. Confirm title, artist, artwork, progress, and playback state on both devices.
5. Test play/pause and next from the watch.
6. Play Spotify or another audio app.

Pass criteria:

- Music controls affect the Music app through `systemMusicPlayer`.
- Third-party audio is not misrepresented as supported.
- Media clears on both devices when Music has no current item.

## 10. Background And Reconnect

### Smoke run: 30 minutes

- Lock/unlock iPhone.
- Let the watch UI close while `BridgeService` remains active.
- Sleep/wake the watch screen.
- Walk out of range and return.
- Trigger a notification and health sync after reconnect.

### Soak run: 24 hours

- Leave both devices in ordinary use.
- Record battery usage, disconnect count, reconnect time, and missed notifications.

Pass criteria:

- Wear OS shows the low-importance foreground service notification.
- Android 14 reports both connected-device and health foreground-service roles after sensor permission is granted.
- Reconnect creates a fresh encrypted session without reinstalling or clearing data.
- iOS CoreBluetooth restoration resumes advertising after relaunch.
- No crash, stale secure state, or five-minute session expiry occurs.

## 11. Release Checks

- App icons render under iOS and Wear OS masks.
- iOS privacy manifest is included in the built app.
- Android backup and cleartext traffic are disabled.
- Release builds are signed with production credentials.
- No debug-only developer controls appear in the iOS release build.
- Onboarding states the Android bootstrap requirement before pairing begins.

## Failure Triage

Bond fails:

- Remove the bond from iPhone and watch, restart Bluetooth, and retry within one meter.
- Confirm the watch has `BLUETOOTH_CONNECT` and `BLUETOOTH_SCAN` permission.

App handshake fails:

- Verify raw 65-byte uncompressed P-256 public keys.
- Verify HKDF salt `WearOS_iOS_Bridge_Salt` and info `Handshake_Session`.
- Rebuild both apps from the same revision.

ANCS service is missing:

- Confirm the system bond completed before ANCS GATT discovery.
- Enable Share System Notifications in iPhone Bluetooth settings.
- Check whether the OEM watch exposes restrictions for non-Android phone bonds.

Health duplicates:

- Compare the watch's persisted daily baseline with Health Services' cumulative daily value.
- Confirm the baseline advances only after a successful Apple Health acknowledgement for the same sync ID.

Large transfer stalls:

- Capture negotiated MTU and each frame length.
- Confirm `peripheralManagerIsReady(toUpdateSubscribers:)` resumes the iOS queue.
- Confirm Android retries no more than three times per failed frame.

# Poco F5 Smart TV Remote Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build and package an Android APK in Flutter + Kotlin for Xiaomi Poco F5 that auto-discovers Android TVs on Wi-Fi, pairs via 6-char PIN, controls all remote functions + 4 main app shortcuts, and provides Poco F5 IR blaster fallback.

**Architecture:** Pure Dart handles protocol framing, protobuf codecs (`OuterMessage` & `RemoteMessage`), pairing SHA-256 verification, SSDP/DIAL XML parsing, IR pulse tables, app shortcuts state, and the OLED Dark / Light UI. Thin native Kotlin plugins handle Android `NsdManager` + SSDP multicast discovery, RSA-2048 TLS mutual-auth sockets (`6467`/`6466`), and `ConsumerIrManager` IR transmission.

**Tech Stack:** Flutter `3.50.2`, Dart `3.14.2`, Kotlin / Android SDK 36, Gradle `9.9.3`, `crypto`, `shared_preferences`, `org.bouncycastle:bcpkix-jdk18on` (for self-signed X.509 cert generation in Kotlin).

**Spec:** `docs/superpowers/specs/2026-12-08-tv-remote-design.md`

## Global Constraints
- Minimum touch target size `48x48dp`; `8dp` spacing grid; `SafeArea` on all edges.
- Vector/Material icons only (zero emoji structural icons); haptic feedback on button press.
- Both `theme` (Light) and `darkTheme` (OLED Dark `#0B0E14` default) provided in `MaterialApp`.
- Android permissions declared in `AndroidManifest.xml`: `INTERNET`, `ACCESS_NETWORK_STATE`, `ACCESS_WIFI_STATE`, `CHANGE_WIFI_MULTICAST_STATE`, `TRANSMIT_IR`, `VIBRATE`.
- Every protocol/codec/parser module must be developed TDD (failing test -> minimal implementation -> passing test).

## Review Focus
1. **Partial / Split TCP Frames:** A single `Socket` read may deliver half a varint length or two concatenated messages; `FrameBuffer` must reassemble cleanly without dropping or corrupting packets.
2. **RSA Modulus Leading Zero Sign Byte:** Java `BigInteger.toByteArray()` prepends `0x00` when the MSB is `1`; SHA-256 pairing hash requires unsigned big-endian bytes without leading zero sign padding.
3. **Pairing PIN Validation:** Non-hex, wrong length (`!= 6`), or mismatched `hash[0]` must fail cleanly with a clear user message before sending `Secret` to the TV.
4. **Idle Ping Heartbeat:** Failing to reply to `RemotePingRequest` causes Android TV to close port `6466` after ~15s; incoming ping requests must immediately emit `RemotePingResponse` with matching `val1`.
5. **Poco F5 Safe Area & Small Width (`360dp-393dp`):** All 4 app shortcuts, D-Pad, Vol/Ch, and utility bar must fit cleanly or scroll without overflow on portrait mobile screens and landscape orientation.

---

### Task 1: Scaffold Flutter Project & Android Manifest / Dependencies
**Files:**
- Create: `pubspec.yaml`
- Modify: `android/app/src/main/AndroidManifest.xml`
- Modify: `android/app/build.gradle.kts`

- [ ] **Step 1:** Run `flutter create --org com.mitvremote --project-name tv_remote_app --platforms android .` inside `C:\Users\Administrator\.gemini\antigravity\scratch\tv_remote_app`.
- [ ] **Step 2:** Add `crypto` and `shared_preferences` to `pubspec.yaml`, add `org.bouncycastle:bcpkix-jdk18on:1.78.1` to `android/app/build.gradle.kts`, and add required permissions (`INTERNET`, `ACCESS_WIFI_STATE`, `ACCESS_NETWORK_STATE`, `CHANGE_WIFI_MULTICAST_STATE`, `TRANSMIT_IR`, `VIBRATE`) + `uses-feature android.hardware.consumerir required="false"` to `AndroidManifest.xml`.
- [ ] **Step 3:** Run `flutter pub get` and verify `flutter test` runs the template test cleanly.

### Task 2: Protobuf Wire & Varint Frame Codec (TDD)
**Files:**
- Create: `lib/protocol/proto_wire.dart`
- Test: `test/protocol/proto_wire_test.dart`

- [ ] **Step 1:** Write failing tests for `encodeVarint`, `decodeVarint`, `FrameSplitter` (partial varint, split payload, multiple concatenated frames), and protobuf field/tag helpers (`writeVarintField`, `writeBytesField`, `writeStringField`, `readFields`).
- [ ] **Step 2:** Run `flutter test test/protocol/proto_wire_test.dart` -> confirm RED.
- [ ] **Step 3:** Implement `lib/protocol/proto_wire.dart`.
- [ ] **Step 4:** Run `flutter test test/protocol/proto_wire_test.dart` -> confirm GREEN.

### Task 3: Android TV Pairing (`OuterMessage`) & Remote (`RemoteMessage`) Codecs (TDD)
**Files:**
- Create: `lib/protocol/polo_codec.dart`
- Create: `lib/protocol/remote_codec.dart`
- Test: `test/protocol/polo_codec_test.dart`
- Test: `test/protocol/remote_codec_test.dart`

- [ ] **Step 1:** Write failing tests for `PoloCodec` (`encodePairingRequest`, `encodeOptions`, `encodeConfiguration`, `encodeSecret`, `decodeOuterMessage`, `computePairingSecretHash` including unsigned modulus stripping and PIN `hash[0]` validation).
- [ ] **Step 2:** Write failing tests for `RemoteCodec` (`encodeRemoteConfigure`, `encodeRemoteSetActive`, `encodePingResponse`, `encodeKeyInject`, `encodeAppLinkLaunch`, `encodeImeBatchEdit`, `decodeRemoteMessage` covering `remoteConfigure`, `remoteSetActive`, `remoteStart`, `remotePingRequest`, `remoteSetVolumeLevel`, `remoteImeKeyInject`).
- [ ] **Step 3:** Run both test files -> confirm RED.
- [ ] **Step 4:** Implement `polo_codec.dart` and `remote_codec.dart`.
- [ ] **Step 5:** Run `flutter test` -> confirm GREEN.

### Task 4: Discovery Parser, App Shortcuts Store & Xiaomi IR Patterns (TDD)
**Files:**
- Create: `lib/protocol/discovery_parser.dart`
- Create: `lib/protocol/ir_patterns.dart`
- Create: `lib/models/app_shortcut.dart`
- Test: `test/protocol/discovery_parser_test.dart`
- Test: `test/models/app_shortcut_test.dart`

- [ ] **Step 1:** Write failing tests for `parseSsdpHeaders`, `parseDialDeviceXml` (extracting `friendlyName`, `manufacturer`, `modelName`), `mergeDiscoveredDevices` deduplication, `IrPatterns.xiaomiTv` lookup, and `AppShortcutSlot` defaults (YouTube, Netflix, Disney+ Hotstar, Prime Video) + JSON round-trip.
- [ ] **Step 2:** Run tests -> confirm RED.
- [ ] **Step 3:** Implement `discovery_parser.dart`, `ir_patterns.dart`, and `app_shortcut.dart`.
- [ ] **Step 4:** Run tests -> confirm GREEN.

### Task 5: Native Android Kotlin Bridges (Discovery, TLS Cert & Sockets, IR Blaster)
**Files:**
- Create: `android/app/src/main/kotlin/com/mitvremote/tv_remote_app/TlsCertManager.kt`
- Create: `android/app/src/main/kotlin/com/mitvremote/tv_remote_app/TlsSocketBridge.kt`
- Create: `android/app/src/main/kotlin/com/mitvremote/tv_remote_app/DiscoveryManager.kt`
- Create: `android/app/src/main/kotlin/com/mitvremote/tv_remote_app/IrBlasterBridge.kt`
- Modify: `android/app/src/main/kotlin/com/mitvremote/tv_remote_app/MainActivity.kt`

- [ ] **Step 1:** Implement `TlsCertManager` (RSA-2048 self-signed cert cached in `filesDir`, unsigned modulus/exponent extraction, permissive `X509TrustManager` for local TV pairing + server cert key extraction).
- [ ] **Step 2:** Implement `TlsSocketBridge` (`MethodChannel` + `EventChannel` for pairing `6467` and remote `6466` async read/write/close).
- [ ] **Step 3:** Implement `DiscoveryManager` (`WifiManager.MulticastLock` + `NsdManager` for `_androidtvremote2._tcp.` + UDP SSDP `M-SEARCH` + HTTP `/ssdp/device-desc.xml` fetch).
- [ ] **Step 4:** Implement `IrBlasterBridge` (`ConsumerIrManager` `hasIrEmitter` + `transmit`) and register all channels in `MainActivity.kt`.

### Task 6: Remote Controller State & UI Implementation (OLED Dark + Light, 4 App Shortcuts)
**Files:**
- Create: `lib/state/remote_controller.dart`
- Create: `lib/theme/app_theme.dart`
- Create: `lib/ui/remote_screen.dart`
- Create: `lib/ui/widgets/app_shortcuts_row.dart`
- Create: `lib/ui/widgets/dpad_control.dart`
- Create: `lib/ui/widgets/discovery_pairing_sheet.dart`
- Create: `lib/ui/widgets/utility_sheets.dart`
- Modify: `lib/main.dart`
- Test: `test/ui/remote_screen_test.dart`

- [ ] **Step 1:** Write failing widget tests verifying: top bar displays TV status + `Wi-Fi / IR` toggle + Power button, 4 main app shortcut buttons render (`YouTube`, `Netflix`, `Disney+`, `Prime Video`) and trigger launch callbacks, D-Pad & Vol/Ch buttons render with `>=48dp` targets, and tapping Keyboard opens the text input sheet.
- [ ] **Step 2:** Run `flutter test test/ui/remote_screen_test.dart` -> confirm RED.
- [ ] **Step 3:** Implement `remote_controller.dart`, `app_theme.dart`, UI widgets, and `main.dart`.
- [ ] **Step 4:** Run full `flutter test` -> confirm GREEN.

### Task 7: Final Verification & Android APK Build
- [ ] **Step 1:** Run `flutter analyze` -> zero errors/warnings.
- [ ] **Step 2:** Run `flutter test` -> all unit & widget tests pass.
- [ ] **Step 3:** Run `flutter build apk --debug` (and `flutter build apk --release`) -> verify `.apk` artifact generated cleanly under `build/app/outputs/flutter-apk/`.

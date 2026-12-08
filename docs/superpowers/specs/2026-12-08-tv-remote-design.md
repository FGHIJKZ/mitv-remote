# Poco F5 Smart TV Remote — Design Specification

**Date:** 2026-12-08
**Project Path:** `C:\Users\Administrator\.gemini\antigravity\scratch\tv_remote_app`
**Target Phone:** Xiaomi Poco F5 (Android, Wi-Fi + hardware IR blaster)
**Verified Target TV:** Xiaomi `MiTV-MOOQ1` (Android TV Remote v2 on ports `6467`/`6466`, DIAL/SSDP on `8008`)

## 1. Intent & Goals
- Replace the physical TV remote completely on a Poco F5 mobile phone.
- Auto-discover Android TVs / Xiaomi Smart TVs on the same Wi-Fi network without requiring manual IP configuration.
- Pair once via 6-character PIN displayed on the TV, then auto-reconnect on future launches.
- Provide 4 prominent main-app shortcut buttons directly on the remote screen (YouTube, Netflix, Disney+ Hotstar, Prime Video, customizable from presets/URL).
- Include Poco F5 hardware IR blaster fallback (`ConsumerIrManager`) for Power / Volume / Navigation when the TV is in deep sleep or Wi-Fi is unreachable.

## 2. Non-Goals
- No cloud relay or external server; all communication stays on the local Wi-Fi LAN or direct IR line-of-sight.
- No voice-audio streaming (`RemoteVoiceBegin`/`Payload`) in v1; use keyboard text input (`RemoteImeBatchEdit`) + `KEYCODE_SEARCH` instead.

## 3. Architecture
- **UI & State (`Flutter 3.50.2`, Dart `3.14.2`)**:
  - Material 3 with OLED Dark theme primary (`#0B0E14` background, `#141923` cards, `#1E2636` controls, `#F8FAFC` foreground, `#22C55E` connected, `#EF4444` power/alert, `#38BDF8` accent) + full Light theme parity.
  - Minimum `48x48dp` touch targets, `8dp` spacing rhythm, `SafeArea` compliance, SVG/Material vector icons only (no emoji icons), haptic feedback on taps.
- **Wi-Fi Discovery & Android TV Remote v2 (`Dart` / `Kotlin` bridge)**:
  - **Discovery**: Native Android `NsdManager` (`_androidtvremote2._tcp.`) + SSDP multicast (`239.255.255.250:1900`) + manual IP entry fallback, merged into a deduplicated discovered-TV list with friendly name, manufacturer/model, and IP.
  - **Certificates & TLS**: Self-signed RSA-2048 X.509 client certificate generated once and persisted locally; `SSLSocket` / `SecureSocket` trusting TV certificate and extracting both client and server RSA `(modulus, exponent)`.
  - **Pairing (Port `6467`)**: `OuterMessage` (`polo.proto`) varint-framed exchange (`PairingRequest` -> `Options` 6-hex input -> `Configuration` -> PIN validation `SHA-256(clientMod || clientExp || serverMod || serverExp || pin[2..6])`, verify `hash[0] == pin[0..2]` -> `Secret` -> `SecretAck`).
  - **Remote Session (Port `6466`)**: `RemoteMessage` (`remotemessage.proto`) varint-framed exchange (`RemoteConfigure` -> `RemoteSetActive` -> `RemoteStart`), automatic `RemotePingRequest` -> `RemotePingResponse` heartbeat, `RemoteKeyInject` (`SHORT` / `START_LONG` / `END_LONG`), `RemoteAppLinkLaunchRequest` for the 4 app shortcuts, `RemoteImeBatchEdit` for keyboard input, and state listeners for volume/mute/current app.
- **Poco F5 IR Fallback (`Kotlin ConsumerIrManager`)**:
  - Exposed to Flutter via `MethodChannel('tv_remote/ir')` (`hasIrEmitter()`, `transmit(frequency, pattern)`).
  - Preloaded Xiaomi TV IR signal table for Power, Vol+, Vol-, Mute, Up, Down, Left, Right, OK, Back, Home.

## 4. Screen Layout (Single-Handed Living-Room Ergonomics)
1. **Top Bar**: Discovered TV pill (tap to scan/switch/pair TVs) + connection status dot + `Wi-Fi | IR` mode toggle + Power button (`#EF4444`).
2. **4 Main App Shortcuts Row**: 4 large tactile cards (`YouTube`, `Netflix`, `Disney+`, `Prime Video`) — tap launches via `RemoteAppLinkLaunchRequest`; long-press lets user pick another preset (TrueID TV, Viu, Bilibili, Spotify, Max, or custom URL).
3. **Navigation Core**: Circular D-Pad (`Up`, `Down`, `Left`, `Right`, `OK` center) with press-and-hold repeat (`START_LONG`/`END_LONG`), flanked by `Back`, `Home`, `Menu/Settings`, `Source/Input`.
4. **Volume, Channel & Media Controls**: `Vol + / -`, `Mute`, `Ch + / -`, `Rew`, `Play/Pause`, `Fwd`.
5. **Bottom Utility Bar**: Keyboard input button (opens text modal -> `RemoteImeBatchEdit`), Number Pad button (opens 0-9 modal), Search (`KEYCODE_SEARCH`).

## 5. Verification Plan
- Unit tests (TDD) for: protobuf varint codec, `OuterMessage` & `RemoteMessage` encoding/decoding, SHA-256 pairing hash & PIN pre-validation, SSDP XML/header parsing & discovery deduplication, app shortcut persistence/customization, and IR pattern frame encoding.
- Widget tests for: Remote screen layout (4 app shortcut buttons, D-Pad, Wi-Fi/IR toggle, keyboard/numpad modals, pairing PIN dialog).
- `flutter analyze`, `flutter test`, and `flutter build apk --debug` (and `--release` if signing configured or debug APK ready for sideload/`adb install`) verified clean with zero errors.

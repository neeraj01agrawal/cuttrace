# CutTrace

iPhone-first Flutter app: turn a photo into a clean SVG cut file for Cricut
and laser engravers. Everything runs on the phone; there is no server.

## Flow

1. **Home**: saved designs, "New design from a photo", free saves left.
2. **Pick a photo** from Photos or the camera.
3. **Pick a machine**: Cricut (bold shapes, no tiny pieces, inches) or
   laser (finer detail, millimetres).
4. **Automatic clean-up**: background removal, black-and-white shapes,
   speck removal, pin-hole filling, smoothing.
5. **Simple fixes**: Detail slider (bold to fine), Thicken slider, Eraser
   (with brush size and undo), Keep background, Invert.
6. **Save**: choose the width (height follows), then the SVG is saved to
   My designs and the share sheet opens (Save to Files, AirDrop, other apps).
7. **Paywall** after 3 free saves: $7.99/month or $39.99/year.

## Where things live

| Part | File |
| --- | --- |
| Machine defaults (speck size, smoothing, units) | `lib/models/machine.dart` |
| Clean-up steps | `lib/pipeline/cleanup.dart`, `lib/pipeline/pipeline.dart` |
| Background removal (Apple Vision, iOS 17+) | `lib/pipeline/background.dart`, `ios/Runner/SubjectMaskChannel.swift` |
| **Tracing (pending)** | `lib/pipeline/tracer.dart` |
| SVG file with real-world size | `lib/pipeline/svg_writer.dart` |
| 3 free saves (kept in the Keychain, so reinstalling doesn't reset them) | `lib/services/save_quota.dart` |
| RevenueCat | `lib/services/purchases_service.dart`, `lib/screens/paywall_screen.dart` |
| Screens | `lib/screens/` |

## Tracing: waiting on the quality test

The app currently uses `BasicTracer`, a simple Dart stand-in that follows
pixel edges and straightens them. It works end to end, but curves are made of
short straight lines. When the quality test reports:

- **Go**: add `VtracerTracer` (vtracer compiled for iOS, called over FFI),
  put the best settings into `TraceSettings.cricut` / `TraceSettings.laser`,
  and switch the `Tracer` provider in `lib/main.dart`.
- **No-go**: keep the stand-in (or the alternative the test recommends) and
  tune it.

Every spot to change is marked `PENDING` in the code.

## Setup

1. **App Store Connect**: create two auto-renewing subscriptions in one
   group, $7.99 monthly and $39.99 yearly.
2. **RevenueCat**: add the iOS app, import both products, create the
   entitlement `pro` with both products attached, and make the current
   offering hold a Monthly and an Annual package.
3. Run with the public iOS key:
   ```
   flutter run --dart-define=REVENUECAT_IOS_KEY=appl_xxxxxxxx
   ```
   Without a key the app still runs; the paywall says purchases aren't set up.
4. Before release: replace `AppConfig.privacyUrl` in `lib/config.dart` with
   a real privacy policy page, set the bundle id and signing team in Xcode,
   and add an app icon.

## Tests

```
flutter test
```

Covers each clean-up step, the stand-in tracer, SVG sizes, free-save rules,
and the screens (photo to clean-up to save, and the paywall when saves run out).

# SirSir Travel Morocco v2.8.0 — Release Notes

**Release version:** `2.8.0+12`  
**Acceptance date:** 2026-12-25  
**Source branch:** `main`  
**Accepted source commit:** `9daccfa475f612fac976cd2a7feb00fe927cc4ad`

## Acceptance status

The owner installed the Android APK on a physical Android phone and reported that all app functions they tested worked well. This is the owner's acceptance of v2.8.0 for use.

The acceptance is supported by the automated checks listed below. It does not claim that every device, external service, or production integration has been exhaustively tested.

## Highlights

- Moroccan travel information and destination discovery.
- Travel dashboard with weather, prayer-time, and marine information where source data is available.
- Arabic, English, French, and Spanish interfaces, including RTL/LTR layouts.
- Transport information and links to official providers.
- Morocco 2030 candidate venue information, clearly distinguished from confirmed final allocations.
- Booking-related screens and guest-mode access.

## CI and QA evidence

The following checks passed on the post-merge `main` revision:

- Android release build, Flutter analysis and tests, APK signature verification, and AAB build.
- Firestore security-rules tests.
- Flutter Web Visual QA: report result `passed`, no browser errors, and no overflow warnings in the captured 390×844 and 1440×1000 viewports.
- Android Emulator smoke test passed on the exact PR head before merge. It booted the emulator, installed the app, and passed the guest-home integration assertion.

The emulator smoke test is a guest-home launch test, not a full end-to-end test of Firebase production, live APIs, maps, or every screen.

The marine-hour screenshots in Web Visual QA use deterministic visual-test fixtures. They are not evidence that live marine API data was available during that screenshot run.

## Android artifact

- ABI: `arm64-v8a`
- APK size: `62,466,125 bytes`
- SHA-256: `3a88cde21008799a24314dae4f8c8e37676ad4b467bbcaef580b5a5d52213f34`
- APK signature: Android APK Signature Scheme v2 verified successfully.
- GitHub Actions run: [Android Build #889](https://github.com/apindulo-code/sirsir-travel-morocco/actions/runs/51822371535)
- APK artifact: [Download from GitHub Actions](https://github.com/apindulo-code/sirsir-travel-morocco/actions/runs/51822371535/artifacts/17863526210)

## Web QA artifact

- GitHub Actions run: [Flutter Web Visual QA #333](https://github.com/apindulo-code/sirsir-travel-morocco/actions/runs/51822371521)
- Artifact: [Visual QA screenshots and report](https://github.com/apindulo-code/sirsir-travel-morocco/actions/runs/51822371521/artifacts/17861969105)

## Known verification boundaries

- Physical-device acceptance is based on the owner's report; no independent remote access to the phone was used.
- Live external API availability can vary by location, network, provider limits, and time.
- The emulator smoke test covers guest-home launch only.
- The Web QA marine fixtures are deterministic test data, not live observations.
- Booking records in the app are not transport tickets or confirmed seats with a carrier; ticket purchase must be completed through the relevant official provider.
- This document records acceptance and build evidence. It does not itself publish a public GitHub Release or create a version tag.

## Scope and safeguards

No production deployment, Firebase or Cloudflare IAM change, billing change, or secret change was made as part of this acceptance. Previously protected releases were not modified.

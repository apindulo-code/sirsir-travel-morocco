# V2.0.0 Release Checklist

## Scope and source
- Candidate branch: `feature/ui-ux-overhaul-v2`
- Candidate commit at review: `e6c7e543875054a5e962cb3e5e5a7159e6583c92`
- Pull request: [#55](https://github.com/apindulo-code/sirsir-travel-morocco/pull/55)
- This checklist records evidence available before final release. It does not convert unperformed checks into passes.

## Automated validation

| Check | Status | Evidence / notes |
|---|---|---|
| Flutter Analyze | PASS (reported by PR validation) | PR #55 validation summary records Flutter Analyze passed. |
| Flutter Tests | PASS (reported by PR validation) | PR #55 validation summary records Flutter Tests passed. |
| Firestore Rules Tests | PASS | [Run 48811265509](https://github.com/apindulo-code/sirsir-travel-morocco/actions/runs/48811265509) |
| Android APK build | PASS — debug build | [Run 48811265500](https://github.com/apindulo-code/sirsir-travel-morocco/actions/runs/48811265500). Artifact is a CI build, not evidence of a signed production APK. |
| Flutter Web build | PASS | Included in Visual QA workflow run [48811265515](https://github.com/apindulo-code/sirsir-travel-morocco/actions/runs/48811265515). |
| Playwright Visual QA | PASS | [Run 48811265515](https://github.com/apindulo-code/sirsir-travel-morocco/actions/runs/48811265515); PR summary reports no browser errors or overflow warnings. |
| Destination image HTTP checks | PASS for tested set | PR validation summary reports HTTP 200 for the four newly added V2 destination photos. |
| Three requested visual bindings | PASS — source-level verified | `hassan_tower.jpg`, `jemaa_elfna.jpg`, and `hercules_caves.jpeg` exist and their exact asset paths are assigned in `lib/data/tourist_places_data.dart`. |

## Localization and legal safeguards
- Four supported locale codes are present: Arabic (`ar`), English (`en`), French (`fr`), Spanish (`es`).
- Widget tests exercise all four locales in the Morocco 2030 fan hub and stadium labels. This is not evidence of exhaustive end-to-end testing of every screen in all four languages.
- The booking flow retains an explicit demo disclaimer: booking details are local/demo only, are not sent to a transport company, and do not issue a valid ticket.
- Destination photo attributions and license identifiers are recorded in `assets/images/CREDITS.md`; the V2 source photographs are Wikimedia Commons images. The listed in-app SVG artwork is identified as original project artwork.

## Manual / device verification
- Physical-device testing of this V2.0 candidate: NOT VERIFIED in the available CI evidence. A successful emulator/web workflow is not a substitute for an owner-run test on a physical phone.
- Before public distribution, install the exact release candidate on a physical Android device and verify launch, discovery imagery, booking disclaimer, navigation, and all four language settings.

## Release gates still outstanding
- Physical-device sign-off for this V2.0 candidate.
- Final release-mode APK/AAB and SHA-256 generated from the exact release commit.
- Published Git tag and GitHub Release with the final binary attached.

Do not describe V2.0 as fully release-ready until the outstanding gates above are completed.

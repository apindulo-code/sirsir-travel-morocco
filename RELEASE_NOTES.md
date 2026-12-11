# SirSir Travel Morocco V2.0 — Release Notes

## Highlights
- Redesigned home screen with an expanded Moroccan brand header and a swipeable destination photo carousel.
- Combined travel information and current weather into a single dashboard card.
- Added a transport panorama covering rail, urban transit, air travel, and coach travel entry points.
- Added a unified Morocco 2030 fan-hub entry point and a visual six-stadium radar, with stadium detail views, map actions, source links, and explicit candidate-status wording.
- Added and bound licensed destination photography for Bab Bou Jeloud, Cap Spartel, Agadir Kasbah, and Merzouga.
- Bound the following destination images in the discovery data:
  - Hassan Tower — `assets/images/destinations/hassan_tower.jpg`
  - Jemaa el-Fna — `assets/images/destinations/jemaa_elfna.jpg`
  - Hercules Caves — `assets/images/destinations/hercules_caves.jpeg`
- Extended asset-integrity tests and Playwright screenshots for the home and discovery screens.
- Updated image credits and source-license records.

## Booking transparency
The booking flow remains a demonstration. It states that local demo booking details are not sent to a transport company and do not create a valid travel ticket.

## Image provenance
Destination photographs are documented in `assets/images/CREDITS.md` with source pages, authors, and applicable licenses. The V2 photographs listed there are Wikimedia Commons sources. Original vector illustrations are identified separately as project artwork.

## Validation snapshot
The PR #55 validation summary records Flutter Analyze and Flutter Tests as passed. Android debug APK build, Firestore rules tests, and Flutter Web Playwright Visual QA completed successfully in their linked GitHub Actions runs. Physical-device verification of this V2.0 candidate and a signed release-mode binary remain separate release gates.

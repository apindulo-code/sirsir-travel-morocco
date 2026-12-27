# Destination photo assets

All photographs in this directory are bundled locally by Flutter through the
`assets/images/` declaration in `pubspec.yaml`. The app does not need to
download these destination photographs at runtime.

## Optimized WebP destination photos

| File |
|---|
| `oued-laou.webp` |
| `al-hoceima.webp` |
| `stehat.webp` |
| `chefchaouen.webp` |
| `tangier.webp` |
| `tetouan.webp` |
| `asilah.webp` |

## JPEG destination photos

| File | Destination |
|---|---|
| `ait_benhaddou.jpg` | Aït Benhaddou |
| `essaouira.jpg` | Essaouira |
| `volubilis.jpg` | Volubilis |
| `ouzoud.jpg` | Ouzoud Falls |
| `merzouga.jpg` | Merzouga / Erg Chebbi |
| `dakhla.jpg` | Dakhla Bay |
| `hassan_ii_mosque.jpg` | Hassan II Mosque, Casablanca |
| `hassan_tower.jpg` | Hassan Tower, Rabat |
| `jemaa_elfna.jpg` | Jemaa el-Fnaa, Marrakech |
| `cabo_negro.jpg` | Cabo Negro |
| `ras_el_maa.jpg` | Ras El Maa, Chefchaouen |

## JPEG (extended) destination photos

| File | Destination |
|---|---|
| `hercules_caves.jpeg` | Hercules Caves, Tangier |

## Asset integrity and attribution

The destination asset integrity test loads and decodes every listed image from
Flutter's asset bundle. It also verifies the six newly connected destination
records against their exact asset paths.

Photographer/author, source-page and license details are maintained in
[`../CREDITS.md`](../CREDITS.md). That register currently contains attribution
records for the assets whose source metadata has been documented. Do not infer
or add author/license details for other files without verifying their original
source.

The uploader/conversion workflow is documented in
[`../../scripts/upload_assets.py`](../../scripts/upload_assets.py); it is not
required to build the app when the committed assets are present.

## Stadium photos

| File | Stadium |
|---|---|
| `stadium_moulay_abdellah_rabat.jpg` | Prince Moulay Abdellah Stadium, Rabat |
| `stadium_adrar_agadir.jpg` | Adrar Stadium, Agadir |
| `stadium_fes.jpg` | Fes Stadium |

These three photographs are sourced from Wikimedia Commons and are licensed
under CC BY-SA 4.0. Their original authors and source pages are documented in
[`../CREDITS.md`](../CREDITS.md). The committed app assets retain the existing
destination filenames and image usage.
The Hassan II Stadium at Ben Slimane intentionally has no photograph.

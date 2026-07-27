# Driver Provenance

This repository includes the ASUS Precision Touchpad driver files required for offline repair on systems using `HID\ELAN1203&COL02`.

The files were exported from a working Windows installation after installing the ASUS Precision Touchpad package provided through Windows Update / Microsoft Update Catalog. They are ASUS-signed driver files.

## Bundled Files

| File | SHA-256 |
|---|---|
| `driver/AsusPTPFilter.cat` | `3D21AD49CAEED760E578877BB43CBF539B7530F1DACC85FA89D133CF6A2F8814` |
| `driver/AsusPTPFilter.inf` | `BF18060A3EF4BA6F33A1511B7C09F2F994D3475A70CCE0E5799E39B57A3F3098` |
| `driver/AsusPTPFilter.sys` | `6DDB45BB99F57514ED138D04403C4E1D39FBFECB9F533149DB5F42547590D2A7` |

The repair script verifies these hashes before attempting installation. It also verifies the Authenticode signature of the bundled catalog file.

## Prefer Official Sources?

If you do not want to use the bundled driver files, install the ASUS Precision Touchpad driver from one of these official sources instead:

| Source | Link |
|---|---|
| ASUS FX706HM support page | https://www.asus.com/supportonly/fx706hm/helpdesk_download/ |
| ASUS touchpad troubleshooting FAQ | https://rog.asus.com/us/support/faq/1042539/ |
| Microsoft Update Catalog | Search for `ASUSTek COMPUTER INC. HIDClass ASUS Precision Touchpad ELAN1203` |

This project is not affiliated with ASUS. The included driver files remain property of their respective owner.

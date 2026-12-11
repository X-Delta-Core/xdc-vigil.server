# Server images

The current 15 transparent hardware illustrations were generated for Vigil with OpenAI ImageGen.
Each prompt specified a photorealistic full object studio cutout, front and side visible on a transparent
background, cool neutral light and no text, backdrop or watermark. The asset name identifies the hardware.

The iMac, MacBook, laptop, desktop and phone show the Keel overview. The display edits used the
Keel repository's `docs/screenshots/01-overview.jpg` demonstration as the screen reference.
The edit prompt kept each device and transparent cutout, used the Keel hull mark and the real demonstration
layout as references, and recoloured the dashboard accent to `#C9A45C` and `#E2C385` over charcoal.
The phone uses the same demonstration cards in a stacked layout.

## Credits for the previous photo set

The 15 files in this folder (`cloud`, `container`, `desktop`, `imac`, `laptop`, `mac-mini`, `mac-pro`, `mac-studio`,
`macbook`, `mini-pc`, `nas`, `phone`, `raspberry-pi`, `unknown`, `vps`, one per machine type Keel reports in
`server.hardware.kind`) are the generated images described above. The table below credits the Unsplash photos of the
previous set, which these files replaced (same file names); `tools/server_photos.py` still describes how that set was
made. The photos came from
[Unsplash](https://unsplash.com) and are used under the [Unsplash License](https://unsplash.com/license)
(free to use, including commercially; no permission needed; photos may not be sold unaltered or used to
build a competing image service). Downloaded with the official download button on each photo page on
2026-12-08. Changed by `tools/server_photos.py` (the license allows changes): background removed with rembg
(isnet-general-use) and saved as a transparent 1024 px PNG without metadata; `vps`, `cloud`, `unknown` and
`container` are rounded, feathered crops of the photo (a data centre has no single machine to cut out).

| File | Photographer | Photo |
|---|---|---|
| `mac-mini.png` | Dmitry Mashkin | https://unsplash.com/photos/4Pxm-KB8R5U |
| `mac-studio.png` | Mediamodifier | https://unsplash.com/photos/qI9Rm2jIwSc |
| `mac-pro.png` | Declan Sun | https://unsplash.com/photos/SJ3QpCzloV0 |
| `imac.png` | Jay Wennington | https://unsplash.com/photos/n0nbOyb2XcE |
| `macbook.png` | Julian Hochgesang | https://unsplash.com/photos/psGV5KhidlY |
| `laptop.png` | Eddie Sennov | https://unsplash.com/photos/Tiy7aJwWPvc |
| `desktop.png` | Andrey Matveev | https://unsplash.com/photos/SoAtyb11-0A |
| `mini-pc.png` | Devan Morgan | https://unsplash.com/photos/AZcrU0-8QzU |
| `raspberry-pi.png` | Jainath Ponnala | https://unsplash.com/photos/jvHymbpto1E |
| `nas.png` | Claudio Schwarz | https://unsplash.com/photos/d53ZooI5TtM |
| `vps.png` | Kevin Ache | https://unsplash.com/photos/2JJ3wBHu4_0 |
| `container.png` | Kevin Ache (same photo as `vps.png`) | https://unsplash.com/photos/2JJ3wBHu4_0 |
| `cloud.png` | İsmail Enes Ayhan | https://unsplash.com/photos/lVZjvw-u9V8 |
| `phone.png` | Oscar Nord | https://unsplash.com/photos/8l9VxXI28tY |
| `unknown.png` | Domaintechnik | https://unsplash.com/photos/VHmBX7FnXw0 |

Notes (about the previous photo set):

- `vps`, `container` and `cloud` show a data centre because the real machine cannot be seen.
- `mini-pc` is a compact small-form-factor PC case: no free, real photo of an Intel NUC-style box was found.
- `mac-studio` shows the back of a Mac Studio.

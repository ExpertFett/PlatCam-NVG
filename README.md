# PlatCam NVG

**Night-vision mode for the DCS: Supercarrier LSO PLAT camera — and it works in VR.**

The Landing Signal Officer's PLAT (Pilot Landing Aid Television) camera in DCS
renders the same day or night, so a dark CASE III recovery is often a near-black
picture right when you need it most. **PlatCam NVG** adds a real
light-amplification (night-vision) pass to the PLAT feed: gain, shadow lift, and
a green phosphor look — so you can actually see the approach at night.

It's a true **in-engine** effect, not a ReShade/screen filter, which is why —
unlike every screen-space approach — it renders **correctly inside a VR headset**
and stays confined to just the PLAT picture. The rest of the LSO screen and the
game UI are untouched.

> Single-player / personal use. It modifies a core shader, so it will not pass
> multiplayer integrity check. Not affiliated with Eagle Dynamics.

---

## Install

1. Download the latest release zip from the [Releases](../../releases) page and
   extract it.
2. Double-click **`Install PlatCam NVG.bat`** and approve the UAC prompt.
3. Your DCS install is detected automatically. Pick a brightness, click
   **Install / Update**.
4. Launch DCS. **The first load is slow** — it's rebuilding the shader cache,
   not frozen. Let it finish.
5. At the carrier, enter the LSO station (**Left-Alt + F9**). The PLAT picture
   comes up as amplified night vision.

Too dim or too bright? Re-run the installer, move the slider, Install again.

**To uninstall:** double-click **`Uninstall PlatCam NVG.bat`** (or click the
Uninstall button in the installer window). It surgically removes just the patch
and restores the original shader — works even without the backup and won't undo
a DCS update.

No dependencies — pure PowerShell + WinForms, nothing to pre-install.

## After a DCS update

DCS replaces the shader during updates, which removes the effect. Just run the
installer and click **Install** again. The installer is update-safe: it
re-patches the *current* shader and never overwrites DCS's updated files with an
old copy.

## How it works

It patches exactly one stock shader — `Bazar/shaders/MissionEditor/gui.fx`,
DCS's master UI shader — adding a small branch that amplifies a UI element only
when that element carries the PLAT camera widget's unique stock color. Because
the PLAT feed is drawn by this shader (and DCS has a VR path through it), the
effect lands per-eye in the headset and nowhere else.

See [`docs/how-it-works.md`](docs/how-it-works.md) for the full technical write-up
of how this was found.

## Build from source

```powershell
powershell -ExecutionPolicy Bypass -File Tools\build_release.ps1 1.0
```
Stages the installer files and writes `dist\PlatCamNVG-v1.0.zip`.

## License

[MIT](LICENSE).

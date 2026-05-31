# How PlatCam NVG works (technical write-up)

The goal: a night-vision **amplification** of the DCS Supercarrier PLAT camera
that is **confined to the PLAT picture** and **works in a VR headset**. That
combination rules out every screen-space approach.

## Why ReShade / screen filters don't work

ReShade and similar post-processors operate on the final 2D backbuffer. To
confine an effect to the PLAT screen you mask a screen rectangle — but in VR
there is no fixed 2D screen. The PLAT panel is composited per-eye in 3D, so a
screen-space mask can't track it, and ReShade's effects frequently don't render
in the headset at all. Dead end for VR.

## Where the PLAT feed actually lives

The PLAT image is a render-to-texture (`LSOFINALTARGET`) drawn into a dxgui
`Static` widget (`PLATCamera` in `Mods/tech/Supercarrier/PLATCameraUI/
LSOStation.dlg`). A quick experiment — changing that widget's skin **color** in
the `.dlg` from its stock `0x00ffc0ff` to red — tints the live feed red. That
proves the feed is drawn as `texture * color` somewhere in the UI pipeline, and
that the widget's color reaches that shader.

## The shader

DCS's master UI shader is `Bazar/shaders/MissionEditor/gui.fx`. Its textured
pixel path ends in:

```hlsl
return correctGammaAndBrightness(diffuse * IN.Color);
```

That `diffuse * IN.Color` is the exact multiply that turned the feed red — so
**this shader draws the PLAT feed**, and `IN.Color` is the widget's color.
Crucially, `gui.fx` also has a dedicated `technique10 TargetVR` pass, i.e. it
runs per-eye in VR.

Other approaches that were ruled out first:
- Per-widget `setShaderEffect()` exists in dxgui, but the engine ignores custom
  effects on this RTT-backed widget (confirmed by instrumenting the Lua).
- Effect names map to shaders in compiled code, so a new named effect can't be
  registered.

## The patch

A color **multiply** can only darken/tint (output = pixel x color, 0..1) — it
can never *brighten*, which is the whole point of night vision. So we need a
shader branch. We add one to `gui.fx`, gated by the PLAT widget's stock color
so nothing else is affected:

```hlsl
float3 _amp = diffuse.rgb * IN.Color.rgb;
if (IN.Color.r < 0.05 && IN.Color.g > 0.95 && IN.Color.b > 0.70 && IN.Color.b < 0.80) {
    float _l = dot(diffuse.rgb, float3(0.2126, 0.7152, 0.0722));
    _l = pow(saturate(_l * GAIN), 1.0 / LIFT);   // amplify + lift shadows
    _amp = float3(0.23, 0.78, 0.26) * _l * BRIGHT; // P22 green phosphor
}
return correctGammaAndBrightness(float4(_amp, diffuse.a * IN.Color.a));
```

`GAIN`, `LIFT`, `BRIGHT` are filled in by the installer from the brightness
slider. The gate `R<0.05, G>0.95, B in 0.70..0.80` matches the PLAT widget's
stock color `0x00ffc0ff` and essentially nothing else in the UI.

## Installer notes

- The installer patches the **current** `gui.fx` (string insertion), so a DCS
  update that ships a new `gui.fx` is handled by simply re-running Install — it
  never overwrites an updated shader with a stale copy.
- DCS caches compiled shaders, so the installer clears `metashaders2`/`fxo`
  caches; the next launch rebuilds them (slow once).
- Modifying a core shader trips integrity check — single-player / IC-free
  servers only.

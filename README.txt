===========================================================================
  PlatCam NVG  -  Night vision for the DCS Supercarrier PLAT camera
===========================================================================

Adds a light-amplification (night-vision) mode to the LSO Landing Signal
Officer PLAT camera, so night recoveries are actually visible. It works on a
normal monitor AND in VR, and only the PLAT picture is affected - the rest of
the LSO screen and the game UI are untouched.

This is a true in-engine effect (not ReShade), so unlike screen filters it
works correctly inside a VR headset.


---------------------------------------------------------------------------
  INSTALL
---------------------------------------------------------------------------

1. Double-click  "Install PlatCam NVG.bat".
   Approve the UAC prompt (DCS is in Program Files, so admin is needed).

2. Your DCS install(s) are detected and ticked automatically.

3. Drag the Brightness slider (start around 12; higher = brighter).

4. Click "Install / Update".

5. Launch DCS. THE FIRST LOAD IS SLOW - it is rebuilding the shader cache,
   not frozen. Let it finish.

6. At the carrier, enter the LSO station (Left-Alt + F9). The PLAT picture
   comes up as amplified night vision.

Too dim or too bright? Re-run the installer, move the slider, Install again.


---------------------------------------------------------------------------
  UNINSTALL
---------------------------------------------------------------------------

Easiest: double-click  "Uninstall PlatCam NVG.bat", confirm. It removes the
patch and restores the original shader.

(Or open the installer and click the "Uninstall" button - same thing.)

The uninstall is surgical: it removes only our shader branch, so it works even
if files moved and it won't undo a DCS update. Next DCS launch is slow once
more while the cache rebuilds.


---------------------------------------------------------------------------
  IMPORTANT NOTES
---------------------------------------------------------------------------

- AFTER A DCS UPDATE: DCS replaces the shader during updates, which removes
  the effect. Just run the installer and click Install again. (The installer
  is update-safe - it re-patches the new shader, it does not overwrite DCS's
  updated files with an old copy.)

- MULTIPLAYER: this modifies a core shader, so it will fail integrity check.
  Use it in single-player or on servers that don't enforce IC. It does not
  give any gameplay advantage beyond what a real PLAT night camera provides.

- It only changes how the PLAT camera *looks*. No units, missions, or other
  files are touched.

- Fully reversible at any time via Uninstall.


Made for the DCS carrier-ops community. Not affiliated with Eagle Dynamics.

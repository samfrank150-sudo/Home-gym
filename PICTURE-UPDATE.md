# Version 0.3 — exercise position pictures

All 32 exercises in the bundled library now have original illustrated position references. Open an exercise from the whiteboard or workout preview to see its setup and movement/hold side by side. Choose **Enlarge picture** to pinch-zoom and pan. Images are bundled locally and work offline.

The dead bug and bird dog illustrations show the leg-only options already permitted by their written instructions; this is labeled explicitly. The optional opposite-arm reach remains described in the instructions. No exercise prescriptions or workout blocks were changed.

The pictures are visual references, not a target range of motion or clinician-certified technique assessments. The existing technique, comfort, modification and safety cues remain beside them. Every selected image was visually inspected; unclear cross-limb depictions were replaced with clearly labeled leg-only variations, and ambiguous arrows were removed.

## Source assets and provenance

- Files: `iOS/Resources/ExerciseImages/<exercise-id>.png` (32 images, approximately 40 MB total).
- Original illustrations created with the built-in image generation tool, not third-party copyrighted exercise photographs.
- Full prompt set and any edits: [illustration-prompts.json](library/illustration-prompts.json).
- Existing exercise IDs select their matching local image. Do not reuse an ID for a different movement. New custom exercise IDs may still supply the optional external `demonstration` link; arbitrary image files are not embedded into JSON imports.

## Verification

`python3 library/check_images.py` verifies every bundled exercise has exactly one full-resolution PNG. Both native CI and the device packaging workflow run this check. Swift core tests continue checking the unchanged six-week library and session logic. The native UI check verifies a picture is displayed, the enlargement screen opens, a pinch gesture works without disrupting navigation, and the normal workout/history/CSV flow still completes.

Latest source: `26c97814b9bb90ec93e759a218791f8754ca63bc`. [Device packaging run](https://github.com/samfrank150-sudo/Home-gym/actions/runs/47685527940). [Simulator check](https://github.com/samfrank150-sudo/Home-gym/actions/runs/47686817214). Both runs succeeded: all 11 core tests and the landscape UI flow passed, including picture display, enlargement, pinch gesture, return to instructions, session controls, history and CSV. Physical installation and viewing the new pictures on the user's iPhone remain pending.

The simulator test correction is commit `9636a306a87cc9bfd5ef87ac9fa49945c44b394d`; app source is identical to the packaged `26c9781` build. Installation download: [unsigned package](https://github.com/samfrank150-sudo/Home-gym/actions/runs/47685527940/artifacts/16002737943).

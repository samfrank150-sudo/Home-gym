# Strength library JSON v1

`home-gym-library.schema.json` is the exact JSON Schema (Draft 2020-12). `library-example.json` is a valid small example. The complete bundled program lives in `iOS/Resources/foundation-six-weeks.json`. Library data and exercise instructions are separate from Swift app logic. The original web PWA does not read these files.

## Import on iPhone

Save a complete JSON file to Files. In Home Gym, open **Workout library → Import library JSON**, select the file, review the program name and counts, then choose **Replace library**. Finish an active session first. Invalid files leave the existing library intact. The previous library is backed up locally; **Restore previous library** swaps back to it. **Export current library → Share library JSON** creates a portable backup. A code update is not needed for compatible future JSON imports.

## Exact field contract

Root required keys: `schemaVersion`, `program`, `exercises`, `workouts`. No extra keys or `null` values are accepted. Omit unused optional fields. Maximum file size: 2,000,000 bytes.

- `schemaVersion`: integer `1`.
- `program`: `id`, `name`, `weeks` (integer `6`), `isExample` (boolean), `notes`.
- `exercises`: reusable records with `id`, `name`, `equipment`, `primaryMuscles`, `movement`, `description`, `instructions`, `formCues`, `safety`, `alternativeIds`; optional `demonstration` with `type` (`image` or `video`) and an HTTPS `url`. Demonstrations are explicit external links, never automatically loaded media.
- `workouts`: `id`, `name`, `category`, `programWeek`, `suggestedDay`, `isOptional`, `strengthDurationSeconds`, `warmUp`, `blocks`, `notes`.
- Categories: `upper_body`, `lower_body`, `full_body`, `supplemental_core`.
- `warmUp`: `durationSeconds` (180–300), `exercises` (ordered items).
- Each block: `id`, `title`, `durationSeconds` (exactly 900), `exercises` (ordered items).
- Each item: `exerciseId`, `prescription`, `resistance`, optional `modification`.
- Prescription: `quantity` (integer 1–600), `unit` (`reps`, `seconds`, `steps`), `perSide` (boolean). Example: quantity 10, unit reps, perSide true displays `10/side`. For lateral walks, perSide means each direction.
- Resistance: `L` (4+ reps in reserve), `M` (2–3), `H` (1–2), `BW` (bodyweight). For bands, choose tension; for TRX, choose body angle. Holds use a comfortable effort and end before posture fails; rep-reserve categories are primarily for repetition-based sets.

All ID strings use 1–64 lowercase letters, digits, hyphens or underscores and start with a letter or digit. Array order defines exercise/block order. `suggestedDay` (1–5) describes the flexible session sequence, not consecutive weekdays or an automatic calendar assignment. `programWeek` is 1–6. Optional fields are optional only where the schema says so; text length and array limits are in the schema.

Version 0.3 also bundles position pictures matched by exercise ID. Keep IDs stable for the same movement; never reuse an existing ID for a different exercise. These local pictures are app resources, not image bytes inside a JSON export. New exercises without a bundled picture can use the optional external demonstration link.

## Timing rules

Upper/lower workouts have 2 × 900-second blocks and `strengthDurationSeconds: 1800`. Full body has 4 blocks and 3600 seconds. Supplemental core has 1 block and 900 seconds. Strength duration excludes the separate warm-up. The bundled warm-up lasts 240 seconds, then automatically advances into strength block 1. There are no individual exercise timers. Repeat each block circuit at a controlled pace with rest as needed. The warm-up exercises are gentle suggestions to repeat across the warm-up, not sequential countdowns.

The board and session clocks remain separate: Next block changes only the board; it can skip the warm-up. Strength/run/bike activity switches do not reset either clock. After the final block, continuous session tracking stays active until Finish. Activity-based `strength_seconds` in the CSV includes any warm-up time performed with Strength selected; it is not the prescribed strength-block duration.

## Cross-record rules beyond JSON Schema

The native importer additionally checks:

1. Exercise IDs are unique across the file; workout IDs are unique; block IDs are unique within a workout.
2. Every item and alternative points to a defined exercise ID. An exercise cannot name itself as its alternative.
3. Block durations add up to the declared strength duration and the category has the correct block count.
4. Unless `program.isExample` is true, each week has exactly one non-optional primary Upper workout on suggested day 1, Lower on day 2, Upper (including core) on day 3, and Full on day 4; each week also has a supplemental-core workout. Optional day-5 Lower work is supported. The bundled program contains it in all six weeks.

Use `isExample: false` for the real program. A partial format example can use true; that bypasses only complete-program coverage, not field, reference or timing validation. The schema does not prove exercise suitability or meaningful progression. Content review is still needed. No personal demographic or medical profile is required in the JSON.

## Program design notes

The bundled version contains 36 workouts (24 primary, 6 optional lower/stability, 6 optional core), 78 strength blocks and 32 reusable exercise records. Weeks 1–2 establish L/M work and controlled tempo; weeks 3–4 vary supported patterns and moderate volume; weeks 5–6 offer H only on selected established movements, retain light shoulder work, and consolidate rather than test maximums. H is always optional and conditional on pain-free technique and recovery. Front/lateral raises, overhead pressing, jumping and unsupported bench step-ups are not prescribed. Light bag contact appears only as an optional substitution in weeks 4 and 6, with Pallof presses as the non-boxing option.

Four primary sessions should be spread across the week with recovery days, rather than performed as four consecutive demanding days. The optional fifth session and extra core can be skipped. Shoulder/knee symptoms govern substitutions and range; this is not a rehabilitation diagnosis or treatment program.

The broad principles were informed by [Dan John's discussion of five movement patterns](https://www.otpbooks.com/dan-john-5-basic-human-movements/), [Jay Dicharry's explanation of balance and stability](https://anathletesbody.com/2011/07/14/proprio-what-a-deeper-look-at-balance-and-stability/), and [Joe Friel's discussion of strength work for older athletes](https://joefrieltraining.com/fast-after60-70-part-2/). These sources inform the approach; the specific circuits, progressions and instructions are original and are not authored or endorsed by those coaches.

## Verify a new file

Validate its shape with a Draft 2020-12 JSON Schema validator and the included schema, then import it to run native cross-record checks. `cd iOS && swift test` validates the example and full program, invalid-file rejection, complete coverage, timing boundaries, progression and old-session compatibility. Native UI checks cover whiteboard exercise instructions and warm-up/strength advancement alongside session/history/export.

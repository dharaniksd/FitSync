# FitSync exchange v1

Open You → Import & Export. Create AI Prompt reads training preferences from the local profile. Edit them, opt into any extra data, inspect the preview, then copy or share with an AI tool you choose. Progress for AI follows the same flow and asks for a revised plan. No AI service is contacted by FitSync. The recipient controls what happens after sharing.

Paste one JSON object (an optional Markdown JSON fence is accepted) or choose a UTF-8 JSON file from Files. Expand each week and review the prescriptions. Tap an exercise to replace it, confirm a possible match, create a custom entry or skip it everywhere that reference occurs. Review the displayed exercise type when creating one. Saving creates inactive plans. Activate separately in the plan library. Skipping every item converts that day to rest. An entirely empty plan or template fails atomically.

Duplicate titles get a suffix such as “· v2”. Keep the original title when requesting a revision. History lists available plans by creation date. Select two to see duration, scheduled set counts and exercise changes. Versions are independent plans. Editing or deleting one uses the existing plan controls. No immutable revision archive is kept.

## Contract

See [schema-v1.json](schema-v1.json), [plan](plans.json), [exercise collection](exercises.json), [progress](progress.json) and [prompt templates](prompts.md). Single items use one-element arrays. The type must match the only payload key. Omit absent optional fields. Dates use ISO 8601 with seconds and a time zone. Use unique JSON keys. Version 1 is the first exchange version. Older workout backup JSON remains on the separate Restore path. CSV backup export is unchanged.

- Plans use one repeating week or exactly 3, 6, 8, 12, 13, 26, 39 or 52 weeks for the corresponding duration. Weeks and exercises follow array order. Weekday 1 is Sunday. Omitted days have no schedule. Empty items mark rest. Template items use integer counts encoded as strings and omit rest, weight and notes. Template notes are excluded.
- A reference needs a name. Supply an existing UUID only if known. Exercise collections also require type. Unknown UUIDs can be resolved by name. Local UUID conflicts and ambiguous matches require review. The plan launcher requires unique case-insensitive names. Existing exercises retain their media. Creating a custom entry with no specified type is explicitly offered as strength.
- Input is capped at 4 MiB, 50 plans or templates, 1,000 distinct references, 100 entries per day or template and 10,000 scheduled items after expansion. Names allow 160 characters and text fields 4,096. Normalized names use letters and numbers. Counts allow 1–100 sets, 1–1,000 reps, ascending ranges, timed efforts up to 720 minutes or 43,200 seconds, distances up to 99,999 m and the cues in the schema. Rest allows 0–7,200 seconds. Weight allows up to 3,000 kg equivalent with three decimal places. Cross-field and conversion rules are checked in FitExchange.validate.
- Target weight is an instruction in the existing exercise notes. The reserved first line begins with “[FitSync target] ”. Export converts recognized targets to the selected unit. A target does not pre-log weight or award credit. Descriptive rep cues use the existing workout logger’s parsing behavior.
- Plan exports contain plan text and exercise metadata. Check free text for private details. Profile data, completion state, workout logs, measurements and awards are excluded. Templates and exercises retain no session links in JSON. Exercise collections include instructions.
- Progress is export-only. Dates cover local calendar days with an exclusive end. Only finished sessions and logged sets from unskipped exercises contribute. Volume sums load × reps in the report unit. Training days count distinct local dates. Possible substitutions are exercises absent from the linked scheduled day. Measurements use cm, kg and percent regardless of report unit. Current plan and library are snapshots. Limitations, history, records and measurements are opt-in.
- Review recommendations before use. Large prompts may exceed a provider’s input limit. Shorten the date range or omit optional data.

## Verification

Use Xcode RunCodeSnippet on Helpers/ExchangeViews.swift with DesignSystemTests/ExchangeCheck.swift. This uses ephemeral SwiftData stores. Run FitSyncExchangeUITests from the FitSync scheme on an iOS simulator. The Debug-only launch argument opens an isolated exchange screen. Run DesignSystemTests/LibraryCheck.swift in ExercisesView.swift and sh AwardTests/run.sh for regressions.

Direct inbound share extensions, custom file types and destructive updates are outside v1. Save a shared JSON attachment to Files first. No SwiftData migration is required.

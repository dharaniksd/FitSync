# Registry v1

The [permanent exercise identity invariant](../ARCHITECTURE.md#exercise-identity-invariant) governs this registry and all consumers.

Frozen UUIDs for new installations. Existing SwiftData IDs remain authoritative. Redirect rows preserve original instructions and media. Plan names resolve at lookup. Uniqueness and equipment checks precede a single isolated save.

## Matching contract

The catalog has 48 explicit alias spellings, including seven retired seed names. Unicode case, width and diacritics are folded with a fixed locale. Punctuation, separator and whitespace differences collapse. The registry does not strip arbitrary plural endings. Candidate search checks known UUIDs, exact names and normalized alias keys. FitExchange filters ambiguous candidates by supplied metadata, then exposes uncertain and near matches for review. Personal rows remain independent unless explicitly merged. Family identifiers must never serve as record or achievement keys.

The canonical.v2 migration runs in a separate ModelContext with autosaving disabled. It maps only unique non-personal pairs with known equipment and matching tracking types. An original row stores redirectID, retaining its UUID, media and instructions. SetEntry and WorkoutSession identity are unchanged. The transaction relinks TemplateItem, SessionExercise, PlanExerciseEntry, PersonalRecord and WorkoutStats. Multiple PR records are retained. A stable exerciseID is preferred in a plan entry when available. Name-only plans continue resolving through the registry. A fresh installation avoids retired rows altogether. Do not delete redirect rows or change frozen IDs during maintenance.

Seven legacy pairs were confirmed from their seed instructions. Seated Row uses a cable. Leg Curl specifies prone execution. Dumbbell Row is bench-supported and unilateral. Both standing calf movements specify the same equipment. Pull-ups are unassisted overhand pulls. Skipping Rope requires a rope despite the old bodyweight label. Cycling (Cardio) describes a stationary bike. Generic Squats, Incline Bench Press, Shrugs and Chest Fly historically allowed multiple equipment choices. Their ambiguous historical data remains intact. Do not infer a specific equipment history from these broad labels.

# FitSync project rules

## Permanent exercise identity rule

All developers and AI coding agents must follow the [exercise identity invariant](ARCHITECTURE.md#exercise-identity-invariant).

- Keep one canonical record per genuinely distinct exercise. Multiple aliases may resolve to the same canonical ID. Group related variations in a family and retain a distinct ID for each variation.
- Use canonical exercise IDs in workout plans, templates, workout logs, imports, analytics and synchronization.
- Route every creation path through `ExerciseRegistry` and the existing duplicate checks. Reuse this mechanism for new features.
- Block library updates until `python3 -B scripts/validate_library.py` and `sh DesignSystemTests/run-registry.sh` pass. Extend these checks when new paths or data formats introduce gaps in coverage.

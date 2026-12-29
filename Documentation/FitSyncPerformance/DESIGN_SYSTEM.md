# Component guide

Import SwiftUI in the FitSync target. Open PerformanceCatalog.swift for interactive examples. All tokens are under Performance. The palette is pure Swift. Ink resolves UIKit traits for appearance and increased contrast without storing user preferences.

| Role | Light | Dark |
|---|---|---|
| background | F4F6F8 | 0B0D10 |
| surface | FFFFFF | 171B22 |
| elevated | E9EDF2 | 222832 |
| text | 111827 | F8FAFC |
| secondary | 526278 | 94A3B8 |
| outline | 64748B | 94A3B8 |
| accent / onAccent | 4D7C0F / FFFFFF | C5F82A / 0B0D10 |
| accentText | 40680D | C5F82A |
| analytics | 075985 | 38BDF8 |
| coach | 6334A7 | A78BFA |
| achievement | 805000 | F5C451 |
| destructive | AB1D21 | FF9898 |

Reserve the original light secondary for outlines. Darker secondary and feature inks preserve normal-text contrast across all three surfaces. Use muscle red E52B24 for anatomical highlights with a text equivalent. Use onAccent only over accent. Avoid a scene-wide tint swap while legacy buttons assume white labels.

TypeStyle uses title, section, card, body, detail and rounded statistic text styles. Space runs from xxs through xxl at 4, 8, 12, 16, 20, 24 and 32 points. Radius uses 14 for fields, 16 for buttons and 20 for cards. Use minimum heights of 44 for targets, 52 for fields and 56 for full buttons.

- Apply performanceScreen() to a screen container and performanceCard() to grouped content. Reserve performanceFloatingSurface() for overlays. It becomes opaque with Reduce Transparency or increased contrast.
- Apply PerformanceButtonStyle to native Buttons. Give icons a descriptive title and use iconOnly. Keep destructive actions in native confirmationDialog with explicit roles and a cancel path.
- Apply performanceInput to a TextField. Use value and format for numbers, including optional numeric bindings for empty values. Keep conversion, validation, precision and persistence in the owning screen. Provide a visible label including units and an optional localized error. Use native searchable in navigation or PerformanceSearchField inline.
- Apply PerformanceSelectionStyle to Toggle for chips or cards. Use a native segmented Picker for short exclusive choices and a menu for accessibility sizes.
- Pass formatted Text to PerformanceStatistic. Pass a finite fraction to PerformanceProgressIndicator. The visual and spoken values share clamping. Use PerformanceState for unavailable data, loading, failure or empty content. Supply both an action and its label for recovery.
- Respect Reduce Motion through Performance.feedback. Check actual accessible names, focus and localized layouts during adoption.

## Training adoption

Apply performanceList() to grouped training lists and forms. It supplies the neutral background and accessible action tint. Keep sufficient content insets inside rounded list rows, particularly around search and filter controls. Use PerformanceSelectionStyle for plan goals and expertise, and performanceSegments() for the library sections and exercise type.

ExerciseArtwork selects the existing GIF thumbnail, saved media or native illustration. ExerciseRowView accepts a thumbnail size. Use 80 points for the exercise catalog, 64 for template contexts and the original 48-point default for compact callers. ExerciseChoices presents searchable single-selection options with an optional custom-entry action for edit forms. Filters share it without the custom-entry action.

## Workout inputs

performanceInput accepts an optional isFocused and spokenLabel. Use these together with an editor-owned FocusState for multi-field numeric forms. Other callers retain the modifier's internal focus handling. Workout rows pair the exercise name and set number with a spoken unit or field name. In portrait the workout actions sit below the list and hide during numeric editing. Compact-height and accessibility-size screens use inline actions so a tall fixed panel cannot cover the logger.

## Phase 5 · Profile and goals

Profile and goal editors use Performance inputs, selection cards, segmented controls and inset lists. TrainingWeekdays shares localized chips between preferred days and reminder scheduling. MeasurementRuler uses a stepped native slider with tick marks and a separate numeric field for precise values outside the slider range. The optional field remains empty until edited. PreferenceNumber applies validated changes explicitly.

## Phase 6 · Progress and analytics

Progress uses adaptive PerformanceStatistic cards, the analytics color for Swift Charts marks, full-period frequency axes and accessible date and value labels. Paired anatomy views have a text breakdown. Day cells expose date and attendance status. History uses selection chips and flexible set detail labels.

## Phase 7 · AI Coach

Coach uses the adaptive purple coach accent for focus, insight categories, training scores and chat. The global primary action opens the optional check-in. Performance cards, chips, activity segments, inputs, loading and failure states adapt to text size. Suppress redundant filters for a single suggestion category. Preserve explicit severity labels and score explanations.

## Phase 8 · Trophy Room

Achievement gold marks earned dates, level progress and favorites. Status is also expressed in text. The lazy grid switches to one column for accessibility sizes. TrophyImages prepares smaller thumbnails asynchronously and uses an evictable cache with 32 entries and a 16 MiB cost limit. Visible images and system caches can use additional memory. Grid art stays static. Interactive detail and unlock artwork use a masked highlight, optional tilt and a short spring for current unlocks. Reduce Motion disables tilt and lift. Reduce Transparency suppresses shine.

## Phase 9 · Apple Watch

WatchStyle uses Performance lime for actions and sky blue for rest and weekly progress against dark watchOS surfaces. Native scrolling, system text styles, rounded monospaced timers, explicit labels and text connection states support glanceable use. Separate weight and rep sheets focus the Digital Crown and offer plus and minus buttons. Values remain drafts until Log set. The Watch follows the existing iPhone weight unit and increment.

## Phase 10 · Guided profile editing

Use FitnessProfileEditor for guided setup and later edits. Keep segmented progress, Back and Skip separate from scrolling content. Use the existing Performance colors, selection cards, measurement rulers and bottom action. Blank rulers announce “Not set”. Confirm optional dates before saving. Respect Reduce Motion and keep validation visible to assistive technology.

## Phase 11 evidence

See [regression results and archive decision](PHASE_11_QA.md) and [beta copy and acceptance checklists](TESTFLIGHT.md). Physical-device and release checks remain open.

Place the minimum 44-point interactive frame and rectangular hit area inside button labels. Calendar mood options scale and wrap in an adaptive grid and expose their selected state.

## Active Workout V2

WorkoutSetCard uses 16 pt corners, 12 pt padding and 12 pt gaps. Current uses accentText and primary Done. Completed uses Ink.completed, a checkmark and compact recorded values. Upcoming uses secondary text and secondary Done. Warm-up, working, drop and failure markers use achievement, accentText, coach and destructive respectively. Skipping applies to an exercise. Its unfinished sets show a destructive tint and Restore exercise. Progress counts only logged sets.

SessionExercise.currentSet gives both devices the first unlogged set by number unless skipped. SmartLogging respects manual values including zero, prescribed targets, completed sets and legacy drafts. It prefers a preceding logged set of the same type, then the matching ordinal or last same-type set from matching history. The existing fillableFields mask reserves bit 16 for edited distance, including a cleared value. Weight stays in kg. Timed entries use elapsed time, optional metres and effort.

Smart rest uses planned seconds or the user default when another set is available. The existing persisted deadline supports pause, adjustment, background recovery and Watch updates. Editing strength values preserves completion time and refreshes eligible suggestions. Undo clears rest and allows timed corrections. Watch snapshots carry the current step and latest completion. Revision tokens reject stale actions. Workout finish, HealthKit ownership, export and awards keep their existing lifecycle.

Status text complements icons and color. Fields stack at accessibility sizes. The action bar hides during numeric entry and moves inline at compact heights or accessibility sizes. Completing the current set scrolls to the next card when focus is clear. Reduce Motion disables the animation.

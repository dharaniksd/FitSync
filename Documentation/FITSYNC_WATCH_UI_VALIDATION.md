# Compact Watch logging validation

WATCH-02 · 27 December 2026 · watchOS 10 minimum

The owner observed 1,200 seconds split across lines on Series 8. ContentView drew a formatted duration above a second raw integer Stepper. The localized thousands separator, separate unit and two buttons competed for label width. Strength, carry and mobility used separate controls with different persistence.

SetControls now uses the original tracking field list for every exercise. A compact heading and progress precede measurement buttons and Log set. Each row tries horizontal content first, then stacks the label above a tabular value. The optional calculated average and pace follow the action. The ScrollView accommodates long titles, rest controls and larger type. Each measurement has an accessible label and value. WatchSidePicker preserves M2 side bits. The reduced-luminance screen shows committed time or load and reps.

CrownEditor uses a focused numeric value, visible focus outline, labelled plus and minus buttons, Done and Cancel. Normal adjustments use configured weight increments, one rep or level, 5-second holds, 15-second cardio, 5-metre carries or 100-metre cardio. Time and distance offer fine steps and shortcuts. Unit selection changes display only. The journal stores confirmed seconds and integer metres. Closing without Done cancels the editor. Transient Crown ticks do not survive termination.

| Check | Evidence | Result |
| --- | --- | --- |
| 45, 90, 1200, 3600, 86400 seconds | compactMeasurementFormatting | PASS · 00:45, 01:30, 20:00, 1:00:00, 24:00:00 |
| 1500 m over 1200 seconds | treadmillReplay, derivedMetrics | PASS · 1.50 km in en_US, 4.5 km/h, 13:20/km, no level |
| Decimal comma, feet, miles and large metres | compactMeasurementFormatting | PASS · numeric formatting and scale checks only |
| Crown limits and load increments | crownBounds | PASS · arithmetic only |
| SE 3 40 mm and Ultra 4 49 mm | Xcode RenderPreview, Watch · Treadmill, watchOS 27.3 | PASS · both rows, unit and Log set visible without scrolling at default type |
| Series 8 41 mm and 45 mm | No Series 8 destination listed | BLOCKED · verify on owner hardware in M7.1 |
| Small and large screens, long names, tap targets, accessibility sizes, contrast, motion, VoiceOver focus and actual Crown | Release checklist M3-D02–04 | DEFERRED TO M7.1 |

Reproduce with the Watch scheme and the Watch · Treadmill, Active, Rest, Offline and Crown previews in ContentView.swift. Compare small and large supported displays including Series 8. Capture the full screen before scrolling and after editing. Record whether Log set is visible and reachable. No layout or battery certification follows from a build.


## Simulator evidence

The first layout on 40 mm left the action below the visible area. The final screen uses the top area under the hidden toolbar with 20 points of clearance, 36-point minimum measurement rows and a 38-point minimum action at ordinary type sizes. Accessibility sizes use a 44-point minimum. The final 40 mm image shows the complete primary action. Optional averages continue below it. The 49 mm image also shows speed and pace. Samples are synthetic Xcode previews. No original Series 8 capture was attached to this session.

| Final 40 mm | Final 49 mm |
| --- | --- |
| ![SE 3 with 20:00 and 1.50 km](WatchValidation/Treadmill-40mm.png) | ![Ultra 4 with averages](WatchValidation/Treadmill-49mm.png) |

[Intermediate 46 mm render](WatchValidation/Treadmill-46mm.png) predates the final top spacing adjustment.

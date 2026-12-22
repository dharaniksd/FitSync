# Screen migration

| Phase | Entry points | Acceptance focus |
|---|---|---|
| 1 | DesignSystem only | Validate tokens and native control styles in isolation |
| 2 | RootView, TodayView, ActivePlanHomeCard | Five tab routes, resume bar, scheduled workouts, weekly goal, awards link |
| 3 | Plans, Templates, Exercises | Reuse chip and card styles, preserve imports, plan links, media and overlay geometry |
| 4 | ActiveSessionView, ExercisePreviewSheet, RestTimerView, PlateCalculatorView | Keep unfinished sessions, conversions, rest notifications, completion, Watch and HealthKit behavior |
| 5 | SettingsView, GoalsAndAchievementsView | Preserve stored profile, preferences and photos. Add accessible measurement pickers and optional setup |
| 6 | ProgressChartsView, AdvancedAnalyticsView, History, AttendanceCalendarView | Migrate statistics, verify calculations and provide chart summaries |
| 7 | WorkoutAIAnalysisView, CoachChatView | Preserve local analysis, check-in freshness and conditional chat |
| 8 | AwardViews | Retain original art, fallback art, XP and immutable grants. Check motion preferences |
| 9 | Watch ContentView, widgets and Live Activity | Preserve snapshot format, timers, refresh and stale states |
| 10 | iOS launch, You and Coach profile editor | Reuse FitnessProfileEditor for seven setup steps. Preserve existing JSON and preferences. Leave Watch transport unchanged. |
| 11 | All targets | Regression, accessibility, performance and release readiness. Distribution requires separate approval |

Migrate private chip, statistic and field presentations as their screens are approved. Keep feature logic in its current owner. Compare active and historical editing semantics before sharing any behavior.

## Phase 2 route coverage

| Entry | Destination |
|---|---|
| Start Workout | Existing quick-start picker or next plan day, with the existing missing-exercise sheet |
| Resume Workout | Existing session editor without a new-session prompt |
| Templates and Browse Plans | TemplatePicker and WorkoutPlansView |
| View Full Schedule | PlanDetailView by persistent identifier |
| View Summary and recent activity | SessionDetailView for the selected finished session |
| Achievements | AwardGallery via the Today navigation path |
| Train | Plans, Templates and Exercises |
| Progress | Overview, History and Calendar |
| Coach and You | Existing analysis and profile stacks |

Keep the resume inset outside the scroll view. Preserve the existing unfinished-session check and transaction in TodayView when changing the Train library in Phase 3.

## Phase 3 route coverage

| Entry | Destination or action |
|---|---|
| Today → Start Workout | Empty session or selected Quick Start routine |
| Train → Plans | Active, recommended and personal plans, goal and level filters, creation and deletion |
| Plan Details | Date, activation and stop controls, current progress and full weekly schedule |
| Week | Exercise breakdown and demonstration, completion, skip, undo, repeat, resume and planned logging |
| Train → Templates | Search, create, import, export, detail, editing, deletion and start |
| Template exercise | Exercise detail, media, anatomy and history |
| Train → Exercises | Search, muscle and equipment selection, filtered export, import and custom deletion |
| Exercise detail | Demonstrations, history, instructions, muscle map, video and editing |
| Add or edit exercise | Name, type, muscle or category, equipment, instructions and media |

Phase 4 should preserve the shared exercise row's compact default where the active editor also displays its own preview action.

## Phase 4 route coverage

| Entry | Behavior |
|---|---|
| Today, Train and resume bar | Keep existing ActiveSessionView session and dismissal handlers |
| Exercise artwork | ExercisePreviewSheet with guide and history |
| History and suggestions | Existing ExerciseHistoryCard and applicable previous-load actions |
| Workout options | Direct exercise selection, plate calculator and discard confirmation |
| Pause | Resume or save and leave |
| Finish | Confirm, retain logged sets, show recap, record feedback, sharing and Health status |

The standalone RestTimerView is separate from active session timing. Keep the active deadline and rest notification owner unchanged when adapting future Watch screens.

## Phase 5 · Profile and goals

You → Fitness profile opens the same editor used by Coach. Optional setup, personal information, training choices, measurements, preferences and daily check-in share a draft. You → Goals & Achievements retains the trophy gallery and active-goal deletion. Tap a goal to edit or use the plus button to create one. Existing Health, Watch, notifications, export, restore and reset routes remain available.

## Phase 6 · Progress and analytics

Progress → Overview retains Weekly Summary, Charts & Records, Advanced Analytics with PDF export, Goals & Achievements and Recent Activity. History filters the newest-first timeline and totals by period and workout or exercise name. Workout details retain the edit window. Calendar keeps manual attendance, month navigation and record editing. Overview, history and chart filters are independent.

## Phase 7 · AI Coach

Coach opens with today’s focus and a direct link to the existing profile editor with check-in first. You retains its original section order. Coach keeps deload guidance, conditional chat, weekly review, suggested exercises, workout history insights and report editing. A suggestion links to Exercise Detail only for a unique exact library match. Empty history keeps relevant suggestions visible. Chat unavailability does not block the local report.

## Phase 8 · Trophy Room

Today and You open Trophy Room. Goals & Achievements retains the goals tab and embeds the same gallery. Category and status pickers combine with existing swipe navigation. Favorites are also a filter. Detail preserves progress, unavailable explanations, requirements and favorite controls. The existing safe-area banner separates history imports from new unlocks.

## Phase 9 · Apple Watch

Watch → Start workout opens saved templates. Select a template to start on a reachable iPhone. Current exercise → Weight or Reps → Done updates a local draft. Log set sends it once and refreshes. Remaining sets use the phone rest deadline. A completed exercise offers Next exercise when available. Finish on iPhone to see the last completed workout and weekly totals. A paused workout directs the user to resume on iPhone. Older phone snapshots retain their existing aggregate display.

Phases 0–10 are complete. Phase 10 covers First-Time User Onboarding & Profile Management. Phase 11 covers Quality Assurance & TestFlight Preparation. Distribution requires separate approval.

## Phase 11 evidence

See [regression results and archive decision](PHASE_11_QA.md) and [beta copy and acceptance checklists](TESTFLIGHT.md). Physical-device and release checks remain open.

## Phase 12 · AI Workout Planner & Smart Import/Export

Extend You → Import & Export with local prompt creation, JSON review and matching, selective sharing, plan comparison and progress feedback. Preserve the workout backup path, existing training sessions and Watch bridge. See [exchange v1](../Exchange/README.md) and [QA](UI_QA_CHECKLIST.md). Phase 11 release gates remain open.

## Phase 13 · Apple Health, smart logging and Watch workouts

Extend the current workout logger, You → Apple Health and the Watch companion. Keep one iPhone writer for shared set-based workouts and one Watch writer for separate sensor-recorded activities. Device acceptance remains open. See the [implementation tracker](IMPLEMENTATION_TRACKER.md) and [physical QA](UI_QA_CHECKLIST.md).

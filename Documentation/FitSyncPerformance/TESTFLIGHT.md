# FitSync Performance V2 · Beta preparation

## Release summary

FitSync brings workout planning, live logging, training history, coaching and achievements together in five tabs. The update adds optional guided setup, profile editing, measurement history and redesigned companion controls. Existing users should keep their history and settings without repeating setup.

## TestFlight beta description

Plan your week, log a session and see how your training changes over time. Try the new Today dashboard, exercise library, Progress charts, Coach and Trophy Room. You can skip setup and personalize FitSync later in You. Apple Health and Apple Watch are optional.

## What to Test

Try starting and resuming a workout. Log a set, use the rest timer, then finish and compare the summary with History. Change units and check the same workout again. If you have a Watch, log a set while connected and check that it appears once on iPhone. Please report device, OS, build, steps, expected result and actual result. Remove names, photos and health details from screenshots.

## Manual acceptance record

Use disposable test data. Record the exact device, OS, build and evidence for each pass. Leave a box open if any part is untested.

### Fresh installation on an unused simulator or test phone

- [ ] Confirm Welcome before Today with no permission prompt. Time the complete flow. Check Back, progress, small devices and landscape at every step.
- [ ] About You, optional names and birthday, avatar independent of gender, replace and remove photo. Confirm cancel leaves fields unset.
- [ ] Measurements, blank values and skip, decimal comma, invalid input, feet and inches, kg and lb round trips. Confirm keyboard dismissal.
- [ ] Primary and secondary goals, experience, duration, location, equipment, preferred days and conflict resolution.
- [ ] Kill and reopen at each checkpoint. Deny Health and reminders, continue offline, check Ready, double-tap finish and verify one profile and personalized Today after relaunch.
- [ ] On a separate clean install skip setup, relaunch twice, edit later in You. Simulate storage failure, retry and verify no duplicate records.

### Upgrade without uninstalling

- [ ] On a disposable older build record counts and known values for workouts, templates, plans, custom media, goals, records, awards, dates, XP, profile and preferences. Keep an independent backup.
- [ ] Install candidate over that build. Verify direct Today for a full profile and separately for history without a profile. Resume an unfinished workout and compare all baseline values.
- [ ] Edit profile, switch units twice, check measurement history, dashboard and Watch units. Reopen offline. Confirm no repeated setup or award.

### iPhone

- [ ] On minimum supported and current OS, compact and large displays, test all tabs, navigation return, widget and notification launches, Light, Dark and live System changes.
- [ ] Check VoiceOver order and actions, large text through AX5, contrast, Reduce Motion, safe areas, 44 pt controls and keyboard focus. Inspect blank, loading, offline and failed saves.
- [ ] Create, edit and remove disposable plans, templates and custom exercises. Check weekly schedules, filters, demonstrations, overlays and long titles.
- [ ] Test previous sets, validation, pause, rest, interruption, background, force quit, resume, cancellation and completion. Verify one history entry and Health write when authorized.
- [ ] Compare calendar boundaries, time zones, records, volume, duration, muscle distribution and chart descriptions with known sessions. Check Coach recommendations, errors and trophy details after replay.
- [ ] Test denied and allowed reminders, rescheduling, midnight delivery and cancellation. Verify Health unavailable and revoked access. Check widget refresh.
- [ ] Profile cold launch, CPU, memory and animation hitches in Instruments on a physical device using large histories and catalogs. Compare to prior build on same hardware.

### Apple Watch

- [ ] Small and large cases, text sizes, VoiceOver, Crown, tap alternatives, outdoor readability, dismiss and reopen.
- [ ] Pair, install, start from Watch, edit weight and reps, rest, lock, background, finish and compare phone summary and awards.
- [ ] Disconnect before and during workout. Check cached data and unavailable controls. Reconnect, retry stale commands, change units and confirm one saved set, one workout and no duplicate Health sample.
- [ ] Test unavailable phone, unpaired device and re-pairing. Check battery use and delivery after both apps restart.

## Proposed release metadata

Keep the 1.0 train if still open. Suggest 1.0 (5) only if build 4 is the highest used number. Otherwise use the next unused build across app and extensions and a new marketing version if required. Confirm in App Store Connect before changing settings.

Suggested commit message — Complete FitSync Performance V2 onboarding, training, analytics and Watch experience with regression coverage

See PHASE_11_QA.md for known issues and archive decision. No distribution is authorized by this document.

# M5 achievement catalogue · 28 December 2026

[All 130 definitions and asset mappings](../AwardTests/Inventory.csv) · [Artwork evidence](../ACHIEVEMENT_ASSET_AUDIT.md) · [Engine contract](FITSYNC_ACHIEVEMENT_ENGINE_GUIDE.md)

Compared FitSync/achievements.json to GymAchievements_v1/achievements.json in the supplied Achievements & Badges System folder. The only allowed comparison adjustment is marking previously pending artwork ready. IDs, names, descriptions, parameters, units, thresholds, rewards, availability, comparison operators and repeatability match. All 130 enabled definitions use a lifetime, nonrepeatable greater-than-or-equal comparison. No new definitions, duplicate identities or missing artwork. All 33 metrics are recognized. Each of 45 metric and parameter groups has distinct increasing thresholds and nondecreasing tier payouts. The CSV provides the actual thresholds and conditions. All rules are eligible for replay when evidence exists. Missing dated inputs can leave a rule unavailable.

| Category | Count |
| --- | ---: |
| Strength | 16 |
| Workout completion | 14 |
| Cardio | 12 |
| Training volume | 12 |
| Consistency | 11 |
| Active days | 10 |
| Personal record | 10 |
| Muscle group | 10 |
| Workout duration | 9 |
| Exercise exploration | 8 |
| Sets | 6 |
| Repetitions | 6 |
| Special | 4 |
| Recovery | 2 |

| Tier | Definitions | XP each |
| --- | ---: | ---: |
| Bronze | 30 | 50 |
| Silver | 35 | 100 |
| Gold | 29 | 250 |
| Platinum | 16 | 500 |
| Diamond | 20 | 1000 |

The total possible payout is 40,250 XP. The starter package's 10-level schedule ends at 100,000 XP. The [existing V2 decision](../ACHIEVEMENT_V2_PLAN.md) supersedes that unreachable schedule with 100 levels ending at 20,000 XP. Tier payouts and the first four XP thresholds agree. M5 preserved the shipped rank file byte-for-byte. All 100 boundaries are tested. No new star scale. Stars mark user favorites, pins set presentation order, rank describes accumulated XP and tier belongs to the individual milestone.

WorkoutGoal.swift retains a legacy Achievement model and 13 static AchievementDefinition entries. No active reference to that definition list was found outside the declaration file. They are not a second source of XP. No legacy rows were migrated or deleted. A supported historical database is still needed to establish whether any separate legacy entries require an approved mapping. Do not convert similar titles to new grants automatically.

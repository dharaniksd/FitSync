import SwiftUI

// ─────────────────────────────────────────────────────────────────────────────
// MARK: – Header Styles Preview Catalogue
//
//  Run this file in Xcode Previews to compare all header options side-by-side.
//  Each style is a standalone View you can drop into TodayView (or any view).
// ─────────────────────────────────────────────────────────────────────────────

// MARK: – Style 1 · Gradient Hero Banner
// A full-width card with a large gradient, emoji icon, and motivational copy.
struct HeaderStyle1_GradientHero: View {
    var body: some View {
        ZStack(alignment: .bottomLeading) {
            // Background gradient
            LinearGradient(
                colors: [Color.accentColor, Color.purple],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .frame(height: 180)

            // Decorative blurred circle
            Circle()
                .fill(Color.white.opacity(0.12))
                .frame(width: 140, height: 140)
                .offset(x: 230, y: -20)
                .blur(radius: 10)

            VStack(alignment: .leading, spacing: 6) {
                Text("💪 Good Morning")
                    .font(.title2.bold())
                    .foregroundStyle(.white)
                Text("Thursday, April 3")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.8))
                Spacer().frame(height: 4)
                Text("4-day streak  •  3 / 5 this week")
                    .font(.caption.bold())
                    .foregroundStyle(.white.opacity(0.9))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(.white.opacity(0.2), in: Capsule())
            }
            .padding(20)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: – Style 2 · Dark Cinematic
// A deep-dark card with a neon-green accent ring and large stat display.
struct HeaderStyle2_DarkCinematic: View {
    var body: some View {
        HStack(spacing: 20) {
            // Neon ring
            ZStack {
                Circle()
                    .stroke(Color.green.opacity(0.25), lineWidth: 8)
                    .frame(width: 90, height: 90)
                Circle()
                    .trim(from: 0, to: 0.6)
                    .stroke(Color.green, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .frame(width: 90, height: 90)
                VStack(spacing: 0) {
                    Text("3")
                        .font(.system(size: 28, weight: .black, design: .rounded))
                        .foregroundStyle(Color.green)
                    Text("/ 5")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.gray)
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Good Morning 🌅")
                    .font(.title3.bold())
                    .foregroundStyle(.white)
                Text("Thursday · April 3")
                    .font(.caption)
                    .foregroundStyle(.gray)

                HStack(spacing: 12) {
                    DarkStatBadge(icon: "flame.fill", value: "4", color: .orange)
                    DarkStatBadge(icon: "clock.fill",  value: "42m", color: .cyan)
                    DarkStatBadge(icon: "bolt.fill",   value: "1.2t", color: .yellow)
                }
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(white: 0.09), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(Color.green.opacity(0.25), lineWidth: 1)
        )
    }
}

private struct DarkStatBadge: View {
    let icon: String; let value: String; let color: Color
    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: icon).font(.caption2).foregroundStyle(color)
            Text(value).font(.caption.bold()).foregroundStyle(.white)
        }
        .padding(.horizontal, 8).padding(.vertical, 4)
        .background(color.opacity(0.15), in: Capsule())
    }
}

// MARK: – Style 3 · Minimal Clean
// Ultra-minimal two-liner header — name + date.  Progress shown as a thin bar.
struct HeaderStyle3_MinimalClean: View {
    var progress: Double = 0.6   // 0…1

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Good Morning")
                        .font(.title.bold())
                    Text("Thursday, April 3, 2026")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text("🔥 4")
                    .font(.title2.bold())
                    .foregroundStyle(.orange)
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("Weekly Goal").font(.caption).foregroundStyle(.secondary)
                    Spacer()
                    Text("3 of 5 workouts").font(.caption.bold())
                }
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color(.systemFill)).frame(height: 6)
                        Capsule()
                            .fill(Color.accentColor)
                            .frame(width: geo.size.width * progress, height: 6)
                    }
                }
                .frame(height: 6)
            }
        }
        .padding(18)
        .background(Color(.secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

// MARK: – Style 4 · Neumorphic Card
// Soft embossed look using shadow pairs — great on light mode.
struct HeaderStyle4_Neumorphic: View {
    var body: some View {
        HStack(spacing: 16) {
            // Avatar / emoji circle
            ZStack {
                Circle()
                    .fill(Color(.systemGroupedBackground))
                    .frame(width: 68, height: 68)
                    .shadow(color: Color.white.opacity(0.8), radius: 6, x: -4, y: -4)
                    .shadow(color: Color.black.opacity(0.15), radius: 6, x: 4, y: 4)
                Text("🏋️")
                    .font(.system(size: 30))
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Good Morning")
                    .font(.title3.bold())
                Text("Ready to crush it today?")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                HStack(spacing: 10) {
                    NeuStatChip(label: "4 streak", color: .orange)
                    NeuStatChip(label: "3/5 wk",   color: .blue)
                    NeuStatChip(label: "42 min",   color: .green)
                }
            }
        }
        .padding(18)
        .background(Color(.systemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(color: Color.black.opacity(0.08), radius: 10, x: 4, y: 4)
        .shadow(color: Color.white.opacity(0.7),  radius: 10, x: -4, y: -4)
    }
}

private struct NeuStatChip: View {
    let label: String; let color: Color
    var body: some View {
        Text(label)
            .font(.caption.bold())
            .foregroundStyle(color)
            .padding(.horizontal, 8).padding(.vertical, 4)
            .background(color.opacity(0.12), in: Capsule())
    }
}

// MARK: – Style 5 · Sports Score Card
// Inspired by sports-score widgets — splits key metrics into equal score tiles.
struct HeaderStyle5_SportsScore: View {
    var body: some View {
        VStack(spacing: 0) {
            // Top bar
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("THURSDAY").font(.caption2.bold()).foregroundStyle(.secondary).tracking(1.5)
                    Text("Good Morning 💪").font(.title3.bold())
                }
                Spacer()
                Image(systemName: "flame.fill")
                    .font(.title2)
                    .foregroundStyle(.orange)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 14)

            Divider()

            // Score tiles
            HStack(spacing: 0) {
                ScoreTile(value: "4", label: "STREAK", color: .orange)
                ScoreTileDivider()
                ScoreTile(value: "3/5", label: "WEEK", color: .accentColor)
                ScoreTileDivider()
                ScoreTile(value: "42m", label: "TODAY", color: .green)
                ScoreTileDivider()
                ScoreTile(value: "1.2t", label: "VOLUME", color: .purple)
            }
            .padding(.vertical, 12)
        }
        .background(Color(.secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(Color(.separator).opacity(0.4), lineWidth: 0.5)
        )
    }
}

private struct ScoreTile: View {
    let value: String; let label: String; let color: Color
    var body: some View {
        VStack(spacing: 3) {
            Text(value)
                .font(.system(size: 20, weight: .black, design: .rounded))
                .foregroundStyle(color)
            Text(label)
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(.secondary)
                .tracking(1)
        }
        .frame(maxWidth: .infinity)
    }
}

private struct ScoreTileDivider: View {
    var body: some View {
        Rectangle()
            .fill(Color(.separator).opacity(0.4))
            .frame(width: 0.5, height: 36)
    }
}

// MARK: – Style 6 · Mesh / Glass Morphism
// Frosted-glass look with a colourful mesh gradient behind it.
struct HeaderStyle6_GlassMorph: View {
    var body: some View {
        ZStack(alignment: .leading) {
            // Coloured blobs behind the glass
            HStack {
                Circle().fill(Color.blue).frame(width: 100, height: 100).offset(x: -20, y: -10).blur(radius: 30)
                Spacer()
                Circle().fill(Color.purple).frame(width: 80, height: 80).offset(x: 20, y: 20).blur(radius: 28)
            }
            Circle().fill(Color.cyan).frame(width: 70, height: 70).offset(x: 170, y: -5).blur(radius: 25)

            // Glass card content
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Good Morning 🌅")
                        .font(.title3.bold())
                        .foregroundStyle(.white)
                    Text("Thursday  ·  April 3, 2026")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.75))

                    HStack(spacing: 8) {
                        GlassChip(icon: "flame.fill",  text: "4-day",  color: .orange)
                        GlassChip(icon: "calendar",    text: "3 / 5",  color: .cyan)
                        GlassChip(icon: "bolt.fill",   text: "1.2 t",  color: .yellow)
                    }
                }
                Spacer()
                // Compact ring
                ZStack {
                    Circle().stroke(Color.white.opacity(0.2), lineWidth: 7).frame(width: 64, height: 64)
                    Circle().trim(from: 0, to: 0.6)
                        .stroke(Color.white, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .frame(width: 64, height: 64)
                    Text("60%").font(.system(size: 12, weight: .bold)).foregroundStyle(.white)
                }
            }
            .padding(18)
        }
        .frame(height: 130)
        .frame(maxWidth: .infinity)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(Color.white.opacity(0.25), lineWidth: 1)
        )
        .clipped()
    }
}

private struct GlassChip: View {
    let icon: String; let text: String; let color: Color
    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: icon).font(.system(size: 9, weight: .bold)).foregroundStyle(color)
            Text(text).font(.caption.bold()).foregroundStyle(.white)
        }
        .padding(.horizontal, 8).padding(.vertical, 4)
        .background(Color.white.opacity(0.15), in: Capsule())
    }
}

// MARK: – Style 7 · Bold Typography
// Giant display-font name, secondary date, accent underline — pure type-driven.
struct HeaderStyle7_BoldTypography: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            // Eyebrow
            Text("THURSDAY · APRIL 3")
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .foregroundStyle(.secondary)
                .tracking(2)

            // Giant greeting
            Group {
                Text("Good ")
                    .foregroundStyle(.primary) +
                Text("Morning")
                    .foregroundStyle(Color.accentColor)
            }
            .font(.system(size: 40, weight: .black, design: .rounded))
            .lineLimit(1)
            .minimumScaleFactor(0.6)

            // Accent underline
            Rectangle()
                .fill(Color.accentColor)
                .frame(width: 50, height: 4)
                .clipShape(Capsule())

            Spacer().frame(height: 8)

            // Stats row
            HStack(spacing: 0) {
                TypoStat(value: "4", label: "day streak")
                Divider().frame(height: 28).padding(.horizontal, 12)
                TypoStat(value: "3", label: "workouts")
                Divider().frame(height: 28).padding(.horizontal, 12)
                TypoStat(value: "42", label: "min today")
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

private struct TypoStat: View {
    let value: String; let label: String
    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(value).font(.system(size: 22, weight: .black, design: .rounded))
            Text(label).font(.caption2).foregroundStyle(.secondary)
        }
    }
}

// MARK: – Catalogue Preview

struct HeaderStylesPreview_Previews: PreviewProvider {
    static var previews: some View {
        ScrollView {
            VStack(spacing: 28) {

                HeaderLabel(number: 1, name: "Gradient Hero Banner")
                HeaderStyle1_GradientHero()

                HeaderLabel(number: 2, name: "Dark Cinematic")
                HeaderStyle2_DarkCinematic()

                HeaderLabel(number: 3, name: "Minimal Clean + Progress Bar")
                HeaderStyle3_MinimalClean()

                HeaderLabel(number: 4, name: "Neumorphic Card")
                HeaderStyle4_Neumorphic()

                HeaderLabel(number: 5, name: "Sports Score Card")
                HeaderStyle5_SportsScore()

                HeaderLabel(number: 6, name: "Glass Morphism")
                HeaderStyle6_GlassMorph()

                HeaderLabel(number: 7, name: "Bold Typography")
                HeaderStyle7_BoldTypography()
            }
            .padding(20)
        }
        .background(Color(.systemGroupedBackground))
        .previewDisplayName("All Header Styles")

        // ---- Individual dark-mode previews ----
        HeaderStyle1_GradientHero()
            .padding()
            .background(Color(.systemGroupedBackground))
            .preferredColorScheme(.dark)
            .previewDisplayName("1 · Gradient Hero (Dark)")

        HeaderStyle2_DarkCinematic()
            .padding()
            .background(Color.black)
            .preferredColorScheme(.dark)
            .previewDisplayName("2 · Dark Cinematic")

        HeaderStyle6_GlassMorph()
            .padding()
            .background(LinearGradient(colors: [.indigo, .purple], startPoint: .top, endPoint: .bottom))
            .preferredColorScheme(.dark)
            .previewDisplayName("6 · Glass Morph (Dark)")
    }
}

private struct HeaderLabel: View {
    let number: Int; let name: String
    var body: some View {
        HStack(spacing: 8) {
            Text("\(number)")
                .font(.caption.bold())
                .foregroundStyle(.white)
                .frame(width: 22, height: 22)
                .background(Color.accentColor, in: Circle())
            Text(name)
                .font(.headline)
            Spacer()
        }
    }
}

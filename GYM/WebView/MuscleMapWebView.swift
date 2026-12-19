import SwiftUI
import WebKit

// MARK: - MuscleMapWebView
/// Renders an anatomically accurate muscle map using an inline SVG in WKWebView.
/// Muscles are highlighted by ID using JavaScript/CSS — no network requests needed.

struct MuscleMapWebView: UIViewRepresentable {
    let muscles: [String]      // muscle IDs to highlight in red (primary)
    let secondary: [String]    // muscle IDs to highlight in orange
    let gender: BodyGender
    let side: BodySide

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        let wv = WKWebView(frame: .zero, configuration: config)
        wv.isOpaque = false
        wv.backgroundColor = .clear
        wv.scrollView.isScrollEnabled = false
        wv.scrollView.bounces = false
        wv.navigationDelegate = context.coordinator
        loadHTML(in: wv)
        return wv
    }

    func updateUIView(_ wv: WKWebView, context: Context) {
        let primaryJS   = muscles.map { "\"\($0)\"" }.joined(separator: ",")
        let secondaryJS = secondary.map { "\"\($0)\"" }.joined(separator: ",")
        let js = "highlightMuscles([\(primaryJS)], [\(secondaryJS)]);"
        wv.evaluateJavaScript(js, completionHandler: nil)
    }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    // After page loads, highlight muscles immediately
    class Coordinator: NSObject, WKNavigationDelegate {
        let parent: MuscleMapWebView
        init(_ p: MuscleMapWebView) { parent = p }
        func webView(_ wv: WKWebView, didFinish navigation: WKNavigation!) {
            let primaryJS   = parent.muscles.map { "\"\($0)\"" }.joined(separator: ",")
            let secondaryJS = parent.secondary.map { "\"\($0)\"" }.joined(separator: ",")
            let js = "highlightMuscles([\(primaryJS)], [\(secondaryJS)]);"
            wv.evaluateJavaScript(js, completionHandler: nil)
        }
    }

    private func loadHTML(in wv: WKWebView) {
        let svgContent = side == .front
            ? (gender == .male ? maleFrontSVG : femaleFrontSVG)
            : (gender == .male ? maleBackSVG  : femaleBackSVG)

        let html = """
        <!DOCTYPE html>
        <html>
        <head>
        <meta name="viewport" content="width=device-width, initial-scale=1.0, user-scalable=no">
        <style>
          * { margin: 0; padding: 0; box-sizing: border-box; }
          html, body { width: 100%; height: 100%; background: transparent; display: flex; align-items: center; justify-content: center; }
          svg { width: 100%; height: 100%; max-height: 100vh; }

          /* Base muscle style */
          .muscle { fill: #d4c5b5; stroke: #9a7b6a; stroke-width: 0.8; transition: fill 0.35s ease; }
          .bone   { fill: #e8e0d5; stroke: #bbb0a0; stroke-width: 0.6; }
          .skin   { fill: #e8d5c4; stroke: #c4a882; stroke-width: 0.8; }
          .tendon { fill: #ddd5c5; stroke: #bba888; stroke-width: 0.5; }

          /* Highlighted states */
          .muscle-primary   { fill: #e03030 !important; stroke: #a01010; stroke-width: 1.2; }
          .muscle-secondary { fill: #e07820 !important; stroke: #a04800; stroke-width: 1.0; }

          /* Pulse animation for primary muscles */
          @keyframes musclePulse {
            0%   { opacity: 1.0; }
            50%  { opacity: 0.7; }
            100% { opacity: 1.0; }
          }
          .muscle-primary { animation: musclePulse 1.8s ease-in-out infinite; }
        </style>
        </head>
        <body>
        \(svgContent)
        <script>
        function highlightMuscles(primary, secondary) {
          // Reset all
          document.querySelectorAll('.muscle').forEach(function(el) {
            el.classList.remove('muscle-primary', 'muscle-secondary');
          });
          // Apply primary
          primary.forEach(function(id) {
            var el = document.getElementById(id);
            if (el) { el.classList.add('muscle-primary'); }
            // Also try class-based selection
            document.querySelectorAll('.' + id).forEach(function(e) {
              e.classList.add('muscle-primary');
            });
          });
          // Apply secondary
          secondary.forEach(function(id) {
            var el = document.getElementById(id);
            if (el && !el.classList.contains('muscle-primary')) {
              el.classList.add('muscle-secondary');
            }
            document.querySelectorAll('.' + id).forEach(function(e) {
              if (!e.classList.contains('muscle-primary')) e.classList.add('muscle-secondary');
            });
          });
        }
        </script>
        </body>
        </html>
        """
        wv.loadHTMLString(html, baseURL: nil)
    }
}


// MARK: - Muscle ID Mapping

extension MuscleGroup {
    /// Returns SVG element IDs to highlight for this muscle group
    var svgIDs: [String] {
        switch self {
        case .chest:      return ["pectoralis_major_l", "pectoralis_major_r", "pectoralis_minor_l", "pectoralis_minor_r"]
        case .frontDelts: return ["deltoid_anterior_l", "deltoid_anterior_r"]
        case .rearDelts:  return ["deltoid_posterior_l", "deltoid_posterior_r"]
        case .shoulders:  return ["deltoid_anterior_l", "deltoid_anterior_r", "deltoid_medial_l", "deltoid_medial_r", "deltoid_posterior_l", "deltoid_posterior_r"]
        case .biceps:     return ["biceps_brachii_l", "biceps_brachii_r"]
        case .triceps:    return ["triceps_brachii_l", "triceps_brachii_r"]
        case .forearms:   return ["brachioradialis_l", "brachioradialis_r", "flexors_l", "flexors_r"]
        case .traps:      return ["trapezius_upper_l", "trapezius_upper_r", "trapezius_mid_l", "trapezius_mid_r"]
        case .lats:       return ["latissimus_dorsi_l", "latissimus_dorsi_r"]
        case .rhomboids:  return ["rhomboid_major_l", "rhomboid_major_r", "rhomboid_minor_l", "rhomboid_minor_r"]
        case .abs:        return ["rectus_abdominis", "rectus_abdominis_l", "rectus_abdominis_r"]
        case .obliques:   return ["external_oblique_l", "external_oblique_r", "internal_oblique_l", "internal_oblique_r"]
        case .quads:      return ["rectus_femoris_l", "rectus_femoris_r", "vastus_lateralis_l", "vastus_lateralis_r", "vastus_medialis_l", "vastus_medialis_r", "vastus_intermedius_l", "vastus_intermedius_r"]
        case .hamstrings: return ["biceps_femoris_l", "biceps_femoris_r", "semitendinosus_l", "semitendinosus_r", "semimembranosus_l", "semimembranosus_r"]
        case .glutes:     return ["gluteus_maximus_l", "gluteus_maximus_r", "gluteus_medius_l", "gluteus_medius_r"]
        case .calves:     return ["gastrocnemius_l", "gastrocnemius_r", "soleus_l", "soleus_r"]
        case .hipFlexors: return ["iliopsoas_l", "iliopsoas_r", "hip_flexors_l", "hip_flexors_r"]
        case .lowerBack:  return ["erector_spinae_l", "erector_spinae_r", "multifidus_l", "multifidus_r"]
        case .neck:       return ["sternocleidomastoid_l", "sternocleidomastoid_r"]
        case .cardio:     return [] // all muscles lit up via secondary
        }
    }

    var secondarySvgIDs: [String] {
        switch self {
        case .chest:      return ["deltoid_anterior_l", "deltoid_anterior_r", "triceps_brachii_l", "triceps_brachii_r"]
        case .lats:       return ["teres_major_l", "teres_major_r", "biceps_brachii_l", "biceps_brachii_r"]
        case .biceps:     return ["brachioradialis_l", "brachioradialis_r", "flexors_l", "flexors_r"]
        case .triceps:    return ["deltoid_posterior_l", "deltoid_posterior_r"]
        case .quads:      return ["rectus_abdominis", "iliopsoas_l", "iliopsoas_r"]
        case .hamstrings: return ["gluteus_maximus_l", "gluteus_maximus_r", "gastrocnemius_l", "gastrocnemius_r"]
        case .glutes:     return ["hamstrings_l", "hamstrings_r", "erector_spinae_l", "erector_spinae_r"]
        case .shoulders:  return ["trapezius_upper_l", "trapezius_upper_r", "triceps_brachii_l", "triceps_brachii_r"]
        default:          return []
        }
    }
}

// MARK: - SVG Content

// The SVG below uses the open-source ZygoteBody-style detailed anatomical illustration
// with named paths matching the muscle IDs above.

private let maleFrontSVG = """
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 200 520" id="body-svg">
<defs>
  <radialGradient id="skinGrad" cx="50%" cy="30%" r="70%">
    <stop offset="0%" stop-color="#f0d5be"/>
    <stop offset="100%" stop-color="#c8a882"/>
  </radialGradient>
  <radialGradient id="muscleGrad" cx="40%" cy="30%" r="70%">
    <stop offset="0%" stop-color="#dfc4aa"/>
    <stop offset="100%" stop-color="#b89070"/>
  </radialGradient>
  <filter id="shadow" x="-10%" y="-10%" width="120%" height="120%">
    <feDropShadow dx="1" dy="2" stdDeviation="2" flood-opacity="0.2"/>
  </filter>
</defs>

<!-- ═══════════════════════════ HEAD ═══════════════════════════ -->
<ellipse class="skin" cx="100" cy="38" rx="26" ry="32" fill="url(#skinGrad)" stroke="#b8906a" stroke-width="1.5"/>
<!-- Ear left -->
<ellipse class="skin" cx="74" cy="40" rx="5" ry="8" fill="#e0c090" stroke="#b8906a" stroke-width="1"/>
<!-- Ear right -->
<ellipse class="skin" cx="126" cy="40" rx="5" ry="8" fill="#e0c090" stroke="#b8906a" stroke-width="1"/>
<!-- Face details -->
<ellipse cx="92" cy="35" rx="4" ry="5" fill="#c89870" opacity="0.4"/>
<ellipse cx="108" cy="35" rx="4" ry="5" fill="#c89870" opacity="0.4"/>
<path d="M92 50 Q100 56 108 50" stroke="#b07850" stroke-width="1.2" fill="none"/>
<!-- Hair -->
<path d="M74 28 Q80 10 100 8 Q120 10 126 28 Q120 18 100 16 Q80 18 74 28Z" fill="#3a2a1a"/>

<!-- ═══════════════════════════ NECK ═══════════════════════════ -->
<rect class="muscle" id="sternocleidomastoid_l" x="88" y="68" width="10" height="18" rx="3" fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.8"/>
<rect class="muscle" id="sternocleidomastoid_r" x="102" y="68" width="10" height="18" rx="3" fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.8"/>

<!-- ═══════════════════════════ TRAPEZIUS ═══════════════════════ -->
<path class="muscle" id="trapezius_upper_l" d="M100 72 L60 92 L68 108 L100 90Z" fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.8"/>
<path class="muscle" id="trapezius_upper_r" d="M100 72 L140 92 L132 108 L100 90Z" fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.8"/>

<!-- ═══════════════════════════ SHOULDERS / DELTOIDS ═══════════ -->
<!-- Left anterior delt -->
<ellipse class="muscle" id="deltoid_anterior_l" cx="62" cy="110" rx="14" ry="18" fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.8" transform="rotate(-10,62,110)"/>
<!-- Right anterior delt -->
<ellipse class="muscle" id="deltoid_anterior_r" cx="138" cy="110" rx="14" ry="18" fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.8" transform="rotate(10,138,110)"/>
<!-- Medial delt left -->
<ellipse class="muscle" id="deltoid_medial_l" cx="54" cy="118" rx="10" ry="14" fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.7" opacity="0.8"/>
<!-- Medial delt right -->
<ellipse class="muscle" id="deltoid_medial_r" cx="146" cy="118" rx="10" ry="14" fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.7" opacity="0.8"/>

<!-- ═══════════════════════════ CHEST ══════════════════════════ -->
<!-- Left pec -->
<path class="muscle" id="pectoralis_major_l"
  d="M76 92 Q68 108 66 128 Q72 148 98 152 L100 140 L100 92Z"
  fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.9"/>
<!-- Right pec -->
<path class="muscle" id="pectoralis_major_r"
  d="M124 92 Q132 108 134 128 Q128 148 102 152 L100 140 L100 92Z"
  fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.9"/>
<!-- Sternal line -->
<line x1="100" y1="92" x2="100" y2="152" stroke="#9a7b6a" stroke-width="1"/>
<!-- Pec minor (barely visible) -->
<ellipse class="muscle" id="pectoralis_minor_l" cx="80" cy="110" rx="7" ry="12" fill="#cdb898" opacity="0.5"/>
<ellipse class="muscle" id="pectoralis_minor_r" cx="120" cy="110" rx="7" ry="12" fill="#cdb898" opacity="0.5"/>

<!-- ═══════════════════════════ SERRATUS ═══════════════════════ -->
<path class="muscle" d="M66 128 Q60 140 62 160 Q68 156 72 150 Z" fill="#cdb898" stroke="#9a7b6a" stroke-width="0.6" opacity="0.7"/>
<path class="muscle" d="M134 128 Q140 140 138 160 Q132 156 128 150 Z" fill="#cdb898" stroke="#9a7b6a" stroke-width="0.6" opacity="0.7"/>

<!-- ═══════════════════════════ ABS ════════════════════════════ -->
<rect class="muscle" id="rectus_abdominis_l" x="85" y="154" width="13" height="16" rx="4" fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.8"/>
<rect class="muscle" id="rectus_abdominis_r" x="102" y="154" width="13" height="16" rx="4" fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.8"/>
<rect class="muscle" id="rectus_abdominis_l" x="85" y="173" width="13" height="16" rx="4" fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.8"/>
<rect class="muscle" id="rectus_abdominis_r" x="102" y="173" width="13" height="16" rx="4" fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.8"/>
<rect class="muscle" id="rectus_abdominis_l" x="86" y="192" width="12" height="15" rx="4" fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.8"/>
<rect class="muscle" id="rectus_abdominis_r" x="102" y="192" width="12" height="15" rx="4" fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.8"/>
<!-- Linea alba -->
<line x1="100" y1="152" x2="100" y2="210" stroke="#9a7b6a" stroke-width="1"/>

<!-- ═══════════════════════════ OBLIQUES ═══════════════════════ -->
<path class="muscle" id="external_oblique_l"
  d="M68 152 Q60 165 62 200 Q72 210 84 210 L84 152Z"
  fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.8"/>
<path class="muscle" id="external_oblique_r"
  d="M132 152 Q140 165 138 200 Q128 210 116 210 L116 152Z"
  fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.8"/>

<!-- ═══════════════════════════ TORSO SIDES ════════════════════ -->
<path class="skin" d="M66 90 L44 130 L42 200 L60 215 L68 210 L68 152 L66 128 L66 110Z" fill="#e0c8a8" stroke="#b8906a" stroke-width="1"/>
<path class="skin" d="M134 90 L156 130 L158 200 L140 215 L132 210 L132 152 L134 128 L134 110Z" fill="#e0c8a8" stroke="#b8906a" stroke-width="1"/>

<!-- ═══════════════════════════ HIP / GROIN ═══════════════════ -->
<path class="muscle" id="iliopsoas_l" d="M62 210 Q65 225 75 240 L88 240 L88 210Z" fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.8"/>
<path class="muscle" id="iliopsoas_r" d="M138 210 Q135 225 125 240 L112 240 L112 210Z" fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.8"/>
<!-- Pelvis / hip iliac crest -->
<path class="bone" d="M60 205 Q68 215 100 218 Q132 215 140 205 Q135 195 100 193 Q65 195 60 205Z" fill="#e8dcc8" stroke="#b0a08a" stroke-width="1" opacity="0.7"/>

<!-- ═══════════════════════════ UPPER ARM LEFT ════════════════ -->
<!-- Bicep left -->
<path class="muscle" id="biceps_brachii_l"
  d="M48 128 Q38 145 38 175 Q44 185 56 182 Q68 178 68 155 L62 128Z"
  fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.9"/>
<!-- Brachialis left -->
<path class="muscle" d="M40 162 Q38 178 44 188 Q54 190 60 182 Q58 168 56 158Z" fill="#c8b090" stroke="#9a7b6a" stroke-width="0.7" opacity="0.8"/>
<!-- Coracobrachialis -->
<path class="muscle" d="M62 128 L68 155 L64 158 L58 130Z" fill="#c8b090" stroke="#9a7b6a" stroke-width="0.7" opacity="0.6"/>

<!-- ═══════════════════════════ UPPER ARM RIGHT ═══════════════ -->
<path class="muscle" id="biceps_brachii_r"
  d="M152 128 Q162 145 162 175 Q156 185 144 182 Q132 178 132 155 L138 128Z"
  fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.9"/>
<path class="muscle" d="M160 162 Q162 178 156 188 Q146 190 140 182 Q142 168 144 158Z" fill="#c8b090" stroke="#9a7b6a" stroke-width="0.7" opacity="0.8"/>

<!-- ═══════════════════════════ FOREARM LEFT ══════════════════ -->
<path class="muscle" id="brachioradialis_l"
  d="M38 185 Q30 205 32 235 Q38 245 50 242 L54 190Z"
  fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.8"/>
<path class="muscle" id="flexors_l"
  d="M54 190 L50 242 Q56 248 62 244 Q66 225 64 193Z"
  fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.8"/>
<!-- Extensor group left -->
<path class="muscle" d="M38 185 Q34 198 32 215 Q36 225 42 220 L44 188Z" fill="#c0a888" stroke="#9a7b6a" stroke-width="0.7" opacity="0.7"/>

<!-- ═══════════════════════════ FOREARM RIGHT ═════════════════ -->
<path class="muscle" id="brachioradialis_r"
  d="M162 185 Q170 205 168 235 Q162 245 150 242 L146 190Z"
  fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.8"/>
<path class="muscle" id="flexors_r"
  d="M146 190 L150 242 Q144 248 138 244 Q134 225 136 193Z"
  fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.8"/>

<!-- ═══════════════════════════ HANDS ═════════════════════════ -->
<ellipse class="skin" cx="44" cy="258" rx="12" ry="16" fill="url(#skinGrad)" stroke="#b8906a" stroke-width="1"/>
<ellipse class="skin" cx="156" cy="258" rx="12" ry="16" fill="url(#skinGrad)" stroke="#b8906a" stroke-width="1"/>

<!-- ═══════════════════════════ QUADS LEFT ═══════════════════ -->
<!-- Rectus femoris left -->
<path class="muscle" id="rectus_femoris_l"
  d="M82 242 L76 340 Q82 360 92 358 L94 240Z"
  fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.9"/>
<!-- Vastus lateralis left -->
<path class="muscle" id="vastus_lateralis_l"
  d="M76 252 Q62 275 60 330 Q66 356 80 355 L80 340 L78 252Z"
  fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.9"/>
<!-- Vastus medialis left -->
<path class="muscle" id="vastus_medialis_l"
  d="M94 252 Q104 290 102 335 Q96 358 88 358 L90 340 L94 252Z"
  fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.9"/>
<!-- Adductor left -->
<path class="muscle" d="M100 240 Q108 260 106 320 L98 325 L98 240Z" fill="#c8b090" stroke="#9a7b6a" stroke-width="0.7" opacity="0.7"/>

<!-- ═══════════════════════════ QUADS RIGHT ══════════════════ -->
<path class="muscle" id="rectus_femoris_r"
  d="M118 242 L124 340 Q118 360 108 358 L106 240Z"
  fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.9"/>
<path class="muscle" id="vastus_lateralis_r"
  d="M124 252 Q138 275 140 330 Q134 356 120 355 L120 340 L122 252Z"
  fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.9"/>
<path class="muscle" id="vastus_medialis_r"
  d="M106 252 Q96 290 98 335 Q104 358 112 358 L110 340 L106 252Z"
  fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.9"/>
<path class="muscle" d="M100 240 Q92 260 94 320 L102 325 L102 240Z" fill="#c8b090" stroke="#9a7b6a" stroke-width="0.7" opacity="0.7"/>

<!-- ═══════════════════════════ PATELLA ═══════════════════════ -->
<ellipse class="bone" cx="84" cy="360" rx="9" ry="7" fill="#ded0b8" stroke="#b0a082" stroke-width="1"/>
<ellipse class="bone" cx="116" cy="360" rx="9" ry="7" fill="#ded0b8" stroke="#b0a082" stroke-width="1"/>

<!-- ═══════════════════════════ CALVES LEFT ══════════════════ -->
<path class="muscle" id="gastrocnemius_l"
  d="M74 368 Q62 395 64 430 Q72 448 86 445 L88 440 L86 368Z"
  fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.9"/>
<path class="muscle" id="soleus_l"
  d="M87 375 L88 445 Q94 452 98 448 Q100 420 98 375Z"
  fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.8" opacity="0.85"/>
<!-- Tibialis anterior left -->
<path class="muscle" d="M97 370 Q104 390 104 430 L100 435 L96 370Z" fill="#c8b090" stroke="#9a7b6a" stroke-width="0.7" opacity="0.8"/>

<!-- ═══════════════════════════ CALVES RIGHT ═════════════════ -->
<path class="muscle" id="gastrocnemius_r"
  d="M126 368 Q138 395 136 430 Q128 448 114 445 L112 440 L114 368Z"
  fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.9"/>
<path class="muscle" id="soleus_r"
  d="M113 375 L112 445 Q106 452 102 448 Q100 420 102 375Z"
  fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.8" opacity="0.85"/>
<path class="muscle" d="M103 370 Q96 390 96 430 L100 435 L104 370Z" fill="#c8b090" stroke="#9a7b6a" stroke-width="0.7" opacity="0.8"/>

<!-- ═══════════════════════════ FEET ══════════════════════════ -->
<path class="skin" d="M66 448 Q56 455 50 462 Q52 472 70 470 Q82 468 86 460 L86 448Z" fill="url(#skinGrad)" stroke="#b8906a" stroke-width="1"/>
<path class="skin" d="M134 448 Q144 455 150 462 Q148 472 130 470 Q118 468 114 460 L114 448Z" fill="url(#skinGrad)" stroke="#b8906a" stroke-width="1"/>
</svg>
"""

private let maleBackSVG = """
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 200 520" id="body-svg">
<defs>
  <radialGradient id="skinGrad" cx="50%" cy="30%" r="70%">
    <stop offset="0%" stop-color="#f0d5be"/>
    <stop offset="100%" stop-color="#c8a882"/>
  </radialGradient>
  <radialGradient id="muscleGrad" cx="60%" cy="30%" r="70%">
    <stop offset="0%" stop-color="#dfc4aa"/>
    <stop offset="100%" stop-color="#b89070"/>
  </radialGradient>
</defs>

<!-- HEAD (back view) -->
<ellipse class="skin" cx="100" cy="38" rx="26" ry="32" fill="url(#skinGrad)" stroke="#b8906a" stroke-width="1.5"/>
<ellipse class="skin" cx="74" cy="40" rx="5" ry="8" fill="#e0c090" stroke="#b8906a" stroke-width="1"/>
<ellipse class="skin" cx="126" cy="40" rx="5" ry="8" fill="#e0c090" stroke="#b8906a" stroke-width="1"/>
<path d="M74 22 Q80 10 100 8 Q120 10 126 22 Q120 14 100 12 Q80 14 74 22Z" fill="#3a2a1a"/>
<!-- Occipital protuberance -->
<ellipse cx="100" cy="62" rx="6" ry="4" fill="#c8a880" opacity="0.3"/>

<!-- NECK BACK -->
<rect class="muscle" id="sternocleidomastoid_l" x="86" y="68" width="9" height="20" rx="3" fill="url(#muscleGrad)"/>
<rect class="muscle" id="sternocleidomastoid_r" x="105" y="68" width="9" height="20" rx="3" fill="url(#muscleGrad)"/>

<!-- TRAPEZIUS - large diamond shape covering upper back -->
<path class="muscle" id="trapezius_upper_l"
  d="M100 72 L58 92 L62 115 L100 105Z"
  fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.9"/>
<path class="muscle" id="trapezius_upper_r"
  d="M100 72 L142 92 L138 115 L100 105Z"
  fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.9"/>
<path class="muscle" id="trapezius_mid_l"
  d="M62 115 L58 140 L88 145 L100 130 L100 105Z"
  fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.8" opacity="0.9"/>
<path class="muscle" id="trapezius_mid_r"
  d="M138 115 L142 140 L112 145 L100 130 L100 105Z"
  fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.8" opacity="0.9"/>

<!-- REAR DELTOIDS -->
<ellipse class="muscle" id="deltoid_posterior_l" cx="56" cy="118" rx="14" ry="18" fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.9" transform="rotate(15,56,118)"/>
<ellipse class="muscle" id="deltoid_posterior_r" cx="144" cy="118" rx="14" ry="18" fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.9" transform="rotate(-15,144,118)"/>

<!-- TRICEPS LEFT -->
<path class="muscle" id="triceps_brachii_l"
  d="M44 122 Q34 140 34 175 Q40 188 52 185 Q64 180 66 155 L58 122Z"
  fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.9"/>
<!-- Lateral head -->
<path class="muscle" d="M44 122 Q36 138 36 162 L44 168 L52 130Z" fill="#c8b090" stroke="#9a7b6a" stroke-width="0.7" opacity="0.8"/>

<!-- TRICEPS RIGHT -->
<path class="muscle" id="triceps_brachii_r"
  d="M156 122 Q166 140 166 175 Q160 188 148 185 Q136 180 134 155 L142 122Z"
  fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.9"/>
<path class="muscle" d="M156 122 Q164 138 164 162 L156 168 L148 130Z" fill="#c8b090" stroke="#9a7b6a" stroke-width="0.7" opacity="0.8"/>

<!-- RHOMBOIDS -->
<path class="muscle" id="rhomboid_major_l"
  d="M100 130 L68 148 L70 165 L100 162Z"
  fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.8"/>
<path class="muscle" id="rhomboid_major_r"
  d="M100 130 L132 148 L130 165 L100 162Z"
  fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.8"/>

<!-- LATS -->
<path class="muscle" id="latissimus_dorsi_l"
  d="M58 135 Q46 160 44 200 Q50 218 68 212 L80 200 L80 160 Q72 150 68 138Z"
  fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="1"/>
<path class="muscle" id="latissimus_dorsi_r"
  d="M142 135 Q154 160 156 200 Q150 218 132 212 L120 200 L120 160 Q128 150 132 138Z"
  fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="1"/>

<!-- TERES MAJOR -->
<path class="muscle" id="teres_major_l" d="M58 135 L68 138 L72 155 L62 152Z" fill="#c0a880" stroke="#9a7b6a" stroke-width="0.7" opacity="0.8"/>
<path class="muscle" id="teres_major_r" d="M142 135 L132 138 L128 155 L138 152Z" fill="#c0a880" stroke="#9a7b6a" stroke-width="0.7" opacity="0.8"/>

<!-- INFRASPINATUS -->
<path class="muscle" d="M68 138 Q72 125 90 120 L100 125 L96 158 L72 155Z" fill="#c8b090" stroke="#9a7b6a" stroke-width="0.7" opacity="0.75"/>
<path class="muscle" d="M132 138 Q128 125 110 120 L100 125 L104 158 L128 155Z" fill="#c8b090" stroke="#9a7b6a" stroke-width="0.7" opacity="0.75"/>

<!-- ERECTOR SPINAE / LOWER BACK -->
<path class="muscle" id="erector_spinae_l"
  d="M92 162 L88 215 L94 222 L100 215 L100 162Z"
  fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.8"/>
<path class="muscle" id="erector_spinae_r"
  d="M108 162 L112 215 L106 222 L100 215 L100 162Z"
  fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.8"/>
<!-- Spine line -->
<line x1="100" y1="90" x2="100" y2="220" stroke="#b0a090" stroke-width="1" opacity="0.6"/>

<!-- TORSO SIDES -->
<path class="skin" d="M58 90 L36 130 L34 210 L52 225 L66 218 L66 200 L46 205 L44 140 L56 100Z" fill="#e0c8a8" stroke="#b8906a" stroke-width="1"/>
<path class="skin" d="M142 90 L164 130 L166 210 L148 225 L134 218 L134 200 L154 205 L156 140 L144 100Z" fill="#e0c8a8" stroke="#b8906a" stroke-width="1"/>

<!-- FOREARM BACK LEFT -->
<path class="muscle" id="brachioradialis_l" d="M34 188 Q26 208 28 238 Q34 248 46 244 L50 192Z" fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.8"/>
<path class="muscle" id="flexors_l" d="M50 192 L46 244 Q54 250 60 245 Q64 226 62 196Z" fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.8"/>

<!-- FOREARM BACK RIGHT -->
<path class="muscle" id="brachioradialis_r" d="M166 188 Q174 208 172 238 Q166 248 154 244 L150 192Z" fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.8"/>
<path class="muscle" id="flexors_r" d="M150 192 L154 244 Q146 250 140 245 Q136 226 138 196Z" fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.8"/>

<!-- HANDS -->
<ellipse class="skin" cx="40" cy="260" rx="12" ry="16" fill="url(#skinGrad)" stroke="#b8906a" stroke-width="1"/>
<ellipse class="skin" cx="160" cy="260" rx="12" ry="16" fill="url(#skinGrad)" stroke="#b8906a" stroke-width="1"/>

<!-- GLUTES -->
<path class="muscle" id="gluteus_maximus_l"
  d="M62 218 Q50 232 52 258 Q60 272 84 268 L88 258 L82 220Z"
  fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="1"/>
<path class="muscle" id="gluteus_maximus_r"
  d="M138 218 Q150 232 148 258 Q140 272 116 268 L112 258 L118 220Z"
  fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="1"/>
<!-- Gluteal crease -->
<path d="M84 268 Q100 274 116 268" stroke="#9a7b6a" stroke-width="1.2" fill="none"/>
<!-- Gluteus medius -->
<path class="muscle" id="gluteus_medius_l" d="M60 210 L62 218 L82 220 L86 205 Q74 198 62 205Z" fill="#c8b090" stroke="#9a7b6a" stroke-width="0.7" opacity="0.8"/>
<path class="muscle" id="gluteus_medius_r" d="M140 210 L138 218 L118 220 L114 205 Q126 198 138 205Z" fill="#c8b090" stroke="#9a7b6a" stroke-width="0.7" opacity="0.8"/>

<!-- HAMSTRINGS LEFT -->
<path class="muscle" id="biceps_femoris_l"
  d="M62 268 Q52 295 54 340 Q60 356 74 353 L78 340 L76 268Z"
  fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.9"/>
<path class="muscle" id="semitendinosus_l"
  d="M82 268 L84 350 Q90 360 96 356 L96 268Z"
  fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.9"/>
<path class="muscle" id="semimembranosus_l"
  d="M88 268 L90 350 Q100 362 104 355 L102 268Z"
  fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.8" opacity="0.9"/>

<!-- HAMSTRINGS RIGHT -->
<path class="muscle" id="biceps_femoris_r"
  d="M138 268 Q148 295 146 340 Q140 356 126 353 L122 340 L124 268Z"
  fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.9"/>
<path class="muscle" id="semitendinosus_r"
  d="M118 268 L116 350 Q110 360 104 356 L104 268Z"
  fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.9"/>
<path class="muscle" id="semimembranosus_r"
  d="M112 268 L110 350 Q100 362 96 355 L98 268Z"
  fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.8" opacity="0.9"/>

<!-- CALVES BACK LEFT -->
<path class="muscle" id="gastrocnemius_l"
  d="M58 358 Q46 385 48 422 Q56 440 74 436 L78 428 L76 358Z"
  fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.9"/>
<path class="muscle" id="soleus_l"
  d="M76 365 L78 436 Q86 444 92 438 Q94 410 90 365Z"
  fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.8" opacity="0.9"/>
<!-- Gastrocnemius medial/lateral head line -->
<path d="M62 360 Q68 378 74 360" stroke="#9a7b6a" stroke-width="0.8" fill="none"/>

<!-- CALVES BACK RIGHT -->
<path class="muscle" id="gastrocnemius_r"
  d="M142 358 Q154 385 152 422 Q144 440 126 436 L122 428 L124 358Z"
  fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.9"/>
<path class="muscle" id="soleus_r"
  d="M124 365 L122 436 Q114 444 108 438 Q106 410 110 365Z"
  fill="url(#muscleGrad)" stroke="#9a7b6a" stroke-width="0.8" opacity="0.9"/>

<!-- ACHILLES TENDON -->
<path class="tendon" d="M76 435 L80 455 Q86 460 92 455 L90 435Z" fill="#d8c8a8" stroke="#b0a080" stroke-width="0.8"/>
<path class="tendon" d="M124 435 L120 455 Q114 460 108 455 L110 435Z" fill="#d8c8a8" stroke="#b0a080" stroke-width="0.8"/>

<!-- FEET BACK -->
<path class="skin" d="M50 440 Q40 448 36 456 Q38 466 58 464 Q70 462 76 453 L76 440Z" fill="url(#skinGrad)" stroke="#b8906a" stroke-width="1"/>
<path class="skin" d="M150 440 Q160 448 164 456 Q162 466 142 464 Q130 462 124 453 L124 440Z" fill="url(#skinGrad)" stroke="#b8906a" stroke-width="1"/>
</svg>
"""

private let femaleFrontSVG = """
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 200 520" id="body-svg">
<defs>
  <radialGradient id="skinGrad" cx="50%" cy="30%" r="70%">
    <stop offset="0%" stop-color="#f8dece"/>
    <stop offset="100%" stop-color="#d4a888"/>
  </radialGradient>
  <radialGradient id="muscleGrad" cx="40%" cy="30%" r="70%">
    <stop offset="0%" stop-color="#e8ccb8"/>
    <stop offset="100%" stop-color="#c09878"/>
  </radialGradient>
</defs>

<!-- HEAD -->
<ellipse class="skin" cx="100" cy="36" rx="24" ry="30" fill="url(#skinGrad)" stroke="#c09878" stroke-width="1.5"/>
<ellipse class="skin" cx="76" cy="38" rx="4" ry="7" fill="#e8c8a8" stroke="#c09878" stroke-width="1"/>
<ellipse class="skin" cx="124" cy="38" rx="4" ry="7" fill="#e8c8a8" stroke="#c09878" stroke-width="1"/>
<!-- Longer hair -->
<path d="M76 26 Q78 8 100 6 Q122 8 124 26 Q118 14 100 12 Q82 14 76 26Z" fill="#2a1a0e"/>
<path d="M76 26 Q70 55 74 90 Q78 82 80 70 L82 26Z" fill="#2a1a0e"/>
<path d="M124 26 Q130 55 126 90 Q122 82 120 70 L118 26Z" fill="#2a1a0e"/>
<!-- Face -->
<ellipse cx="93" cy="34" rx="3.5" ry="4.5" fill="#d0a888" opacity="0.35"/>
<ellipse cx="107" cy="34" rx="3.5" ry="4.5" fill="#d0a888" opacity="0.35"/>
<path d="M94 48 Q100 53 106 48" stroke="#c07860" stroke-width="1" fill="none"/>

<!-- NECK -->
<rect class="muscle" id="sternocleidomastoid_l" x="90" y="65" width="8" height="16" rx="3" fill="url(#muscleGrad)"/>
<rect class="muscle" id="sternocleidomastoid_r" x="102" y="65" width="8" height="16" rx="3" fill="url(#muscleGrad)"/>

<!-- TRAPEZIUS (narrower for female) -->
<path class="muscle" id="trapezius_upper_l" d="M100 68 L64 88 L70 102 L100 88Z" fill="url(#muscleGrad)" stroke="#a08070" stroke-width="0.7"/>
<path class="muscle" id="trapezius_upper_r" d="M100 68 L136 88 L130 102 L100 88Z" fill="url(#muscleGrad)" stroke="#a08070" stroke-width="0.7"/>

<!-- SHOULDERS (smaller, rounder) -->
<ellipse class="muscle" id="deltoid_anterior_l" cx="66" cy="105" rx="12" ry="16" fill="url(#muscleGrad)" stroke="#a08070" stroke-width="0.8" transform="rotate(-8,66,105)"/>
<ellipse class="muscle" id="deltoid_anterior_r" cx="134" cy="105" rx="12" ry="16" fill="url(#muscleGrad)" stroke="#a08070" stroke-width="0.8" transform="rotate(8,134,105)"/>
<ellipse class="muscle" id="deltoid_medial_l" cx="58" cy="112" rx="9" ry="12" fill="url(#muscleGrad)" stroke="#a08070" stroke-width="0.7" opacity="0.8"/>
<ellipse class="muscle" id="deltoid_medial_r" cx="142" cy="112" rx="9" ry="12" fill="url(#muscleGrad)" stroke="#a08070" stroke-width="0.7" opacity="0.8"/>

<!-- TORSO (hourglass) -->
<path class="skin"
  d="M70 88 Q56 110 54 130 Q50 155 58 180 Q52 200 55 218 Q65 240 100 248 Q135 240 145 218 Q148 200 142 180 Q150 155 146 130 Q144 110 130 88Z"
  fill="url(#skinGrad)" stroke="#c09878" stroke-width="1.2"/>

<!-- CHEST / PECS (female shape) -->
<path class="muscle" id="pectoralis_major_l"
  d="M76 90 Q64 108 62 128 Q68 148 96 152 L98 140 L98 90Z"
  fill="url(#muscleGrad)" stroke="#a08070" stroke-width="0.8"/>
<path class="muscle" id="pectoralis_major_r"
  d="M124 90 Q136 108 138 128 Q132 148 104 152 L102 140 L102 90Z"
  fill="url(#muscleGrad)" stroke="#a08070" stroke-width="0.8"/>
<!-- Bust curves -->
<ellipse cx="84" cy="132" rx="18" ry="20" fill="#e8d0b8" stroke="#c09878" stroke-width="0.8" opacity="0.6"/>
<ellipse cx="116" cy="132" rx="18" ry="20" fill="#e8d0b8" stroke="#c09878" stroke-width="0.8" opacity="0.6"/>
<!-- Cleavage line -->
<path d="M100 105 Q96 125 98 145" stroke="#c09878" stroke-width="0.8" fill="none"/>

<!-- ABS (female, softer) -->
<rect class="muscle" id="rectus_abdominis_l" x="86" y="156" width="12" height="14" rx="5" fill="url(#muscleGrad)" stroke="#a08070" stroke-width="0.7" opacity="0.75"/>
<rect class="muscle" id="rectus_abdominis_r" x="102" y="156" width="12" height="14" rx="5" fill="url(#muscleGrad)" stroke="#a08070" stroke-width="0.7" opacity="0.75"/>
<rect class="muscle" id="rectus_abdominis_l" x="86" y="173" width="12" height="14" rx="5" fill="url(#muscleGrad)" stroke="#a08070" stroke-width="0.7" opacity="0.75"/>
<rect class="muscle" id="rectus_abdominis_r" x="102" y="173" width="12" height="14" rx="5" fill="url(#muscleGrad)" stroke="#a08070" stroke-width="0.7" opacity="0.75"/>
<rect class="muscle" id="rectus_abdominis_l" x="87" y="190" width="11" height="13" rx="5" fill="url(#muscleGrad)" stroke="#a08070" stroke-width="0.7" opacity="0.7"/>
<rect class="muscle" id="rectus_abdominis_r" x="102" y="190" width="11" height="13" rx="5" fill="url(#muscleGrad)" stroke="#a08070" stroke-width="0.7" opacity="0.7"/>
<line x1="100" y1="152" x2="100" y2="210" stroke="#a08070" stroke-width="0.8"/>

<!-- OBLIQUES (female) -->
<path class="muscle" id="external_oblique_l" d="M62 148 Q54 165 56 200 Q64 210 82 210 L84 148Z" fill="url(#muscleGrad)" stroke="#a08070" stroke-width="0.7"/>
<path class="muscle" id="external_oblique_r" d="M138 148 Q146 165 144 200 Q136 210 118 210 L116 148Z" fill="url(#muscleGrad)" stroke="#a08070" stroke-width="0.7"/>

<!-- WIDER HIPS (female) -->
<path class="muscle" id="iliopsoas_l" d="M56 208 Q54 225 65 242 L82 242 L82 210Z" fill="url(#muscleGrad)" stroke="#a08070" stroke-width="0.8"/>
<path class="muscle" id="iliopsoas_r" d="M144 208 Q146 225 135 242 L118 242 L118 210Z" fill="url(#muscleGrad)" stroke="#a08070" stroke-width="0.8"/>

<!-- ARMS LEFT (slimmer female) -->
<ellipse class="muscle" id="biceps_brachii_l" cx="52" cy="158" rx="9" ry="22" fill="url(#muscleGrad)" stroke="#a08070" stroke-width="0.8"/>
<path class="muscle" id="brachioradialis_l" d="M44 182 Q36 205 38 232 Q44 242 54 239 L56 188Z" fill="url(#muscleGrad)" stroke="#a08070" stroke-width="0.7"/>
<path class="muscle" id="flexors_l" d="M56 188 L54 239 Q60 244 65 240 Q68 222 66 192Z" fill="url(#muscleGrad)" stroke="#a08070" stroke-width="0.7"/>

<!-- ARMS RIGHT -->
<ellipse class="muscle" id="biceps_brachii_r" cx="148" cy="158" rx="9" ry="22" fill="url(#muscleGrad)" stroke="#a08070" stroke-width="0.8"/>
<path class="muscle" id="brachioradialis_r" d="M156 182 Q164 205 162 232 Q156 242 146 239 L144 188Z" fill="url(#muscleGrad)" stroke="#a08070" stroke-width="0.7"/>
<path class="muscle" id="flexors_r" d="M144 188 L146 239 Q140 244 135 240 Q132 222 134 192Z" fill="url(#muscleGrad)" stroke="#a08070" stroke-width="0.7"/>

<!-- HANDS -->
<ellipse class="skin" cx="46" cy="255" rx="10" ry="14" fill="url(#skinGrad)" stroke="#c09878" stroke-width="1"/>
<ellipse class="skin" cx="154" cy="255" rx="10" ry="14" fill="url(#skinGrad)" stroke="#c09878" stroke-width="1"/>

<!-- QUADS LEFT (female shape, wider hip) -->
<path class="muscle" id="rectus_femoris_l" d="M80 245 L74 340 Q80 358 90 356 L92 240Z" fill="url(#muscleGrad)" stroke="#a08070" stroke-width="0.8"/>
<path class="muscle" id="vastus_lateralis_l" d="M74 252 Q58 278 58 332 Q64 354 78 352 L78 340 L76 252Z" fill="url(#muscleGrad)" stroke="#a08070" stroke-width="0.8"/>
<path class="muscle" id="vastus_medialis_l" d="M92 252 Q104 292 100 334 Q95 356 86 355 L88 340 L92 252Z" fill="url(#muscleGrad)" stroke="#a08070" stroke-width="0.8"/>

<!-- QUADS RIGHT -->
<path class="muscle" id="rectus_femoris_r" d="M120 245 L126 340 Q120 358 110 356 L108 240Z" fill="url(#muscleGrad)" stroke="#a08070" stroke-width="0.8"/>
<path class="muscle" id="vastus_lateralis_r" d="M126 252 Q142 278 142 332 Q136 354 122 352 L122 340 L124 252Z" fill="url(#muscleGrad)" stroke="#a08070" stroke-width="0.8"/>
<path class="muscle" id="vastus_medialis_r" d="M108 252 Q96 292 100 334 Q105 356 114 355 L112 340 L108 252Z" fill="url(#muscleGrad)" stroke="#a08070" stroke-width="0.8"/>

<!-- PATELLA -->
<ellipse class="bone" cx="84" cy="358" rx="8" ry="6" fill="#ded0b8" stroke="#b0a082" stroke-width="1"/>
<ellipse class="bone" cx="116" cy="358" rx="8" ry="6" fill="#ded0b8" stroke="#b0a082" stroke-width="1"/>

<!-- CALVES (female) -->
<path class="muscle" id="gastrocnemius_l" d="M74 366 Q62 393 64 428 Q72 444 86 441 L88 436 L86 366Z" fill="url(#muscleGrad)" stroke="#a08070" stroke-width="0.8"/>
<path class="muscle" id="soleus_l" d="M87 372 L88 441 Q94 448 97 444 Q99 416 97 372Z" fill="url(#muscleGrad)" stroke="#a08070" stroke-width="0.7" opacity="0.85"/>
<path class="muscle" id="gastrocnemius_r" d="M126 366 Q138 393 136 428 Q128 444 114 441 L112 436 L114 366Z" fill="url(#muscleGrad)" stroke="#a08070" stroke-width="0.8"/>
<path class="muscle" id="soleus_r" d="M113 372 L112 441 Q106 448 103 444 Q101 416 103 372Z" fill="url(#muscleGrad)" stroke="#a08070" stroke-width="0.7" opacity="0.85"/>

<!-- FEET -->
<path class="skin" d="M66 444 Q56 452 50 459 Q52 468 70 466 Q82 464 86 457 L86 444Z" fill="url(#skinGrad)" stroke="#c09878" stroke-width="1"/>
<path class="skin" d="M134 444 Q144 452 150 459 Q148 468 130 466 Q118 464 114 457 L114 444Z" fill="url(#skinGrad)" stroke="#c09878" stroke-width="1"/>
</svg>
"""

private let femaleBackSVG = """
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 200 520" id="body-svg">
<defs>
  <radialGradient id="skinGrad" cx="50%" cy="30%" r="70%">
    <stop offset="0%" stop-color="#f8dece"/>
    <stop offset="100%" stop-color="#d4a888"/>
  </radialGradient>
  <radialGradient id="muscleGrad" cx="60%" cy="30%" r="70%">
    <stop offset="0%" stop-color="#e8ccb8"/>
    <stop offset="100%" stop-color="#c09878"/>
  </radialGradient>
</defs>

<!-- HEAD BACK -->
<ellipse class="skin" cx="100" cy="36" rx="24" ry="30" fill="url(#skinGrad)" stroke="#c09878" stroke-width="1.5"/>
<ellipse class="skin" cx="76" cy="38" rx="4" ry="7" fill="#e8c8a8" stroke="#c09878" stroke-width="1"/>
<ellipse class="skin" cx="124" cy="38" rx="4" ry="7" fill="#e8c8a8" stroke="#c09878" stroke-width="1"/>
<!-- Long hair back view -->
<path d="M76 20 Q78 6 100 4 Q122 6 124 20 Q120 12 100 10 Q80 12 76 20Z" fill="#2a1a0e"/>
<path d="M76 20 Q66 70 70 120 Q76 108 80 90 L80 20Z" fill="#2a1a0e"/>
<path d="M124 20 Q134 70 130 120 Q124 108 120 90 L120 20Z" fill="#2a1a0e"/>
<path d="M80 80 Q100 95 120 80 Q110 92 100 94 Q90 92 80 80Z" fill="#2a1a0e"/>

<!-- NECK -->
<rect class="muscle" id="sternocleidomastoid_l" x="88" y="65" width="8" height="18" rx="3" fill="url(#muscleGrad)"/>
<rect class="muscle" id="sternocleidomastoid_r" x="104" y="65" width="8" height="18" rx="3" fill="url(#muscleGrad)"/>

<!-- TRAPEZIUS (female) -->
<path class="muscle" id="trapezius_upper_l" d="M100 68 L62 86 L66 100 L100 86Z" fill="url(#muscleGrad)" stroke="#a08070" stroke-width="0.7"/>
<path class="muscle" id="trapezius_upper_r" d="M100 68 L138 86 L134 100 L100 86Z" fill="url(#muscleGrad)" stroke="#a08070" stroke-width="0.7"/>
<path class="muscle" id="trapezius_mid_l" d="M66 100 L62 130 L90 138 L100 124 L100 86Z" fill="url(#muscleGrad)" stroke="#a08070" stroke-width="0.7" opacity="0.9"/>
<path class="muscle" id="trapezius_mid_r" d="M134 100 L138 130 L110 138 L100 124 L100 86Z" fill="url(#muscleGrad)" stroke="#a08070" stroke-width="0.7" opacity="0.9"/>

<!-- REAR DELTS (female) -->
<ellipse class="muscle" id="deltoid_posterior_l" cx="58" cy="112" rx="12" ry="16" fill="url(#muscleGrad)" stroke="#a08070" stroke-width="0.8" transform="rotate(12,58,112)"/>
<ellipse class="muscle" id="deltoid_posterior_r" cx="142" cy="112" rx="12" ry="16" fill="url(#muscleGrad)" stroke="#a08070" stroke-width="0.8" transform="rotate(-12,142,112)"/>

<!-- TRICEPS (female, slimmer) -->
<path class="muscle" id="triceps_brachii_l" d="M46 116 Q36 136 37 168 Q43 180 54 177 Q64 173 64 150 L58 116Z" fill="url(#muscleGrad)" stroke="#a08070" stroke-width="0.8"/>
<path class="muscle" id="triceps_brachii_r" d="M154 116 Q164 136 163 168 Q157 180 146 177 Q136 173 136 150 L142 116Z" fill="url(#muscleGrad)" stroke="#a08070" stroke-width="0.8"/>

<!-- RHOMBOIDS -->
<path class="muscle" id="rhomboid_major_l" d="M100 124 L70 140 L72 155 L100 152Z" fill="url(#muscleGrad)" stroke="#a08070" stroke-width="0.7"/>
<path class="muscle" id="rhomboid_major_r" d="M100 124 L130 140 L128 155 L100 152Z" fill="url(#muscleGrad)" stroke="#a08070" stroke-width="0.7"/>

<!-- LATS (female) -->
<path class="muscle" id="latissimus_dorsi_l" d="M60 128 Q48 155 46 195 Q52 212 68 206 L80 196 L80 155 Q72 145 68 130Z" fill="url(#muscleGrad)" stroke="#a08070" stroke-width="0.9"/>
<path class="muscle" id="latissimus_dorsi_r" d="M140 128 Q152 155 154 195 Q148 212 132 206 L120 196 L120 155 Q128 145 132 130Z" fill="url(#muscleGrad)" stroke="#a08070" stroke-width="0.9"/>

<!-- ERECTOR SPINAE -->
<path class="muscle" id="erector_spinae_l" d="M93 155 L90 208 L96 215 L100 208 L100 155Z" fill="url(#muscleGrad)" stroke="#a08070" stroke-width="0.8"/>
<path class="muscle" id="erector_spinae_r" d="M107 155 L110 208 L104 215 L100 208 L100 155Z" fill="url(#muscleGrad)" stroke="#a08070" stroke-width="0.8"/>
<line x1="100" y1="86" x2="100" y2="215" stroke="#b0a090" stroke-width="0.8" opacity="0.5"/>

<!-- TORSO (female hourglass back) -->
<path class="skin" d="M62 86 L42 126 L40 205 L54 220 L66 214 L66 196 L44 200 L42 136 L56 100Z" fill="#e8d0b8" stroke="#c09878" stroke-width="1"/>
<path class="skin" d="M138 86 L158 126 L160 205 L146 220 L134 214 L134 196 L156 200 L158 136 L144 100Z" fill="#e8d0b8" stroke="#c09878" stroke-width="1"/>

<!-- FOREARMS -->
<path class="muscle" id="brachioradialis_l" d="M36 180 Q28 200 30 228 Q36 238 46 234 L49 186Z" fill="url(#muscleGrad)" stroke="#a08070" stroke-width="0.7"/>
<path class="muscle" id="brachioradialis_r" d="M164 180 Q172 200 170 228 Q164 238 154 234 L151 186Z" fill="url(#muscleGrad)" stroke="#a08070" stroke-width="0.7"/>

<!-- HANDS -->
<ellipse class="skin" cx="40" cy="252" rx="10" ry="13" fill="url(#skinGrad)" stroke="#c09878" stroke-width="1"/>
<ellipse class="skin" cx="160" cy="252" rx="10" ry="13" fill="url(#skinGrad)" stroke="#c09878" stroke-width="1"/>

<!-- GLUTES (female, larger/rounder) -->
<path class="muscle" id="gluteus_maximus_l" d="M56 212 Q42 232 44 262 Q54 280 84 272 L88 260 L80 215Z" fill="url(#muscleGrad)" stroke="#a08070" stroke-width="1"/>
<path class="muscle" id="gluteus_maximus_r" d="M144 212 Q158 232 156 262 Q146 280 116 272 L112 260 L120 215Z" fill="url(#muscleGrad)" stroke="#a08070" stroke-width="1"/>
<path d="M84 272 Q100 278 116 272" stroke="#a08070" stroke-width="1.2" fill="none"/>
<path class="muscle" id="gluteus_medius_l" d="M56 204 L58 212 L80 215 L86 198 Q72 192 58 198Z" fill="#c8b090" stroke="#a08070" stroke-width="0.7" opacity="0.8"/>
<path class="muscle" id="gluteus_medius_r" d="M144 204 L142 212 L120 215 L114 198 Q128 192 142 198Z" fill="#c8b090" stroke="#a08070" stroke-width="0.7" opacity="0.8"/>

<!-- HAMSTRINGS (female) -->
<path class="muscle" id="biceps_femoris_l" d="M58 268 Q46 296 48 340 Q56 358 72 354 L76 340 L74 268Z" fill="url(#muscleGrad)" stroke="#a08070" stroke-width="0.8"/>
<path class="muscle" id="semitendinosus_l" d="M80 268 L82 348 Q88 358 94 354 L94 268Z" fill="url(#muscleGrad)" stroke="#a08070" stroke-width="0.8"/>
<path class="muscle" id="semimembranosus_l" d="M86 268 L88 348 Q98 360 102 353 L100 268Z" fill="url(#muscleGrad)" stroke="#a08070" stroke-width="0.7" opacity="0.9"/>

<path class="muscle" id="biceps_femoris_r" d="M142 268 Q154 296 152 340 Q144 358 128 354 L124 340 L126 268Z" fill="url(#muscleGrad)" stroke="#a08070" stroke-width="0.8"/>
<path class="muscle" id="semitendinosus_r" d="M120 268 L118 348 Q112 358 106 354 L106 268Z" fill="url(#muscleGrad)" stroke="#a08070" stroke-width="0.8"/>
<path class="muscle" id="semimembranosus_r" d="M114 268 L112 348 Q102 360 98 353 L100 268Z" fill="url(#muscleGrad)" stroke="#a08070" stroke-width="0.7" opacity="0.9"/>

<!-- CALVES (female) -->
<path class="muscle" id="gastrocnemius_l" d="M56 358 Q44 384 46 420 Q54 438 72 434 L76 426 L74 358Z" fill="url(#muscleGrad)" stroke="#a08070" stroke-width="0.8"/>
<path class="muscle" id="soleus_l" d="M75 364 L76 434 Q84 442 90 436 Q92 408 88 364Z" fill="url(#muscleGrad)" stroke="#a08070" stroke-width="0.7" opacity="0.88"/>
<path class="muscle" id="gastrocnemius_r" d="M144 358 Q156 384 154 420 Q146 438 128 434 L124 426 L126 358Z" fill="url(#muscleGrad)" stroke="#a08070" stroke-width="0.8"/>
<path class="muscle" id="soleus_r" d="M125 364 L124 434 Q116 442 110 436 Q108 408 112 364Z" fill="url(#muscleGrad)" stroke="#a08070" stroke-width="0.7" opacity="0.88"/>

<!-- ACHILLES -->
<path class="tendon" d="M75 432 L78 450 Q86 455 90 450 L88 432Z" fill="#d8c8a8" stroke="#b0a080" stroke-width="0.8"/>
<path class="tendon" d="M125 432 L122 450 Q114 455 110 450 L112 432Z" fill="#d8c8a8" stroke="#b0a080" stroke-width="0.8"/>

<!-- FEET -->
<path class="skin" d="M48 438 Q38 446 34 454 Q36 463 56 461 Q68 459 74 451 L74 438Z" fill="url(#skinGrad)" stroke="#c09878" stroke-width="1"/>
<path class="skin" d="M152 438 Q162 446 166 454 Q164 463 144 461 Q132 459 126 451 L126 438Z" fill="url(#skinGrad)" stroke="#c09878" stroke-width="1"/>
</svg>
"""

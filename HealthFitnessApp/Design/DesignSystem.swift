// DesignSystem.swift — "Living body atlas at dawn".
// Deep ink-green ground, lime pulse, amber dawn light. Every screen
// carries the pulse-line motif and dawn gradient; the body atlas on
// Today lights up muscle nodes from real logged activity.

import SwiftUI

enum Palette {
    static let ink = Color(red: 0.04, green: 0.13, blue: 0.10)
    static let pine = Color(red: 0.07, green: 0.30, blue: 0.22)
    static let moss = Color(red: 0.16, green: 0.45, blue: 0.30)
    static let lime = Color(red: 0.62, green: 0.90, blue: 0.25)
    static let amber = Color(red: 0.98, green: 0.65, blue: 0.18)
    static let dawn = Color(red: 0.99, green: 0.85, blue: 0.55)
    static let cream = Color(red: 0.97, green: 0.96, blue: 0.90)
    static let coral = Color(red: 0.95, green: 0.42, blue: 0.32)
    static let sky = Color(red: 0.35, green: 0.75, blue: 0.85)
}


// MARK: - Centred symbols, circular icon controls, stable values
//
// Alignment rules for every icon in the app:
// - A symbol always sits in a fixed square frame, centred, at an
//   explicit point size and weight, so repeated controls (plus,
//   chevron, check, star, trash) are identical and form straight
//   columns regardless of each glyph's natural bounding box.
// - Never use a badge-baked symbol (bell.badge.fill,
//   person.crop.circle.badge.questionmark) where centring matters:
//   the baked badge widens the glyph box and pushes the main shape
//   off-centre. Use the plain symbol plus a badge dot overlay,
//   which cannot shift the icon.
// - Live numeric text never animates its characters: no
//   contentTransition(.numericText()), monospaced digits, and a
//   fixed-width trailing column, so dragging a slider cannot make
//   characters roll, vanish, or shove neighbouring layout around.

/// SF Symbol centred in a fixed square frame at a fixed size/weight.
struct CentredSymbol: View {
    var symbol: String
    var size: CGFloat = 16
    var weight: Font.Weight = .semibold
    /// Square frame side; defaults to the symbol size. Pass a larger
    /// frame for wide glyphs (barcode.viewfinder, figure.*) so the
    /// glyph is centred inside the frame instead of overflowing it.
    var frameSize: CGFloat?

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: size, weight: weight))
            .symbolRenderingMode(.monochrome)
            .frame(width: frameSize ?? size, height: frameSize ?? size,
                   alignment: .center)
    }
}

/// Symbol centred in a filled circle of fixed diameter. The optional
/// badge dot is an overlay: it never participates in layout, so it
/// cannot push the symbol off-centre.
struct CircularIconBadge: View {
    var symbol: String
    var diameter: CGFloat = 28
    var iconSize: CGFloat = 13
    var weight: Font.Weight = .semibold
    var foreground: Color
    var background: Color
    var badgeColor: Color?

    var body: some View {
        ZStack(alignment: .center) {
            Circle().fill(background)
            CentredSymbol(symbol: symbol, size: iconSize, weight: weight,
                          frameSize: diameter)
                .foregroundStyle(foreground)
        }
        .frame(width: diameter, height: diameter, alignment: .center)
        .overlay(alignment: .topTrailing) {
            if let badgeColor {
                Circle()
                    .fill(badgeColor)
                    .frame(width: 9, height: 9)
                    .overlay(Circle().stroke(Color.white.opacity(0.9),
                                             lineWidth: 1.5))
                    .offset(x: 1, y: -1)
            }
        }
        .accessibilityHidden(true)
    }
}

/// Tappable version of CircularIconBadge: same fixed diameter and
/// symbol size for every repeated control in a column.
struct CircularIconButton: View {
    var symbol: String
    var label: String
    var diameter: CGFloat = 36
    var iconSize: CGFloat = 15
    var weight: Font.Weight = .semibold
    var foreground: Color
    var background: Color
    var badgeColor: Color?
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            CircularIconBadge(symbol: symbol, diameter: diameter,
                              iconSize: iconSize, weight: weight,
                              foreground: foreground, background: background,
                              badgeColor: badgeColor)
                .contentShape(Circle())
        }
        .buttonStyle(.pressable)
        .accessibilityLabel(label)
    }
}

/// Icon + text where the icon occupies a fixed square frame, so the
/// text starts at the same x in every row of a repeated list/grid.
struct IconTextLabel: View {
    var title: String
    var symbol: String
    var iconSize: CGFloat = 13
    var iconFrame: CGFloat = 20
    var spacing: CGFloat = 7

    var body: some View {
        HStack(alignment: .center, spacing: spacing) {
            CentredSymbol(symbol: symbol, size: iconSize,
                          frameSize: iconFrame)
            Text(title)
        }
    }
}

/// List-row label: centred symbol in a fixed 28 pt circle chip, so
/// every row title in the list aligns in one column.
struct AlignedIconLabel: View {
    var title: String
    var symbol: String
    var color: Color
    var showsBadge: Bool = false

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            CircularIconBadge(symbol: symbol, diameter: 28, iconSize: 13,
                              foreground: color,
                              background: color.opacity(0.16),
                              badgeColor: showsBadge ? Palette.coral : nil)
            Text(title)
        }
    }
}

extension Text {
    /// Monospaced digits for values that change while the user
    /// interacts. Returns Text so Text-only modifiers
    /// (minimumScaleFactor) still chain after it. No value text in
    /// the app uses an animated content transition; slider-adjacent
    /// values additionally pin .contentTransition(.identity) with a
    /// nil-animation transaction at the end of their modifier chain.
    func stableNumericText() -> Text {
        monospacedDigit()
    }
}

/// Slider with a fixed-width, trailing-aligned, monospaced value
/// column. The column is sized for the longest label the slider can
/// produce (including format switches such as "950 ml" -> "1.0 L"
/// and "Sleep: not set" -> "14.0 hours"), scaled with Dynamic Type,
/// so the title, value, and track never jump while dragging.
struct SliderValueRow: View {
    var title: String
    @Binding var value: Double
    var range: ClosedRange<Double>
    var step: Double
    var valueLabel: String
    var tint: Color
    @ScaledMetric(relativeTo: .body) private var valueWidth: CGFloat = 88

    init(title: String, value: Binding<Double>,
         range: ClosedRange<Double>, step: Double, valueLabel: String,
         valueWidth: CGFloat, tint: Color) {
        self.title = title
        self._value = value
        self.range = range
        self.step = step
        self.valueLabel = valueLabel
        self.tint = tint
        self._valueWidth = ScaledMetric(wrappedValue: valueWidth,
                                        relativeTo: .body)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Text(title).lineLimit(1)
                Spacer(minLength: 12)
                Text(valueLabel)
                    .stableNumericText()
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                    .frame(width: valueWidth, alignment: .trailing)
                    .contentTransition(.identity)
                    .transaction { $0.animation = nil }
            }
            Slider(value: $value, in: range, step: step)
                .tint(tint)
                .accessibilityLabel(title)
                .accessibilityValue(valueLabel)
        }
    }
}

/// Stepper label with the value in a fixed-width trailing column,
/// so the +/- controls never shift as the value gains a digit.
@ViewBuilder
func stepperLabel(_ title: String, _ value: String,
                  valueWidth: CGFloat = 44) -> some View {
    HStack(alignment: .firstTextBaseline, spacing: 12) {
        Text(title).lineLimit(1)
        Spacer(minLength: 12)
        Text(value)
            .stableNumericText()
            .lineLimit(1)
            .minimumScaleFactor(0.85)
            .frame(width: valueWidth, alignment: .trailing)
            .contentTransition(.identity)
            .transaction { $0.animation = nil }
    }
}

/// Dawn gradient background that adapts to light/dark appearance.
struct DawnBackground: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        LinearGradient(
            colors: scheme == .dark
                ? [Palette.ink, Palette.pine.opacity(0.85), Color.black]
                : [Palette.cream, Palette.dawn.opacity(0.45), Palette.lime.opacity(0.18)],
            startPoint: .top, endPoint: .bottom)
        .ignoresSafeArea()
    }
}

/// The signature ECG-style pulse line, drawn (never an image).
struct PulseLine: Shape {
    var amplitude: CGFloat = 1

    var animatableData: CGFloat {
        get { amplitude }
        set { amplitude = newValue }
    }

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let mid = rect.midY
        let h = rect.height * 0.42 * amplitude
        let points: [(CGFloat, CGFloat)] = [
            (0, 0), (0.22, 0), (0.30, -0.35), (0.38, 0.25),
            (0.46, -1), (0.54, 0.55), (0.60, 0), (0.78, 0),
            (0.84, -0.3), (0.90, 0), (1, 0)
        ]
        for (index, point) in points.enumerated() {
            let location = CGPoint(x: rect.minX + point.0 * rect.width,
                                   y: mid + point.1 * h)
            if index == 0 { path.move(to: location) } else { path.addLine(to: location) }
        }
        return path
    }
}

struct PulseDivider: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var drawn = false

    var body: some View {
        PulseLine(amplitude: drawn || reduceMotion ? 1 : 0.15)
            .stroke(Palette.lime, style: StrokeStyle(lineWidth: 2, lineCap: .round,
                                                     lineJoin: .round))
            .frame(height: 26)
            .animation(reduceMotion ? nil
                       : .spring(response: 0.9, dampingFraction: 0.65),
                       value: drawn)
            .onAppear { drawn = true }
            .accessibilityHidden(true)
    }
}

struct Card<Content: View>: View {
    @Environment(\.colorScheme) private var scheme
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(scheme == .dark ? Color.white.opacity(0.07)
                                          : Color.white.opacity(0.82)))
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(Palette.moss.opacity(0.25), lineWidth: 1))
    }
}

struct RingView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var fraction: Double
    var color: Color
    var label: String
    var value: String
    var size: CGFloat = 92

    var body: some View {
        VStack(spacing: 6) {
            ZStack {
                Circle().stroke(color.opacity(0.18), lineWidth: 10)
                Circle()
                    .trim(from: 0, to: CGFloat(HealthLogic.fraction(fraction, of: 1)))
                    .stroke(color, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(reduceMotion ? nil
                               : .spring(response: 0.7, dampingFraction: 0.8),
                               value: fraction)
                Text(value)
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .stableNumericText()
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                    .frame(width: size - 20, alignment: .center)
            }
            .frame(width: size, height: size)
            Text(label)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(label): \(value)")
    }
}

struct MacroBar: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var label: String
    var grams: Double
    var target: Double
    var color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(label).font(.subheadline.weight(.semibold))
                    .lineLimit(1).minimumScaleFactor(0.8)
                Spacer()
                Text("\(Int(grams.rounded())) / \(Int(target.rounded())) g")
                    .font(.subheadline)
                    .stableNumericText()
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .frame(minWidth: 92, alignment: .trailing)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(color.opacity(0.18))
                    Capsule().fill(color)
                        .frame(width: geo.size.width
                               * CGFloat(HealthLogic.fraction(grams, of: target)))
                        .animation(reduceMotion ? nil
                                   : .spring(response: 0.65, dampingFraction: 0.85),
                                   value: grams)
                }
            }
            .frame(height: 10)
        }
    }
}

/// Drawn food visual: a plate with category shapes in the food's hue.
/// Original in-app art — no copied photography.
struct FoodArtView: View {
    var food: FoodItem
    var size: CGFloat = 56

    var body: some View {
        ZStack {
            Circle()
                .fill(Color(hue: food.hue, saturation: 0.35, brightness: 0.92))
            Circle()
                .stroke(Color.white.opacity(0.85), lineWidth: size * 0.06)
                .padding(size * 0.10)
            Circle()
                .fill(Color(hue: food.hue, saturation: 0.65, brightness: 0.75)
                      .opacity(0.55))
                .frame(width: size * 0.52, height: size * 0.52)
                .offset(x: -size * 0.08, y: size * 0.06)
            CentredSymbol(symbol: food.symbol, size: size * 0.34,
                          frameSize: size)
                .foregroundStyle(Color(hue: food.hue, saturation: 0.8, brightness: 0.38))
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// Living body atlas: an abstract drawn figure whose muscle nodes glow
/// lime when trained recently and amber at dawn. `litMuscles` comes
/// from real logged sessions; `energy` (0...1) drives pulse height.
struct BodyAtlasView: View {
    var litMuscles: Set<String>
    var energy: Double
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var breathe = false

    private var nodes: [(String, CGFloat, CGFloat)] {
        [("Shoulders", 0.30, 0.24), ("Shoulders", 0.70, 0.24),
         ("Chest", 0.50, 0.30), ("Arms", 0.20, 0.44), ("Arms", 0.80, 0.44),
         ("Core", 0.50, 0.46), ("Back", 0.50, 0.36),
         ("Glutes", 0.50, 0.58), ("Legs", 0.42, 0.76), ("Legs", 0.58, 0.76),
         ("Calves", 0.42, 0.92), ("Calves", 0.58, 0.92)]
    }

    var body: some View {
        ZStack {
            // Dawn sun behind the figure.
            Circle()
                .fill(RadialGradient(colors: [Palette.amber.opacity(0.85),
                                              Palette.amber.opacity(0)],
                                     center: .center, startRadius: 4, endRadius: 130))
                .frame(width: 260, height: 260)
                .offset(y: -30)
            Canvas { context, size in
                let w = size.width
                let h = size.height
                // Figure silhouette (abstract atlas plate, drawn paths).
                var figure = Path()
                figure.addEllipse(in: CGRect(x: w * 0.44, y: h * 0.02,
                                             width: w * 0.12, height: h * 0.11))
                var torso = Path()
                torso.move(to: CGPoint(x: w * 0.34, y: h * 0.20))
                torso.addQuadCurve(to: CGPoint(x: w * 0.42, y: h * 0.56),
                                   control: CGPoint(x: w * 0.36, y: h * 0.42))
                torso.addLine(to: CGPoint(x: w * 0.44, y: h * 0.96))
                torso.addLine(to: CGPoint(x: w * 0.50, y: h * 0.62))
                torso.addLine(to: CGPoint(x: w * 0.56, y: h * 0.96))
                torso.addLine(to: CGPoint(x: w * 0.58, y: h * 0.56))
                torso.addQuadCurve(to: CGPoint(x: w * 0.66, y: h * 0.20),
                                   control: CGPoint(x: w * 0.64, y: h * 0.42))
                torso.addQuadCurve(to: CGPoint(x: w * 0.34, y: h * 0.20),
                                   control: CGPoint(x: w * 0.50, y: h * 0.13))
                figure.addPath(torso)
                // Arms.
                for side in [CGFloat(-1), CGFloat(1)] {
                    var arm = Path()
                    arm.move(to: CGPoint(x: w * (0.5 + side * 0.15), y: h * 0.22))
                    arm.addQuadCurve(
                        to: CGPoint(x: w * (0.5 + side * 0.31), y: h * 0.52),
                        control: CGPoint(x: w * (0.5 + side * 0.30), y: h * 0.36))
                    context.stroke(arm, with: .color(Palette.pine.opacity(0.75)),
                                   style: StrokeStyle(lineWidth: w * 0.055,
                                                      lineCap: .round))
                }
                context.fill(figure, with: .color(Palette.pine.opacity(0.75)))
                context.stroke(figure, with: .color(Palette.lime.opacity(0.5)),
                               lineWidth: 1.5)
                // Muscle nodes.
                for (muscle, x, y) in nodes {
                    let lit = litMuscles.contains(muscle)
                    let radius = lit ? w * 0.028 : w * 0.016
                    let rect = CGRect(x: w * x - radius, y: h * y - radius,
                                      width: radius * 2, height: radius * 2)
                    context.fill(Path(ellipseIn: rect),
                                 with: .color(lit ? Palette.lime
                                                  : Palette.dawn.opacity(0.55)))
                    if lit {
                        let halo = rect.insetBy(dx: -radius, dy: -radius)
                        context.fill(Path(ellipseIn: halo),
                                     with: .color(Palette.lime.opacity(0.25)))
                    }
                }
            }
            .scaleEffect(reduceMotion ? 1 : (breathe ? 1.015 : 0.995))
            .animation(reduceMotion ? nil
                       : .easeInOut(duration: 2.6).repeatForever(autoreverses: true),
                       value: breathe)
            .onAppear { breathe = true }
            PulseLine(amplitude: CGFloat(0.5 + energy))
                .stroke(Palette.lime,
                        style: StrokeStyle(lineWidth: 2.5, lineCap: .round,
                                           lineJoin: .round))
                .frame(height: 44)
                .padding(.horizontal, 18)
                .offset(y: 108)
                .opacity(0.9)
                .animation(reduceMotion ? nil
                           : .spring(response: 0.8, dampingFraction: 0.7),
                           value: energy)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 300)
        .clipped()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(litMuscles.isEmpty
            ? "Body atlas. No muscles trained yet this week."
            : "Body atlas. Recently trained: \(litMuscles.sorted().joined(separator: ", ")).")
    }
}


// MARK: - Motion (every animation honours Reduce Motion)

/// Press feedback: a gentle scale-down while touched.
struct PressableButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.96 : 1)
            .opacity(configuration.isPressed ? 0.88 : 1)
            .animation(reduceMotion ? nil
                       : .spring(response: 0.3, dampingFraction: 0.7),
                       value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == PressableButtonStyle {
    static var pressable: PressableButtonStyle { PressableButtonStyle() }
}

/// Staggered card entrance: fade + rise, delayed by position.
struct CardEntranceModifier: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var index: Int
    @State private var shown = false

    func body(content: Content) -> some View {
        content
            .opacity(shown || reduceMotion ? 1 : 0)
            .offset(y: shown || reduceMotion ? 0 : 18)
            .onAppear {
                guard !shown else { return }
                if reduceMotion {
                    shown = true
                } else {
                    withAnimation(.spring(response: 0.55, dampingFraction: 0.85)
                        .delay(Double(min(index, 10)) * 0.06)) {
                        shown = true
                    }
                }
            }
    }
}

/// Tab content entrance: crossfade + slight slide each time the tab
/// becomes visible again (reset on disappear, animate on appear).
struct TabEntranceModifier: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = false

    func body(content: Content) -> some View {
        content
            .opacity(shown || reduceMotion ? 1 : 0)
            .offset(y: shown || reduceMotion ? 0 : 14)
            .onAppear {
                if reduceMotion {
                    shown = true
                } else {
                    withAnimation(.easeOut(duration: 0.32)) { shown = true }
                }
            }
            .onDisappear { shown = false }
    }
}

/// Consistent sheet presentation: detents, drag indicator, rounded
/// corners. Applied to the sheet's root view.
struct SheetPolishModifier: ViewModifier {
    var detents: Set<PresentationDetent>

    func body(content: Content) -> some View {
        content
            .presentationDetents(detents)
            .presentationDragIndicator(.visible)
            .presentationCornerRadius(28)
    }
}

extension View {
    func cardEntrance(_ index: Int) -> some View {
        modifier(CardEntranceModifier(index: index))
    }

    func tabEntrance() -> some View {
        modifier(TabEntranceModifier())
    }

    func sheetPolish(detents: Set<PresentationDetent> = [.large]) -> some View {
        modifier(SheetPolishModifier(detents: detents))
    }
}

/// Widget-style card header: symbol chip, title, optional trailing text.
struct WidgetHeader: View {
    var title: String
    var symbol: String
    var color: Color
    var trailing: String?

    var body: some View {
        HStack(spacing: 8) {
            CentredSymbol(symbol: symbol, size: 14, weight: .bold,
                          frameSize: 28)
                .foregroundStyle(color)
                .background(RoundedRectangle(cornerRadius: 9)
                    .fill(color.opacity(0.16)))
            Text(title)
                .font(.headline)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Spacer()
            if let trailing {
                Text(trailing)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

struct SampleBadge: View {
    var body: some View {
        IconTextLabel(title: "Sample data (placeholder)",
                      symbol: "person.crop.circle",
                      iconSize: 13, iconFrame: 18, spacing: 6)
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(Capsule().fill(Palette.amber.opacity(0.25)))
    }
}

struct DisclaimerText: View {
    var body: some View {
        Text("Vitalis gives general wellness estimates only and is not medical "
             + "advice. Talk to a qualified health professional before changing "
             + "your diet, exercise, or treatment.")
            .font(.footnote)
            .foregroundStyle(.secondary)
    }
}

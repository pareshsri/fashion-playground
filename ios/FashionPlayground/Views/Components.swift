import SwiftUI

// MARK: - iOS 18 zoom transition, plain push on iOS 17

extension View {
    @ViewBuilder
    func zoomTransition(id: String, in ns: Namespace.ID) -> some View {
        if #available(iOS 18.0, *) {
            self.navigationTransition(.zoom(sourceID: id, in: ns))
        } else {
            self
        }
    }

    @ViewBuilder
    func zoomSource(id: String, in ns: Namespace.ID) -> some View {
        if #available(iOS 18.0, *) {
            self.matchedTransitionSource(id: id, in: ns)
        } else {
            self
        }
    }
}

// MARK: - Buttons

/// The main call to action: a black capsule.
struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(.body, design: .default, weight: .semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 22)
            .frame(minHeight: 50)
            .background(Capsule().fill(Color.ink))
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.spring(duration: 0.25), value: configuration.isPressed)
    }
}

/// Secondary: a soft grey capsule.
struct SoftButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(.subheadline, weight: .semibold))
            .foregroundStyle(Color.ink)
            .padding(.horizontal, 16)
            .frame(minHeight: 44)
            .background(Capsule().fill(Color(.secondarySystemFill)))
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.spring(duration: 0.25), value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == PrimaryButtonStyle { static var primary: PrimaryButtonStyle { .init() } }
extension ButtonStyle where Self == SoftButtonStyle { static var soft: SoftButtonStyle { .init() } }

/// Small uppercase label above titles.
struct Eyebrow: View {
    let text: String
    var color: Color = .secondary
    var body: some View {
        Text(text.uppercased())
            .font(.system(size: 11, weight: .bold))
            .tracking(1.4)
            .foregroundStyle(color)
    }
}

// MARK: - Wordmark

struct Wordmark: View {
    var size: CGFloat = 22
    var body: some View {
        VStack(alignment: .leading, spacing: -size * 0.28) {
            Text("fashion")
            HStack(spacing: 0) {
                Text("playground")
                Text(".").foregroundStyle(Color.gold)
            }
        }
        .font(.system(size: size, weight: .black))
        .tracking(-size * 0.04)
        .foregroundStyle(Color.ink)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Fashion Playground")
    }
}

// MARK: - Stamp overlay (round result)

struct StampAction: Identifiable {
    let id = UUID()
    let title: String
    var primary = false
    let run: () -> Void
}

struct StampOverlay: View {
    let title: String
    let line: String
    var tint: Color = .ink
    var actions: [StampAction]

    @State private var shown = false
    @State private var sparkle = false

    var body: some View {
        ZStack {
            Rectangle().fill(.ultraThinMaterial).ignoresSafeArea()
                .opacity(shown ? 1 : 0)

            VStack(spacing: 22) {
                ZStack {
                    ForEach(0..<14, id: \.self) { i in
                        let a = Double(i) / 14 * 2 * .pi
                        let r: CGFloat = sparkle ? CGFloat(120 + (i % 3) * 26) : 30
                        Image(systemName: "sparkle")
                            .font(.system(size: CGFloat(10 + (i % 4) * 5), weight: .bold))
                            .foregroundStyle(i % 3 == 0 ? Color.gold : tint)
                            .offset(x: cos(a) * r, y: sin(a) * r * 0.62)
                            .opacity(sparkle ? 0 : 1)
                            .scaleEffect(sparkle ? 1.2 : 0.3)
                    }
                    Text(title)
                        .font(.system(size: 40, weight: .black))
                        .tracking(-1)
                        .foregroundStyle(tint)
                        .padding(.horizontal, 22)
                        .padding(.vertical, 10)
                        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(tint, lineWidth: 4))
                        .rotationEffect(.degrees(shown ? -6 : -18))
                        .scaleEffect(shown ? 1 : 2.4)
                        .opacity(shown ? 1 : 0)
                }
                Text(line)
                    .font(.headline)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 32)
                    .opacity(shown ? 1 : 0)

                HStack(spacing: 10) {
                    ForEach(actions) { a in
                        if a.primary {
                            Button(a.title) { FX.tap(); a.run() }.buttonStyle(.primary)
                        } else {
                            Button(a.title) { FX.tap(); a.run() }.buttonStyle(.soft)
                        }
                    }
                }
                .opacity(shown ? 1 : 0)
                .offset(y: shown ? 0 : 16)
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.42, dampingFraction: 0.62)) { shown = true }
            withAnimation(.easeOut(duration: 1.1).delay(0.12)) { sparkle = true }
        }
        .transition(.opacity)
    }
}

// MARK: - Confetti

struct ConfettiView: View {
    private struct Bit { let x: Double; let speed: Double; let spin: Double; let size: Double; let color: Color; let delay: Double }
    private let bits: [Bit] = (0..<90).map { _ in
        Bit(x: .random(in: 0...1), speed: .random(in: 0.25...0.6), spin: .random(in: -6...6),
            size: .random(in: 6...11),
            color: [Color.gold, .ink, Color(hex: "#B8552E"), Color(hex: "#2F4B7C"), Color(hex: "#5C6A3C")].randomElement()!,
            delay: .random(in: 0...0.8))
    }
    @State private var start = Date()

    var body: some View {
        TimelineView(.animation) { tl in
            Canvas { ctx, size in
                let t = tl.date.timeIntervalSince(start)
                for b in bits {
                    let tt = t - b.delay
                    guard tt > 0 else { continue }
                    let y = -20 + tt * b.speed * size.height
                    guard y < size.height + 20 else { continue }
                    let x = b.x * size.width + sin(tt * 3 + b.spin) * 18
                    var c = ctx
                    c.translateBy(x: x, y: y)
                    c.rotate(by: .radians(tt * b.spin))
                    c.fill(Path(CGRect(x: -b.size / 2, y: -b.size / 4, width: b.size, height: b.size / 2)), with: .color(b.color))
                }
            }
        }
        .allowsHitTesting(false)
        .ignoresSafeArea()
    }
}

// MARK: - Clock gauge (Spot timer)

struct ClockGauge: View {
    let remaining: Double
    let total: Double

    private var frac: Double { max(0, min(1, remaining / total)) }
    /// Green (120°) to red (0°) as time runs out.
    private var color: Color { Color(hue: frac * 0.33, saturation: 0.78, brightness: 0.78) }

    var body: some View {
        ZStack {
            Circle().fill(Color(.systemBackground))
            ForEach(0..<12, id: \.self) { i in
                Capsule().fill(Color.secondary.opacity(0.35))
                    .frame(width: 2, height: 5)
                    .offset(y: -25)
                    .rotationEffect(.degrees(Double(i) * 30))
            }
            Circle().trim(from: 0, to: frac)
                .stroke(color, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.linear(duration: 0.1), value: frac)
            Capsule().fill(color)
                .frame(width: 2.5, height: 16)
                .offset(y: -8)
                .rotationEffect(.degrees(-(1 - frac) * 360))
                .animation(.linear(duration: 0.1), value: frac)
                .opacity(0.4)
            Text("\(Int(remaining.rounded(.up)))")
                .font(.system(size: 22, weight: .black, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(color)
                .contentTransition(.numericText(countsDown: true))
                .animation(.snappy, value: Int(remaining.rounded(.up)))
        }
        .frame(width: 66, height: 66)
        .shadow(color: .black.opacity(0.08), radius: 10, y: 4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(Int(remaining.rounded(.up))) seconds left")
    }
}

// MARK: - Credit sheet

struct CreditRow: View {
    let title: String
    let by: String
    let license: String
    let page: String
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.subheadline.weight(.semibold))
            Text("\(by) · \(license)").font(.footnote).foregroundStyle(.secondary)
            if let url = URL(string: page) {
                Link("View on Wikimedia Commons", destination: url).font(.footnote.weight(.semibold))
            }
        }
        .padding(.vertical, 4)
    }
}

/// A one-line toast that floats above the bottom bar.
struct Toast: ViewModifier {
    @Binding var text: String?
    func body(content: Content) -> some View {
        content.overlay(alignment: .bottom) {
            if let t = text {
                Text(t)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16).padding(.vertical, 10)
                    .background(Capsule().fill(Color.ink))
                    .padding(.bottom, 90)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .task(id: t) {
                        try? await Task.sleep(for: .seconds(1.8))
                        withAnimation { text = nil }
                    }
            }
        }
        .animation(.spring(duration: 0.35), value: text)
    }
}

extension View {
    func toast(_ text: Binding<String?>) -> some View { modifier(Toast(text: text)) }
}

import SwiftUI

struct ThenNowView: View {
    @Environment(AppState.self) private var state
    @Environment(\.dismiss) private var dismiss

    private let pairs = Catalog.shared.pairs

    @State private var index = 0
    @State private var revealed = false
    @State private var drag: CGFloat = 0          // curtain drag progress, 0…1
    @State private var finale = false
    @State private var toast: String?
    @State private var credits = false
    @State private var direction: Edge = .trailing

    private var P: TNPair { pairs[index] }
    private var isLast: Bool { index == pairs.count - 1 }
    private var savedID: String { "pair:\(index)" }

    var body: some View {
        GeometryReader { geo in
            ScrollView {
                VStack(spacing: 18) {
                    header
                    cards(width: geo.size.width - 32)
                        .id(index)
                        .transition(.asymmetric(insertion: .move(edge: direction).combined(with: .opacity),
                                                removal: .opacity))
                    insight
                }
                .padding(.horizontal, 16)
                .padding(.top, 4)
                .padding(.bottom, 16)
                .frame(minHeight: geo.size.height - 80, alignment: .center)
            }
            .scrollBounceBehavior(.basedOnSize)
            .safeAreaInset(edge: .bottom) { bottomBar }
        }
        .background(Color.paper)
        .gesture(swipe)
        .overlay {
            if finale {
                ZStack {
                    ConfettiView()
                    StampOverlay(title: "ALL PAIRS SEEN",
                                 line: "\(pairs.count) ideas, then and now",
                                 tint: .ok,
                                 actions: [
                                    StampAction(title: "Start again", primary: true) { finale = false; go(0) },
                                    StampAction(title: "All games") { dismiss() },
                                 ])
                }
            }
        }
        .toast($toast)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("Pair \(index + 1) of \(pairs.count)")
                    .font(.subheadline.weight(.semibold)).monospacedDigit()
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button { credits = true } label: { Image(systemName: "info.circle") }
                    .accessibilityLabel("Photo credits")
            }
        }
        .sheet(isPresented: $credits) { creditSheet }
        .onAppear { index = min(state.pairIndex, pairs.count - 1) }
    }

    // MARK: Pieces

    private var header: some View {
        VStack(spacing: 4) {
            Text("Then vs Now")
                .font(.system(size: 26, weight: .black))
                .tracking(-0.6)
            Text(P.theme)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
        }
        .multilineTextAlignment(.center)
    }

    private func cards(width: CGFloat) -> some View {
        let w = min((width - 12) / 2, 300)
        return HStack(alignment: .top, spacing: 12) {
            side(P.then, label: "Then", w: w, isNow: false)
            side(P.now, label: "Now", w: w, isNow: true)
        }
        .frame(maxWidth: .infinity)
    }

    private func side(_ s: TNSide, label: String, w: CGFloat, isNow: Bool) -> some View {
        let h = w * 4 / 3
        return VStack(alignment: .leading, spacing: 10) {
            ZStack {
                Photo(name: s.id, alignment: .top)
                if isNow && !revealed { curtain(w: w, h: h) }
            }
            .frame(width: w, height: h)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .shadow(color: .black.opacity(0.08), radius: 12, y: 6)

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(s.when).font(.system(size: 15, weight: .heavy))
                    Eyebrow(text: label, color: isNow ? Color(hex: "#2F4B7C") : Color(hex: "#B8552E"))
                }
                Text(s.place).font(.footnote.weight(.semibold)).foregroundStyle(.secondary)
                Text(s.line)
                    .font(.footnote)
                    .foregroundStyle(Color.ink.opacity(0.8))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .redacted(reason: isNow && !revealed ? .placeholder : [])
            .animation(.easeOut(duration: 0.4), value: revealed)
        }
        .frame(width: w)
    }

    /// Frosted cover over the Now photo: tap it, or drag it up, to reveal.
    private func curtain(w: CGFloat, h: CGFloat) -> some View {
        ZStack {
            Rectangle().fill(.ultraThinMaterial)
            Rectangle().fill(Color(hex: "#2F4B7C").opacity(0.25))
            VStack(spacing: 10) {
                Image(systemName: "hand.tap.fill")
                    .font(.system(size: 26, weight: .semibold))
                    .symbolEffect(.pulse, options: .repeating)
                Text("Tap to reveal\nwhat came next")
                    .font(.footnote.weight(.bold))
                    .multilineTextAlignment(.center)
            }
            .foregroundStyle(.white)
            .opacity(1 - drag)
        }
        .offset(y: -drag * h)
        .contentShape(Rectangle())
        .onTapGesture { reveal() }
        .gesture(
            DragGesture(minimumDistance: 6)
                .onChanged { v in drag = max(0, min(1, -v.translation.height / h)) }
                .onEnded { v in
                    if -v.predictedEndTranslation.height > h * 0.35 { reveal() }
                    else { withAnimation(.spring) { drag = 0 } }
                }
        )
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel("Reveal the Now picture")
        .accessibilityAction { reveal() }
    }

    @ViewBuilder
    private var insight: some View {
        if revealed {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "lightbulb.max.fill")
                    .foregroundStyle(Color.gold)
                    .font(.title3)
                Text(P.insight)
                    .font(.callout)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(16)
            .frame(maxWidth: 612, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color(.systemBackground)))
            .shadow(color: .black.opacity(0.05), radius: 10, y: 4)
            .transition(.move(edge: .bottom).combined(with: .opacity))
        } else {
            Text("Make a guess, then reveal the Now picture.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    private var bottomBar: some View {
        HStack {
            Button {
                let on = state.toggle(SavedItem(kind: .pair, pairIndex: index, label: P.theme, date: .now))
                on ? FX.success() : FX.pop()
                toast = on ? "Pair saved" : "Removed from saved"
            } label: {
                Image(systemName: state.isSaved(savedID) ? "heart.fill" : "heart")
                    .contentTransition(.symbolEffect(.replace))
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(.soft)
            .accessibilityLabel(state.isSaved(savedID) ? "Remove saved pair" : "Save pair")

            Spacer()

            if revealed {
                Button { FX.tap(); next() } label: {
                    Label(isLast ? "Finish" : "Next pair", systemImage: "arrow.right")
                }
                .buttonStyle(.primary)
            } else {
                Button { reveal() } label: { Label("Reveal", systemImage: "eye") }
                    .buttonStyle(.primary)
            }

            Spacer()

            Link(destination: googleImagesURL("\(P.theme) fashion \(P.then.when) \(P.now.when)")) {
                Image(systemName: "magnifyingglass")
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(.soft)
            .accessibilityLabel("Search Google Images")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.bar)
    }

    private var creditSheet: some View {
        NavigationStack {
            List {
                ForEach([("Then", P.then.id), ("Now", P.now.id)], id: \.1) { label, id in
                    if let c = Catalog.shared.card(id) {
                        Section(label) { CreditRow(title: c.title, by: c.by, license: c.license, page: c.page) }
                    }
                }
            }
            .navigationTitle("Credits")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { credits = false } } }
        }
        .presentationDetents([.medium, .large])
    }

    private var swipe: some Gesture {
        DragGesture(minimumDistance: 30)
            .onEnded { v in
                guard abs(v.translation.width) > abs(v.translation.height) * 1.5 else { return }
                if v.translation.width < -60 {
                    revealed ? next() : reveal()
                } else if v.translation.width > 60 && index > 0 {
                    FX.tap()
                    direction = .leading
                    go(index - 1)
                }
            }
    }

    // MARK: Logic

    private func reveal() {
        guard !revealed else { return }
        FX.reveal()
        withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
            drag = 1
            revealed = true
        }
    }

    private func next() {
        if isLast {
            FX.success()
            withAnimation(.spring) { finale = true }
        } else {
            direction = .trailing
            go(index + 1)
        }
    }

    private func go(_ i: Int) {
        withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
            index = i
            revealed = false
            drag = 0
        }
        state.pairIndex = i
    }
}

import SwiftUI

private let LIMIT: Double = 30

struct SpotView: View {
    @Environment(AppState.self) private var state
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase

    private let rounds = Catalog.shared.spot

    enum Phase: Equatable { case playing, result(win: Bool, skipped: Bool), review, finale }

    @State private var round = 0
    @State private var found: [Int] = []
    @State private var misses: [CGPoint] = []          // normalised 0…1
    @State private var elapsed: Double = 0
    @State private var phase: Phase = .playing
    @State private var cleared = 0
    @State private var floats: [FloatText] = []
    @State private var hint = "Tap a change on either picture."
    @State private var showCredits = false
    @State private var confetti = false
    @State private var bump = false
    @State private var over = false

    private var R: SpotRound { rounds[round] }
    private var remaining: Double { max(0, LIMIT - elapsed) }
    private var isLast: Bool { round == rounds.count - 1 }

    let ticker = Timer.publish(every: 0.1, on: .main, in: .common).autoconnect()

    var body: some View {
        GeometryReader { geo in
            VStack(spacing: 14) {
                header
                panes(in: geo.size)
                Text(hint)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .contentTransition(.opacity)
                    .animation(.easeOut, value: hint)
                Spacer(minLength: 0)
                bottomBar
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 8)
            .frame(maxWidth: .infinity)
        }
        .background(Color.paper)
        .overlay { overlay }
        .overlay { if confetti { ConfettiView().id(round) } }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("Round \(round + 1) of \(rounds.count)")
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button { showCredits = true } label: { Image(systemName: "info.circle") }
                    .accessibilityLabel("Photo credit")
            }
        }
        .sheet(isPresented: $showCredits) { credits }
        .onAppear { start(state.spotRound) }
        .onReceive(ticker) { _ in tick() }
    }

    // MARK: Header — title centred, clock on the right

    private var header: some View {
        ZStack {
            VStack(spacing: 4) {
                Text("Spot the Difference")
                    .font(.system(size: 24, weight: .black))
                    .tracking(-0.5)
                Text(phase == .review ? "The answers" : "Find 3 differences")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            HStack {
                ScoreDots(count: found.count)
                    .scaleEffect(bump ? 1.15 : 1)
                Spacer()
                ClockGauge(remaining: remaining, total: LIMIT)
            }
        }
        .padding(.top, 4)
    }

    // MARK: Panes

    @ViewBuilder
    private func panes(in size: CGSize) -> some View {
        let side = size.width > size.height * 0.9
        let gap: CGFloat = 10
        let availW = size.width - 32
        let availH = size.height - 230
        let w: CGFloat = {
            if side {
                return min((availW - gap) / 2, availH * R.aspect)
            }
            return min(availW, (availH - gap) / 2 * R.aspect)
        }()
        let h = w / R.aspect
        let layout = side ? AnyLayout(HStackLayout(spacing: gap)) : AnyLayout(VStackLayout(spacing: gap))
        layout {
            pane("a", label: "A · ORIGINAL", w: w, h: h)
            pane("b", label: "B · CHANGED", w: w, h: h)
        }
        .frame(maxWidth: .infinity)
    }

    private func pane(_ which: String, label: String, w: CGFloat, h: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            Photo(name: "spot_\(R.id)_\(which)")
            // Found and, in review, missed differences
            ForEach(Array(R.diffs.enumerated()), id: \.offset) { i, d in
                let isFound = found.contains(i)
                if isFound || phase == .review {
                    let rw = max(d.rx * w, 18) * 2 + 8
                    let rh = max(d.ry * h, 18) * 2 + 8
                    Ellipse()
                        .strokeBorder(isFound ? Color.ok : Color.bad, lineWidth: 3)
                        .background(Ellipse().fill((isFound ? Color.ok : Color.bad).opacity(0.12)))
                        .frame(width: rw, height: rh)
                        .overlay(alignment: .topTrailing) {
                            if phase == .review {
                                Text("\(i + 1)")
                                    .font(.system(size: 11, weight: .heavy))
                                    .foregroundStyle(.white)
                                    .frame(width: 18, height: 18)
                                    .background(Circle().fill(isFound ? Color.ok : Color.bad))
                                    .offset(x: 4, y: -4)
                            }
                        }
                        .position(x: d.x * w, y: d.y * h)
                        .transition(.scale(scale: 1.8).combined(with: .opacity))
                }
            }
            // Wrong taps
            ForEach(Array(misses.enumerated()), id: \.offset) { _, m in
                Image(systemName: "xmark")
                    .font(.system(size: 14, weight: .black))
                    .foregroundStyle(Color.bad)
                    .padding(5)
                    .background(Circle().fill(.white.opacity(0.85)))
                    .position(x: m.x * w, y: m.y * h)
            }
            ForEach(floats.filter { $0.pane == which }) { f in
                FloatLabel(f: f).position(x: f.at.x * w, y: f.at.y * h)
            }
            Text(label)
                .font(.system(size: 10, weight: .heavy))
                .tracking(1)
                .foregroundStyle(.white)
                .padding(.horizontal, 8).padding(.vertical, 4)
                .background(Capsule().fill(.black.opacity(0.55)))
                .padding(8)
        }
        .frame(width: w, height: h)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .contentShape(Rectangle())
        .onTapGesture(coordinateSpace: .local) { p in
            tap(CGPoint(x: p.x / w, y: p.y / h), pane: which, w: w, h: h)
        }
        .accessibilityLabel(which == "a" ? "Picture A, original" : "Picture B, changed")
        .accessibilityAddTraits(.allowsDirectInteraction)
    }

    // MARK: Bottom bar

    private var bottomBar: some View {
        HStack {
            if phase == .review {
                Button { FX.tap(); start(round) } label: { Label("Replay", systemImage: "arrow.counterclockwise") }
                    .buttonStyle(.soft)
                Spacer()
                Button { FX.tap(); next() } label: {
                    Label(isLast ? "Finish" : "Next round", systemImage: "arrow.right")
                }
                .buttonStyle(.primary)
                Spacer()
                Legend()
            } else {
                Spacer()
                Button {
                    FX.tap()
                    end(win: false, skipped: true)
                } label: { Label("Skip round", systemImage: "forward.fill") }
                .buttonStyle(.soft)
                .disabled(phase != .playing || over)
                Spacer()
            }
        }
    }

    // MARK: Overlays

    @ViewBuilder
    private var overlay: some View {
        switch phase {
        case .result(let win, let skipped):
            let wrong = misses.isEmpty ? "" : " · \(misses.count) wrong tap\(misses.count == 1 ? "" : "s")"
            StampOverlay(
                title: win ? "ROUND CLEAR" : (skipped ? "SKIPPED" : "TIME’S UP"),
                line: win ? String(format: "%.1fs · 3 of 3", elapsed) + wrong : "Found \(found.count) of 3" + wrong,
                tint: win ? .ok : .bad,
                actions: [
                    StampAction(title: "See answers", primary: !win) { withAnimation(.spring) { phase = .review; confetti = false } },
                    StampAction(title: isLast ? "Finish" : "Next round", primary: win) { next() },
                ])
        case .finale:
            StampOverlay(
                title: "ALL ROUNDS DONE",
                line: "\(cleared) of \(rounds.count) rounds cleared",
                tint: .ok,
                actions: [
                    StampAction(title: "Play again", primary: true) { cleared = 0; start(0) },
                    StampAction(title: "All games") { dismiss() },
                ])
        default:
            EmptyView()
        }
    }

    private var credits: some View {
        NavigationStack {
            List {
                if let c = R.credit {
                    Section("Photo") { CreditRow(title: c.title, by: c.by, license: c.license, page: c.page) }
                }
                Section {
                    Text("Picture B is the same photo, edited by hand for this game. Every round is a real photo from Wikimedia Commons.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Credit")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { showCredits = false } } }
        }
        .presentationDetents([.medium])
    }

    // MARK: Logic

    private func start(_ r: Int) {
        round = ((r % rounds.count) + rounds.count) % rounds.count
        state.spotRound = round
        found = []; misses = []; floats = []; elapsed = 0; confetti = false; over = false
        hint = "Tap a change on either picture."
        withAnimation(.spring) { phase = .playing }
    }

    private func tick() {
        guard phase == .playing, !over, scenePhase == .active else { return }
        let before = Int(remaining.rounded(.up))
        elapsed += 0.1
        let now = Int(remaining.rounded(.up))
        if now != before && now <= 5 && now > 0 { FX.tick() }
        if remaining <= 0 { end(win: false, skipped: false) }
    }

    private func tap(_ p: CGPoint, pane: String, w: CGFloat, h: CGFloat) {
        guard phase == .playing, !over else { return }
        // Nearest difference whose (padded) ellipse contains the tap.
        var hit = -1
        var best = CGFloat.infinity
        for (i, d) in R.diffs.enumerated() {
            let rx = (max(d.rx * w, 18) + 10) / w
            let ry = (max(d.ry * h, 18) + 10) / h
            let dx = (p.x - d.x) / rx, dy = (p.y - d.y) / ry
            let q = dx * dx + dy * dy
            if q <= 1 && q < best { best = q; hit = i }
        }
        if hit >= 0 && !found.contains(hit) {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.6)) { found.append(hit) }
            addFloat("+1", color: .ok, at: p, pane: pane)
            hint = "Found: \(R.diffs[hit].label)"
            FX.correct()
            withAnimation(.spring(response: 0.2, dampingFraction: 0.4)) { bump = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { withAnimation(.spring) { bump = false } }
            if found.count == 3 { end(win: true, skipped: false) }
        } else if hit >= 0 {
            FX.pop()
            hint = "Already found — keep looking."
        } else {
            elapsed = min(LIMIT, elapsed + 2)
            withAnimation(.spring) { misses.append(p) }
            addFloat("−2 s", color: .bad, at: p, pane: pane)
            FX.wrong()
            if remaining <= 0 { end(win: false, skipped: false) }
        }
    }

    private func addFloat(_ text: String, color: Color, at p: CGPoint, pane: String) {
        let f = FloatText(text: text, color: color, at: p, pane: pane)
        floats.append(f)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { floats.removeAll { $0.id == f.id } }
    }

    private func end(win: Bool, skipped: Bool) {
        guard phase == .playing, !over else { return }
        over = true                      // stops the clock and taps at once
        if win { cleared += 1 }
        DispatchQueue.main.asyncAfter(deadline: .now() + (win ? 0.45 : 0.25)) {
            if win { FX.success(); confetti = true } else { FX.wrong() }
            withAnimation(.spring) { phase = .result(win: win, skipped: skipped) }
        }
    }

    private func next() {
        if isLast {
            FX.success()
            confetti = true
            withAnimation(.spring) { phase = .finale }
        } else {
            start(round + 1)
        }
    }
}

// MARK: - Pieces

struct FloatText: Identifiable, Equatable {
    let id = UUID()
    let text: String
    let color: Color
    let at: CGPoint
    let pane: String
}

private struct FloatLabel: View {
    let f: FloatText
    @State private var up = false
    var body: some View {
        Text(f.text)
            .font(.system(size: 18, weight: .black, design: .rounded))
            .foregroundStyle(f.color)
            .shadow(color: .white, radius: 2)
            .offset(y: up ? -40 : 0)
            .opacity(up ? 0 : 1)
            .onAppear { withAnimation(.easeOut(duration: 0.9)) { up = true } }
            .allowsHitTesting(false)
    }
}

private struct ScoreDots: View {
    let count: Int
    var body: some View {
        HStack(spacing: 6) {
            HStack(spacing: 4) {
                ForEach(0..<3, id: \.self) { i in
                    Circle()
                        .fill(i < count ? Color.ok : Color(.tertiarySystemFill))
                        .frame(width: 9, height: 9)
                }
            }
            HStack(spacing: 3) {
                Text("\(count)").font(.subheadline.weight(.heavy)).monospacedDigit()
                    .contentTransition(.numericText())
                Text("of 3").font(.subheadline).foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 12).frame(height: 36)
        .background(Capsule().fill(Color(.systemBackground)))
        .shadow(color: .black.opacity(0.06), radius: 8, y: 3)
        .animation(.spring, value: count)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(count) of 3 found")
    }
}

private struct Legend: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            chip(.ok, "Found")
            chip(.bad, "Missed")
            HStack(spacing: 5) {
                Image(systemName: "xmark").font(.system(size: 9, weight: .black)).foregroundStyle(Color.bad)
                Text("Wrong tap")
            }
        }
        .font(.caption2.weight(.semibold))
        .foregroundStyle(.secondary)
    }
    private func chip(_ c: Color, _ t: String) -> some View {
        HStack(spacing: 5) { Circle().strokeBorder(c, lineWidth: 2).frame(width: 10, height: 10); Text(t) }
    }
}

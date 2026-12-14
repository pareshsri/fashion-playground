import SwiftUI

struct StoriesView: View {
    @Environment(AppState.self) private var state
    @Environment(\.dismiss) private var dismiss

    private let deck = Catalog.shared.deck

    @State private var picked: String?            // the card centred in the deck
    @State private var stories: [Story] = []
    @State private var step = 1
    @State private var favourite: String?
    @State private var stamp = false
    @State private var explore: Story?
    @State private var toast: String?

    var body: some View {
        ZStack {
            if step == 1 { deckScreen.transition(.move(edge: .leading).combined(with: .opacity)) }
            else { storiesScreen.transition(.move(edge: .trailing).combined(with: .opacity)) }
        }
        .background(Color.paper)
        .animation(.spring(response: 0.5, dampingFraction: 0.86), value: step)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("Step \(step) of 2").font(.subheadline.weight(.semibold))
            }
        }
        .overlay {
            if stamp {
                StampOverlay(title: "YOUR PICK",
                             line: favourite.flatMap { k in Catalog.shared.direction(k)?.title } ?? "",
                             tint: .ok,
                             actions: [
                                StampAction(title: "Keep exploring", primary: true) { withAnimation { stamp = false } },
                                StampAction(title: "All games") { dismiss() },
                             ])
            }
        }
        .sheet(item: $explore) { s in ExploreSheet(story: s) }
        .toast($toast)
        .onAppear {
            if picked == nil { picked = deck.contains(state.storyStart) ? state.storyStart : deck.first }
        }
    }

    // MARK: Step 1 — pick a card from the deck

    private var deckScreen: some View {
        GeometryReader { geo in
            let cardW = min(geo.size.width * 0.62, 300)
            let cardH = cardW * 4 / 3
            VStack(spacing: 18) {
                Spacer(minLength: 0)
                VStack(spacing: 4) {
                    Text("One Image, Three Stories")
                        .font(.system(size: 24, weight: .black)).tracking(-0.5)
                    Text("Swipe the deck and pick a picture")
                        .font(.footnote.weight(.semibold)).foregroundStyle(.secondary)
                }

                ScrollView(.horizontal) {
                    LazyHStack(spacing: 14) {
                        ForEach(deck, id: \.self) { id in
                            Photo(name: id, alignment: .top)
                                .frame(width: cardW, height: cardH)
                                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                                .shadow(color: .black.opacity(0.12), radius: 14, y: 8)
                                .scrollTransition(.interactive, axis: .horizontal) { v, phase in
                                    v.scaleEffect(1 - abs(phase.value) * 0.12)
                                        .rotationEffect(.degrees(phase.value * 6), anchor: .bottom)
                                        .opacity(1 - abs(phase.value) * 0.35)
                                }
                                .onTapGesture {
                                    if picked == id { deal() } else { withAnimation(.spring) { picked = id } }
                                }
                                .accessibilityLabel(Catalog.shared.card(id)?.title ?? "Photo")
                        }
                    }
                    .scrollTargetLayout()
                }
                .contentMargins(.horizontal, (geo.size.width - cardW) / 2, for: .scrollContent)
                .scrollTargetBehavior(.viewAligned)
                .scrollPosition(id: $picked)
                .scrollIndicators(.hidden)
                .frame(height: cardH + 30)
                .sensoryFeedback(.selection, trigger: picked)

                caption.frame(height: 64)

                HStack(spacing: 10) {
                    Button { surprise() } label: { Label("Surprise me", systemImage: "dice") }
                        .buttonStyle(.soft)
                    Button { deal() } label: { Label("Deal 3 stories", systemImage: "rectangle.stack.fill") }
                        .buttonStyle(.primary)
                }
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity)
        }
    }

    @ViewBuilder
    private var caption: some View {
        if let id = picked, let c = Catalog.shared.card(id) {
            VStack(spacing: 4) {
                HStack(spacing: 6) {
                    Text(c.decade).font(.system(size: 14, weight: .heavy))
                    Eyebrow(text: c.country)
                }
                Text(c.title).font(.footnote).foregroundStyle(.secondary).lineLimit(2)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, 32)
            .id(id)
            .transition(.opacity)
        }
    }

    // MARK: Step 2 — three stories

    private var storiesScreen: some View {
        ScrollView {
            VStack(spacing: 18) {
                if let id = picked, let c = Catalog.shared.card(id) {
                    HStack(spacing: 12) {
                        Photo(name: id, alignment: .top)
                            .frame(width: 52, height: 52)
                            .clipShape(Circle())
                        VStack(alignment: .leading, spacing: 2) {
                            Eyebrow(text: "Your picture")
                            Text(c.short).font(.headline)
                        }
                        Spacer()
                        Button { FX.tap(); step = 1 } label: { Text("Change") }
                            .buttonStyle(.soft)
                    }
                }
                ForEach(stories) { s in
                    StoryCard(story: s,
                              isFavourite: favourite == s.key,
                              isSaved: state.isSaved(s.id),
                              onExplore: { FX.tap(); explore = s },
                              onSave: { save(s) },
                              onPick: { pick(s) })
                        .transition(.asymmetric(insertion: .scale(scale: 0.9).combined(with: .opacity), removal: .opacity))
                }
            }
            .padding(16)
            .padding(.bottom, 8)
        }
        .safeAreaInset(edge: .bottom) {
            HStack(spacing: 10) {
                Button { FX.tap(); step = 1 } label: { Label("Change image", systemImage: "photo") }
                    .buttonStyle(.soft)
                Button { redeal() } label: { Label("Deal new stories", systemImage: "arrow.triangle.2.circlepath") }
                    .buttonStyle(.primary)
            }
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity)
            .background(.bar)
        }
    }

    // MARK: Logic

    private func surprise() {
        FX.tap()
        let others = deck.filter { $0 != picked }
        withAnimation(.spring) { picked = others.randomElement() }
    }

    private func deal() {
        guard let id = picked else { return }
        FX.success()
        state.storyStart = id
        favourite = nil
        stories = StoryDealer.deal(start: id)
        step = 2
    }

    private func redeal() {
        guard let id = picked else { return }
        FX.tap()
        favourite = nil
        withAnimation(.spring) { stories = StoryDealer.deal(start: id, avoid: stories.map(\.key)) }
    }

    private func save(_ s: Story) {
        let on = state.toggle(SavedItem(kind: .story, storyKey: s.key, start: s.start, refs: s.refs,
                                        label: s.direction.title, why: s.why, date: .now))
        on ? FX.success() : FX.pop()
        toast = on ? "Story saved" : "Removed from saved"
    }

    private func pick(_ s: Story) {
        FX.success()
        favourite = s.key
        withAnimation(.spring) { stamp = true }
    }
}

// MARK: - Story card

struct StoryCard: View {
    let story: Story
    let isFavourite: Bool
    let isSaved: Bool
    let onExplore: () -> Void
    let onSave: () -> Void
    let onPick: () -> Void

    var body: some View {
        let d = story.direction
        let pal = Catalog.shared.palette(d.palette)
        VStack(alignment: .leading, spacing: 14) {
            collage
                .frame(height: 220)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .onTapGesture(perform: onExplore)

            HStack(spacing: 0) {
                ForEach(pal.colors, id: \.self) { Rectangle().fill(Color(hex: $0)) }
            }
            .frame(height: 10)
            .clipShape(Capsule())
            .accessibilityLabel("Palette: \(pal.name)")

            VStack(alignment: .leading, spacing: 6) {
                Eyebrow(text: story.label, color: color(story.kind))
                Text(d.title).font(.system(size: 22, weight: .heavy)).tracking(-0.4)
                Text(LocalizedStringKey(story.why)).font(.subheadline)
                Text(d.desc).font(.subheadline).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            ScrollView(.horizontal) {
                HStack(spacing: 6) {
                    ForEach(d.tags, id: \.self) { t in
                        Text(t).font(.caption.weight(.semibold))
                            .padding(.horizontal, 10).padding(.vertical, 5)
                            .background(Capsule().fill(Color(.tertiarySystemFill)))
                    }
                }
            }
            .scrollIndicators(.hidden)

            HStack(spacing: 10) {
                Button(action: onExplore) { Label("Explore", systemImage: "square.grid.2x2") }
                    .buttonStyle(.soft)
                Spacer()
                Button(action: onSave) {
                    Image(systemName: isSaved ? "bookmark.fill" : "bookmark")
                        .contentTransition(.symbolEffect(.replace))
                        .frame(width: 28, height: 44)
                }
                .buttonStyle(.soft)
                .accessibilityLabel(isSaved ? "Remove saved story" : "Save story")
                Button(action: onPick) {
                    Image(systemName: isFavourite ? "heart.fill" : "heart")
                        .foregroundStyle(isFavourite ? Color.bad : Color.ink)
                        .symbolEffect(.bounce, value: isFavourite)
                        .frame(width: 28, height: 44)
                }
                .buttonStyle(.soft)
                .accessibilityLabel("Pick this story")
            }
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Color(.systemBackground)))
        .shadow(color: .black.opacity(0.06), radius: 14, y: 6)
    }

    private var collage: some View {
        HStack(spacing: 4) {
            Photo(name: story.start, alignment: .top)
            VStack(spacing: 4) {
                HStack(spacing: 4) { ref(0); ref(1) }
                HStack(spacing: 4) { ref(2); ref(3) }
            }
        }
    }

    @ViewBuilder
    private func ref(_ i: Int) -> some View {
        if i < story.refs.count { Photo(name: story.refs[i], alignment: .top) } else { Color(.secondarySystemFill) }
    }

    private func color(_ k: Story.Kind) -> Color {
        switch k {
        case .close: return Color(hex: "#5C6A3C")
        case .against: return Color(hex: "#B8552E")
        case .wild: return Color(hex: "#2F4B7C")
        }
    }
}

// MARK: - Explore sheet

struct ExploreSheet: View {
    let story: Story
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let d = story.direction
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text(d.desc).font(.body)
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                        ForEach([story.start] + story.refs, id: \.self) { id in
                            VStack(alignment: .leading, spacing: 6) {
                                Photo(name: id, alignment: .top)
                                    .aspectRatio(3 / 4, contentMode: .fit)
                                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                if let c = Catalog.shared.card(id) {
                                    Text(c.short).font(.footnote.weight(.semibold)).lineLimit(1)
                                    Text("\(c.decade) · \(c.country)").font(.caption).foregroundStyle(.secondary)
                                    if let url = URL(string: c.page) {
                                        Link("\(c.by) · \(c.license)", destination: url)
                                            .font(.caption2).lineLimit(1)
                                    }
                                }
                            }
                        }
                    }
                    Link(destination: googleImagesURL("\(d.title) fashion \(d.tags.prefix(2).joined(separator: " "))")) {
                        Label("More on Google Images", systemImage: "magnifyingglass")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.primary)

                    ShareLink(item: "\(d.title) — \(d.desc)") {
                        Label("Share this direction", systemImage: "square.and.arrow.up")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.soft)
                }
                .padding(16)
            }
            .navigationTitle(d.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }
}

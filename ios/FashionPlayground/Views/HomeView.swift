import SwiftUI

struct GameInfo: Identifiable {
    let game: Game
    let number: String
    let title: String
    let line: String
    let color: Color
    let image: String
    var id: String { game.rawValue }

    static let all: [GameInfo] = [
        GameInfo(game: .spot, number: "No.01", title: "Spot the Difference",
                 line: "Find three changes before the bar runs out.",
                 color: Color(hex: "#B8552E"), image: "spot_\(Catalog.shared.spot.last?.id ?? "a8")_a"),
        GameInfo(game: .then, number: "No.02", title: "Then vs Now",
                 line: "Reveal how an idea from the past returns today.",
                 color: Color(hex: "#2F4B7C"), image: "a121"),
        GameInfo(game: .stories, number: "No.03", title: "One Image, Three Stories",
                 line: "One image. Three creative directions.",
                 color: Color(hex: "#5C6A3C"), image: "a24"),
    ]
}

struct HomeView: View {
    @Environment(AppState.self) private var state
    let zoom: Namespace.ID

    var body: some View {
        @Bindable var state = state
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 6) {
                    Eyebrow(text: "Three games · real fashion history")
                    Text("What are we\nplaying today?")
                        .font(.system(size: 34, weight: .black))
                        .tracking(-0.8)
                }
                .padding(.top, 4)

                ForEach(GameInfo.all) { info in
                    NavigationLink(value: Route.game(info.game)) {
                        GameCard(info: info)
                            .zoomSource(id: info.game.rawValue, in: zoom)
                    }
                    .buttonStyle(CardPress())
                    .simultaneousGesture(TapGesture().onEnded { FX.tap() })
                }

                Text("Photos from Wikimedia Commons, credited in each game. Search links open Google Images.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .padding(.top, 4)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 32)
        }
        .background(Color.paper)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Wordmark(size: 17)
            }
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button {
                    FX.tap()
                    state.soundOn.toggle()
                } label: {
                    Image(systemName: state.soundOn ? "speaker.wave.2.fill" : "speaker.slash.fill")
                        .contentTransition(.symbolEffect(.replace))
                }
                .accessibilityLabel(state.soundOn ? "Sound on" : "Sound off")

                NavigationLink(value: Route.saved) {
                    Image(systemName: "heart")
                        .overlay(alignment: .topTrailing) {
                            if !state.saved.isEmpty {
                                Text("\(state.saved.count)")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 4)
                                    .frame(minWidth: 16, minHeight: 16)
                                    .background(Capsule().fill(Color.ink))
                                    .offset(x: 9, y: -7)
                                    .contentTransition(.numericText())
                            }
                        }
                }
                .accessibilityLabel("Saved, \(state.saved.count)")
            }
        }
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// A game "cartridge": the photo fills the card, the text sits below it.
struct GameCard: View {
    let info: GameInfo

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Photo(name: info.image, alignment: .top)
                .frame(height: 210)
                .overlay(alignment: .topLeading) {
                    Text(info.number)
                        .font(.system(size: 12, weight: .heavy, design: .monospaced))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10).padding(.vertical, 6)
                        .background(Capsule().fill(info.color))
                        .padding(12)
                }
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(info.title)
                        .font(.system(size: 20, weight: .heavy))
                        .tracking(-0.3)
                        .foregroundStyle(Color.ink)
                    Text(info.line)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                }
                Spacer(minLength: 0)
                Image(systemName: "play.fill")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 42, height: 42)
                    .background(Circle().fill(info.color))
            }
            .padding(16)
        }
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: .black.opacity(0.07), radius: 18, y: 8)
        .contentShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
}

struct CardPress: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(duration: 0.3, bounce: 0.3), value: configuration.isPressed)
    }
}

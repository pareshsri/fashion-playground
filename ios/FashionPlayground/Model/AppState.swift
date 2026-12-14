import SwiftUI
import Observation

enum Game: String, Hashable, CaseIterable, Identifiable {
    case spot, then, stories
    var id: String { rawValue }
}

enum Route: Hashable {
    case game(Game)
    case saved
}

struct SavedItem: Codable, Identifiable, Hashable {
    enum Kind: String, Codable { case pair, story }
    var kind: Kind
    var pairIndex: Int?
    var storyKey: String?
    var start: String?
    var refs: [String]?
    var label: String?
    var why: String?
    var date: Date

    var id: String {
        switch kind {
        case .pair: return "pair:\(pairIndex ?? -1)"
        case .story: return "story:\(storyKey ?? ""):\(start ?? "")"
        }
    }
}

@Observable
final class AppState {
    var path: [Route] = []

    var saved: [SavedItem] { didSet { persist(saved, "fp.saved") } }
    var soundOn: Bool { didSet { UserDefaults.standard.set(soundOn, forKey: "fp.sound") } }
    var spotRound: Int { didSet { UserDefaults.standard.set(spotRound, forKey: "fp.spotRound") } }
    var pairIndex: Int { didSet { UserDefaults.standard.set(pairIndex, forKey: "fp.pairIndex") } }
    var storyStart: String { didSet { UserDefaults.standard.set(storyStart, forKey: "fp.storyStart") } }

    init() {
        let d = UserDefaults.standard
        saved = AppState.restore("fp.saved") ?? []
        soundOn = d.object(forKey: "fp.sound") as? Bool ?? true
        spotRound = d.integer(forKey: "fp.spotRound")
        pairIndex = d.integer(forKey: "fp.pairIndex")
        storyStart = d.string(forKey: "fp.storyStart") ?? "a0"
    }

    func isSaved(_ id: String) -> Bool { saved.contains { $0.id == id } }

    /// Adds the item, or removes it if it is already saved. Returns true when it is now saved.
    @discardableResult
    func toggle(_ item: SavedItem) -> Bool {
        if let i = saved.firstIndex(where: { $0.id == item.id }) {
            saved.remove(at: i)
            return false
        }
        saved.insert(item, at: 0)
        return true
    }

    func open(_ game: Game) {
        path = [.game(game)]
    }

    private func persist<T: Encodable>(_ v: T, _ key: String) {
        if let data = try? JSONEncoder().encode(v) { UserDefaults.standard.set(data, forKey: key) }
    }

    private static func restore<T: Decodable>(_ key: String) -> T? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(T.self, from: data)
    }
}

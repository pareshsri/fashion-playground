import Foundation

/// One of the three stories dealt from a start image.
struct Story: Identifiable, Hashable {
    enum Kind: String { case close, against, wild }
    let key: String          // direction key
    let kind: Kind
    let label: String
    let why: String          // markdown, **bold** for tags
    let refs: [String]       // 4 library photo ids
    let start: String
    var id: String { "\(key):\(start)" }
    var direction: Direction { Catalog.shared.direction(key)! }
}

/// Port of the web build's compose(): a close direction, one against the picture, and a wildcard.
enum StoryDealer {
    static func deal(start: String, avoid: [String] = []) -> [Story] {
        let cat = Catalog.shared
        guard let c = cat.card(start) else { return [] }
        var exclude: Set<String> = [c.id]

        struct Scored { let d: Direction; let o: [String] }
        let scored = cat.directions.shuffled()
            .map { d in Scored(d: d, o: d.tags.filter { c.aes.contains($0) }) }
            .sorted { $0.o.count > $1.o.count }
        let fresh: (Scored) -> Bool = { !avoid.contains($0.d.key) }

        let close = scored.first { !$0.o.isEmpty && fresh($0) }
            ?? scored.first { !$0.o.isEmpty }
            ?? scored.first(where: fresh)
            ?? scored[0]

        let opp = opposite(c)
        let oppC = scored.filter { $0.d.key != close.d.key && $0.o.isEmpty && $0.d.tags.contains(where: { opp.contains($0) }) }
        let against = oppC.first(where: fresh)
            ?? oppC.first
            ?? scored.reversed().first { $0.d.key != close.d.key && fresh($0) }
            ?? scored.reversed().first { $0.d.key != close.d.key }!

        let rest = scored.filter { $0.d.key != close.d.key && $0.d.key != against.d.key }
        let wild = rest.first(where: fresh) ?? rest[0]

        let aes = c.aes.joined(separator: ", ")
        func why(_ x: Scored, _ k: Story.Kind) -> String {
            switch k {
            case .close:
                return x.o.isEmpty ? "Close to your reference in spirit."
                    : "Close to your reference — shares **\(x.o.joined(separator: "**, **"))**."
            case .against:
                if let t = x.d.tags.first(where: { opp.contains($0) }) {
                    return "Against it — plays **\(t)** against the picture’s **\(aes)**."
                }
                return "Against it — none of the picture’s **\(aes)**."
            case .wild:
                return "A wildcard — a direction you might not have picked."
            }
        }

        return [(close, Story.Kind.close, "Close to it"), (against, .against, "Against it"), (wild, .wild, "Wildcard")]
            .map { x, k, label in
                Story(key: x.d.key, kind: k, label: label, why: why(x, k),
                      refs: refs(for: x.d, exclude: &exclude), start: c.id)
            }
    }

    private static func opposite(_ c: LibCard) -> [String] {
        var out: [String] = []
        for pair in Catalog.shared.contrasts where pair.count == 2 {
            if c.aes.contains(pair[0]) { out.append(pair[1]) }
            if c.aes.contains(pair[1]) { out.append(pair[0]) }
        }
        return out
    }

    private static func refs(for d: Direction, exclude: inout Set<String>) -> [String] {
        let lib = Catalog.shared.library
        let ex = exclude
        var pool = lib.filter { !ex.contains($0.id) && $0.aes.contains(where: { d.tags.contains($0) }) }
        if pool.count < 4 {
            let ids = Set(pool.map(\.id))
            pool += lib.filter { !ex.contains($0.id) && !ids.contains($0.id) }.shuffled().prefix(4 - pool.count)
        }
        let picked = Array(pool.shuffled().prefix(4)).map(\.id)
        picked.forEach { exclude.insert($0) }
        return picked
    }
}

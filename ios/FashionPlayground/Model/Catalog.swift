import SwiftUI
import UIKit

// MARK: - Data types (bundled JSON exported from the web build)

struct LibCard: Codable, Identifiable, Hashable {
    let id: String
    let kind: String
    let country: String
    let decade: String
    let aes: [String]
    let title: String
    let short: String
    let by: String
    let license: String
    let licenseURL: String
    let page: String
}

struct SpotDiff: Codable, Hashable {
    let x: CGFloat
    let y: CGFloat
    let rx: CGFloat
    let ry: CGFloat
    let label: String
}

struct PhotoCredit: Codable, Hashable {
    let by: String
    let license: String
    let page: String
    let title: String
}

struct SpotRound: Codable, Identifiable, Hashable {
    let id: String
    let w: CGFloat
    let h: CGFloat
    let diffs: [SpotDiff]
    let credit: PhotoCredit?
    var aspect: CGFloat { w / h }
}

struct TNSide: Codable, Hashable {
    let id: String
    let when: String
    let place: String
    let line: String
    enum CodingKeys: String, CodingKey { case id, when, place = "where", line }
}

struct TNPair: Codable, Hashable {
    let theme: String
    let then: TNSide
    let now: TNSide
    let insight: String
}

struct Direction: Codable, Hashable {
    let key: String
    let title: String
    let tags: [String]
    let palette: String
    let desc: String
}

struct Palette: Codable, Hashable {
    let id: String
    let name: String
    let mood: String
    let colors: [String]
}

// MARK: - Catalog

final class Catalog {
    static let shared = Catalog()

    let library: [LibCard]
    let spot: [SpotRound]
    let pairs: [TNPair]
    let directions: [Direction]
    let palettes: [Palette]
    let contrasts: [[String]]
    let starts: [String]
    private let byID: [String: LibCard]

    private init() {
        library = Catalog.load("library")
        spot = Catalog.load("spot")
        pairs = Catalog.load("thennow")
        directions = Catalog.load("directions")
        palettes = Catalog.load("palettes")
        contrasts = Catalog.load("contrasts")
        starts = Catalog.load("starts")
        var m: [String: LibCard] = [:]
        for c in library { m[c.id] = c }
        byID = m
    }

    func card(_ id: String) -> LibCard? { byID[id] }
    func palette(_ id: String) -> Palette { palettes.first { $0.id == id } ?? palettes[0] }
    func direction(_ key: String) -> Direction? { directions.first { $0.key == key } }

    /// Every photo that can start a story: the curated starts first, then the rest of the library (no flat patterns).
    lazy var deck: [String] = {
        let rest = library.filter { $0.kind != "pattern" && !starts.contains($0.id) }.map(\.id)
        return starts + rest
    }()

    private static func load<T: Decodable>(_ name: String) -> T {
        guard let url = Bundle.main.url(forResource: name, withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let value = try? JSONDecoder().decode(T.self, from: data) else {
            fatalError("Missing or unreadable bundled data: \(name).json")
        }
        return value
    }
}

// MARK: - Images

enum Photos {
    private static let cache = NSCache<NSString, UIImage>()

    static func ui(_ name: String) -> UIImage? {
        if let hit = cache.object(forKey: name as NSString) { return hit }
        guard let path = Bundle.main.path(forResource: name, ofType: "webp"),
              let img = UIImage(contentsOfFile: path) else { return nil }
        cache.setObject(img, forKey: name as NSString)
        return img
    }
}

/// A bundled photo, filling its frame.
struct Photo: View {
    let name: String
    var alignment: Alignment = .center

    var body: some View {
        GeometryReader { geo in
            if let img = Photos.ui(name) {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFill()
                    .frame(width: geo.size.width, height: geo.size.height, alignment: alignment)
                    .clipped()
            } else {
                Color(.secondarySystemBackground)
            }
        }
    }
}

// MARK: - Helpers

extension Color {
    init(hex: String) {
        var s = hex.trimmingCharacters(in: .whitespaces)
        if s.hasPrefix("#") { s.removeFirst() }
        var v: UInt64 = 0
        Scanner(string: s).scanHexInt64(&v)
        self.init(red: Double((v >> 16) & 0xFF) / 255, green: Double((v >> 8) & 0xFF) / 255, blue: Double(v & 0xFF) / 255)
    }
    static let ink = Color(red: 0.067, green: 0.067, blue: 0.067)
    static let ok = Color(red: 0.12, green: 0.54, blue: 0.30)
    static let bad = Color(red: 0.76, green: 0.25, blue: 0.05)
    static let gold = Color(red: 0.89, green: 0.63, blue: 0.03)
    static let paper = Color(red: 0.98, green: 0.98, blue: 0.973)
}

func googleImagesURL(_ query: String) -> URL {
    var c = URLComponents(string: "https://www.google.com/search")!
    c.queryItems = [URLQueryItem(name: "tbm", value: "isch"), URLQueryItem(name: "q", value: query)]
    return c.url!
}

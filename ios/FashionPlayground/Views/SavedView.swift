import SwiftUI

struct SavedView: View {
    @Environment(AppState.self) private var state

    var body: some View {
        Group {
            if state.saved.isEmpty {
                ContentUnavailableView("Nothing saved yet",
                                       systemImage: "heart",
                                       description: Text("Save a pair in Then vs Now, or a story in One Image, Three Stories."))
            } else {
                List {
                    ForEach(state.saved) { item in
                        row(item)
                            .swipeActions {
                                Button(role: .destructive) {
                                    FX.pop()
                                    withAnimation { state.saved.removeAll { $0.id == item.id } }
                                } label: { Label("Remove", systemImage: "trash") }
                            }
                    }
                }
                .listStyle(.insetGrouped)
            }
        }
        .navigationTitle("Saved")
        .navigationBarTitleDisplayMode(.large)
    }

    @ViewBuilder
    private func row(_ item: SavedItem) -> some View {
        switch item.kind {
        case .pair:
            let pairs = Catalog.shared.pairs
            if let i = item.pairIndex, pairs.indices.contains(i) {
                let p = pairs[i]
                HStack(spacing: 12) {
                    HStack(spacing: 3) {
                        thumb(p.then.id)
                        thumb(p.now.id)
                    }
                    VStack(alignment: .leading, spacing: 3) {
                        Eyebrow(text: "Then vs Now")
                        Text(p.theme).font(.headline)
                        Text("\(p.then.when) → \(p.now.when)").font(.footnote).foregroundStyle(.secondary)
                    }
                }
            }
        case .story:
            HStack(spacing: 12) {
                thumb(item.start ?? "")
                VStack(alignment: .leading, spacing: 3) {
                    Eyebrow(text: "Story")
                    Text(item.label ?? "").font(.headline)
                    if let why = item.why {
                        Text(LocalizedStringKey(why)).font(.footnote).foregroundStyle(.secondary).lineLimit(2)
                    }
                }
            }
        }
    }

    private func thumb(_ id: String) -> some View {
        Photo(name: id, alignment: .top)
            .frame(width: 48, height: 60)
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

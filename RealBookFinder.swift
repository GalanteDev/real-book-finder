import SwiftUI
import PDFKit
import AppKit

// MARK: - Data

struct BookInfo: Codable {
    let name: String
    let file: String
    let pages: Int
}

struct Song: Codable, Identifiable, Hashable {
    let book: String
    let title: String
    let page: Int?
    let pdf: [Int]          // 1-based PDF page numbers that make up the tune
    let verified: Bool
    var id: String { "\(book)-\(pdf.first ?? 0)-\(title)" }
}

struct Library: Codable {
    let books: [String: BookInfo]
    let songs: [Song]
}

func normalize(_ s: String) -> String {
    let folded = s.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)
    return String(folded.unicodeScalars.filter { CharacterSet.alphanumerics.contains($0) || $0 == " " }
        .map(Character.init))
}

/// Typo tolerance: query word vs title word (or its prefix) within 1 edit (2 for long words).
func closeEnough(_ q: String, _ word: String) -> Bool {
    let a = Array(q), full = Array(word)
    let maxEdits = a.count >= 7 ? 2 : 1
    for len in Set([full.count, min(full.count, a.count)]) where len > 0 {
        let b = Array(full.prefix(len))
        if abs(a.count - b.count) > maxEdits { continue }
        var d = Array(0...b.count)
        for i in 1...a.count {
            var prev = d[0]; d[0] = i
            for j in 1...b.count {
                let tmp = d[j]
                d[j] = min(d[j] + 1, d[j - 1] + 1, prev + (a[i - 1] == b[j - 1] ? 0 : 1))
                prev = tmp
            }
        }
        if d[b.count] <= maxEdits { return true }
    }
    return false
}

// MARK: - Store

final class Store: ObservableObject {
    @Published var query = ""
    @Published var selection: Song?
    @Published var pageOffset = 0          // manual nudge if the index is off by a page
    @Published var missingBooks: [String] = []

    let library: Library
    private var docs: [String: PDFDocument] = [:]
    private let folderKey = "booksFolder"

    init() {
        let url = Bundle.main.url(forResource: "songs", withExtension: "json")!
        library = try! JSONDecoder().decode(Library.self, from: Data(contentsOf: url))
        loadBooks()
    }

    var folder: URL {
        if let p = UserDefaults.standard.string(forKey: folderKey) { return URL(fileURLWithPath: p) }
        return FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Desktop")
    }

    func loadBooks() {
        docs = [:]
        missingBooks = []
        for (key, info) in library.books.sorted(by: { $0.key < $1.key }) {
            if let url = locate(info.file), let d = PDFDocument(url: url) {
                docs[key] = d
            } else {
                missingBooks.append(info.file)
            }
        }
    }

    /// Exact file name, or a downloaded copy such as "Volume-3-Bb-2 (1).pdf".
    func locate(_ file: String) -> URL? {
        let exact = folder.appendingPathComponent(file)
        if FileManager.default.fileExists(atPath: exact.path) { return exact }
        let stem = (file as NSString).deletingPathExtension
        let names = (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []
        return names.sorted()
            .first { $0.hasPrefix(stem) && $0.lowercased().hasSuffix(".pdf") }
            .map { folder.appendingPathComponent($0) }
    }

    func chooseFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.message = "Elegí la carpeta donde están los PDFs del Real Book"
        if panel.runModal() == .OK, let url = panel.url {
            UserDefaults.standard.set(url.path, forKey: folderKey)
            loadBooks()
        }
    }

    var results: [Song] {
        let q = normalize(query).split(separator: " ").map(String.init)
        if q.isEmpty { return library.songs.sorted { $0.title < $1.title } }
        var scored: [(Int, Song)] = []
        for s in library.songs {
            let t = normalize(s.title)
            let words = t.split(separator: " ").map(String.init)
            var score = 0
            var ok = true
            for w in q {
                if words.contains(where: { $0 == w }) { score += 3 }
                else if words.contains(where: { $0.hasPrefix(w) }) { score += 2 }
                else if t.replacingOccurrences(of: " ", with: "").contains(w) { score += 1 }
                else if w.count >= 4, words.contains(where: { closeEnough(w, $0) }) { score += 1 }
                else { ok = false; break }
            }
            if ok {
                if t.hasPrefix(q.joined(separator: " ")) { score += 5 }
                scored.append((score, s))
            }
        }
        if scored.isEmpty {
            // typo tolerance: letters of the query appear in order inside the title
            let flat = q.joined()
            for s in library.songs {
                var it = normalize(s.title).replacingOccurrences(of: " ", with: "").makeIterator()
                var matched = 0
                for c in flat { while let n = it.next() { if n == c { matched += 1; break } } }
                if matched == flat.count { scored.append((0, s)) }
            }
        }
        return scored.sorted { $0.0 != $1.0 ? $0.0 > $1.0 : $0.1.title < $1.1.title }.map { $0.1 }
    }

    func bookName(_ s: Song) -> String { library.books[s.book]?.name ?? s.book }

    /// A new PDF containing only the pages of the selected tune.
    func document(for song: Song) -> PDFDocument? {
        guard let src = docs[song.book] else { return nil }
        let out = PDFDocument()
        for p in song.pdf {
            let idx = p - 1 + pageOffset
            if idx >= 0, idx < src.pageCount, let page = src.page(at: idx)?.copy() as? PDFPage {
                out.insert(page, at: out.pageCount)
            }
        }
        return out.pageCount > 0 ? out : nil
    }

    func openInPreview(_ song: Song) {
        guard let d = document(for: song) else { return }
        let safe = song.title.replacingOccurrences(of: "/", with: "-")
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(safe).pdf")
        d.write(to: url)
        NSWorkspace.shared.open(url)
    }
}

// MARK: - Views

struct PDFKitView: NSViewRepresentable {
    let document: PDFDocument?
    func makeNSView(context: Context) -> PDFView {
        let v = PDFView()
        v.autoScales = true
        v.displayMode = .singlePageContinuous
        v.backgroundColor = .windowBackgroundColor
        return v
    }
    func updateNSView(_ v: PDFView, context: Context) {
        if v.document !== document { v.document = document; v.autoScales = true }
    }
}

struct ContentView: View {
    @StateObject var store = Store()
    @FocusState var searchFocused: Bool

    var body: some View {
        NavigationSplitView {
            VStack(spacing: 0) {
                TextField("Buscar tema…", text: $store.query)
                    .textFieldStyle(.roundedBorder)
                    .font(.title3)
                    .padding(10)
                    .focused($searchFocused)
                    .onSubmit { store.selection = store.results.first }
                List(store.results, selection: $store.selection) { s in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(s.title).font(.body)
                        Text("\(store.bookName(s)) · pág. \(s.page.map(String.init) ?? "?")")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    .tag(s)
                }
                Text("\(store.results.count) temas")
                    .font(.caption).foregroundStyle(.secondary).padding(6)
            }
            .navigationSplitViewColumnWidth(min: 260, ideal: 300)
        } detail: {
            if !store.missingBooks.isEmpty {
                VStack(spacing: 12) {
                    Text("No encuentro: \(store.missingBooks.joined(separator: ", "))")
                    Button("Elegir carpeta de los PDFs…") { store.chooseFolder() }
                }
            } else if let s = store.selection {
                VStack(spacing: 0) {
                    HStack {
                        VStack(alignment: .leading) {
                            Text(s.title).font(.title2).bold()
                            Text("\(store.bookName(s)) · pág. \(s.page.map(String.init) ?? "?")")
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button { store.pageOffset -= 1 } label: { Image(systemName: "chevron.left") }
                            .help("Página anterior (si el índice quedó corrido)")
                        Button { store.pageOffset += 1 } label: { Image(systemName: "chevron.right") }
                            .help("Página siguiente")
                        Button("Abrir en Vista Previa") { store.openInPreview(s) }
                    }
                    .padding(10)
                    Divider()
                    PDFKitView(document: store.document(for: s))
                }
            } else {
                Text("Escribí el nombre de un tema y elegilo de la lista")
                    .foregroundStyle(.secondary)
            }
        }
        .onChange(of: store.selection) { store.pageOffset = 0 }
        .onAppear { searchFocused = true }
        .frame(minWidth: 900, minHeight: 650)
    }
}

@main
struct RealBookFinderApp: App {
    var body: some Scene {
        WindowGroup("Real Book Finder") { ContentView() }
    }
}

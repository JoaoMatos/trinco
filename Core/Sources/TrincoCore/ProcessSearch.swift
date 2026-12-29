import Foundation

/// Decides which processes to show, and in what order.
public enum ProcessSearch {
    /// `name` gives the name people know, such as the one an app shows in the Dock.
    public static func results(
        in entries: [ProcessEntry], query: String, portsOnly: Bool, name: (ProcessEntry) -> String
    ) -> [ProcessEntry] {
        let query = query.trimmingCharacters(in: .whitespaces)
        let candidates = portsOnly ? entries.filter { !$0.ports.isEmpty } : entries
        // ":3000" asks for a port only. "3000" may also be a process number or part of a name.
        let onlyPort = query.hasPrefix(":")
        let text = onlyPort ? String(query.dropFirst()) : query

        let ranked: [(entry: ProcessEntry, rank: Int, name: String)] = candidates.compactMap { entry in
            let name = name(entry)
            if text.isEmpty { return onlyPort && entry.ports.isEmpty ? nil : (entry, 0, name) }
            let ports = entry.ports.map(String.init)
            if ports.contains(text) { return (entry, 0, name) }
            if ports.contains(where: { $0.hasPrefix(text) }) { return (entry, 1, name) }
            if onlyPort { return nil }
            if String(entry.pid) == text { return (entry, 2, name) }
            let options: String.CompareOptions = [.caseInsensitive, .diacriticInsensitive]
            if name.range(of: text, options: options.union(.anchored)) != nil { return (entry, 3, name) }
            if name.range(of: text, options: options) != nil { return (entry, 4, name) }
            if let folder = entry.folder, (folder as NSString).lastPathComponent.range(of: text, options: options) != nil {
                return (entry, 5, name)
            }
            return nil
        }
        return ranked.sorted { a, b in
            if a.rank != b.rank { return a.rank < b.rank }
            if portsOnly || onlyPort, let x = a.entry.ports.first, let y = b.entry.ports.first, x != y { return x < y }
            let (x, y) = (a.entry.cpu ?? 0, b.entry.cpu ?? 0)
            // Tiny differences would make the list jump at every update.
            if Int(x * 100) != Int(y * 100) { return x > y }
            if a.entry.memory >> 24 != b.entry.memory >> 24 { return a.entry.memory > b.entry.memory }
            return a.entry.pid < b.entry.pid
        }.map(\.entry)
    }
}

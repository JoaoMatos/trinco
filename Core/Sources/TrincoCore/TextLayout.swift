import CoreGraphics
import Foundation

/// Puts recognised pieces of text back into lines and columns.
public enum TextLayout {
    public struct Piece: Sendable {
        let text: String
        /// Any unit, with the origin at the top left.
        let frame: CGRect

        public init(text: String, frame: CGRect) {
            self.text = text
            self.frame = frame
        }
    }

    public static func text(from pieces: [Piece]) -> String {
        var rows: [[Piece]] = []
        for piece in pieces.filter({ !$0.text.isEmpty }).sorted(by: { $0.frame.midY < $1.frame.midY }) {
            // On the same line when the middle of one falls inside the other.
            if let last = rows.last?.last, abs(last.frame.midY - piece.frame.midY) < min(last.frame.height, piece.frame.height) / 2 {
                rows[rows.count - 1].append(piece)
            } else {
                rows.append([piece])
            }
        }
        rows = rows.map { $0.sorted { $0.frame.minX < $1.frame.minX } }
        guard let left = rows.compactMap(\.first?.frame.minX).min() else { return "" }

        let widths = pieces.filter { $0.text.count >= 4 }.map { $0.frame.width / CGFloat($0.text.count) }.sorted()
        let width = widths.isEmpty ? 0 : widths[widths.count / 2]
        // Only code and terminals use letters of equal width, and only there does indentation mean something.
        let isMonospaced = widths.count >= 2 && widths.allSatisfy { abs($0 - width) < width * 0.08 }

        return rows.map { row in
            var line = ""
            if isMonospaced { line = String(repeating: " ", count: Int(((row[0].frame.minX - left) / width).rounded())) }
            for (index, piece) in row.enumerated() {
                if index > 0 {
                    // A wide gap is a column, and a tab lets it be pasted into a spreadsheet.
                    let gap = piece.frame.minX - row[index - 1].frame.maxX
                    line += width > 0 && gap > width * 3 ? "\t" : " "
                }
                line += piece.text
            }
            return line
        }.joined(separator: "\n")
    }
}

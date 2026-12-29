import CoreGraphics
import Testing
@testable import TrincoCore

struct TextLayoutTests {
    private func piece(_ text: String, x: Double, y: Double, letter: Double = 7) -> TextLayout.Piece {
        .init(text: text, frame: CGRect(x: x, y: y, width: Double(text.count) * letter, height: 14))
    }

    @Test func joinsPiecesOfOneLineInReadingOrder() {
        let pieces = [piece("world", x: 60, y: 1), piece("second line", x: 0, y: 20), piece("hello,", x: 10, y: 0)]
        #expect(TextLayout.text(from: pieces).split(separator: "\n").map { $0.trimmingCharacters(in: .whitespaces) } == ["hello, world", "second line"])
    }

    @Test func keepsIndentationOfCode() {
        let pieces = [piece("if ready {", x: 20, y: 0), piece("start()", x: 48, y: 20), piece("}", x: 20, y: 40)]
        #expect(TextLayout.text(from: pieces) == "if ready {\n    start()\n}")
    }

    @Test func ignoresIndentationOfOrdinaryText() {
        let pieces = [piece("A centred title", x: 80, y: 0, letter: 9), piece("and a longer line below it", x: 10, y: 20, letter: 6)]
        #expect(TextLayout.text(from: pieces) == "A centred title\nand a longer line below it")
    }

    @Test func separatesColumnsWithTabs() {
        let pieces = [piece("node", x: 0, y: 0), piece("3000", x: 150, y: 0), piece("postgres", x: 0, y: 20), piece("5432", x: 150, y: 20)]
        #expect(TextLayout.text(from: pieces) == "node\t3000\npostgres\t5432")
    }

    @Test func nothingGivesNothing() { #expect(TextLayout.text(from: []) == "") }
}

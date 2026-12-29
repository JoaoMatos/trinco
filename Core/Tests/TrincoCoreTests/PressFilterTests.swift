import Testing
@testable import TrincoCore

struct PressFilterTests {
    var filter = PressFilter()

    @Test(arguments: [(PressFilter.Route.tap, PressFilter.Route.hotkey), (.hotkey, .tap)])
    mutating func pressSeenByBothRoutesCountsOnce(first: PressFilter.Route, second: PressFilter.Route) {
        for press in 0..<5 {
            let time = Double(press) * 0.2
            #expect(filter.accepts(1, from: first, at: time) == true)
            #expect(filter.accepts(1, from: second, at: time + 0.02) == false)
        }
    }

    @Test mutating func quickPressesOnOneRouteAllCount() {
        for press in 0..<5 { #expect(filter.accepts(1, from: .tap, at: Double(press) * 0.1) == true) }
    }

    @Test mutating func anotherKeyOrALaterPressCounts() {
        #expect(filter.accepts(1, from: .tap, at: 0) == true)
        #expect(filter.accepts(2, from: .hotkey, at: 0.05) == true)
        #expect(filter.accepts(2, from: .tap, at: 1) == true)
    }
}

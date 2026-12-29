import CoreGraphics
import Testing
@testable import TrincoCore

@Suite struct HyperKeyMachineTests {
    var machine = HyperKeyMachine()

    @Test mutating func quickPressAloneIsATap() {
        #expect(machine.handle(.hyperDown, at: 0) == .swallow)
        #expect(machine.handle(.hyperUp, at: 0.1) == .swallowAndTap)
    }

    @Test mutating func longPressAloneDoesNothing() {
        _ = machine.handle(.hyperDown, at: 0)
        // Holding the key makes the keyboard repeat it; that must not restart the clock.
        #expect(machine.handle(.hyperDown, at: 0.5) == .swallow)
        #expect(machine.handle(.hyperUp, at: 0.6) == .swallow)
    }

    @Test mutating func otherKeysGetModifiersAndCancelTheTap() {
        _ = machine.handle(.hyperDown, at: 0)
        #expect(machine.handle(.keyDown(code: 1, isRepeat: false), at: 0.05) == .addModifiers)
        #expect(machine.handle(.keyUp(code: 1), at: 0.08) == .addModifiers)
        #expect(machine.handle(.hyperUp, at: 0.1) == .swallow)
    }

    @Test mutating func releasingHyperFirstStillPairsTheKeyUp() {
        _ = machine.handle(.hyperDown, at: 0)
        _ = machine.handle(.keyDown(code: 1, isRepeat: false), at: 0.05)
        _ = machine.handle(.hyperUp, at: 0.1)
        #expect(machine.handle(.keyUp(code: 1), at: 0.2) == .addModifiers)
        #expect(machine.handle(.keyDown(code: 1, isRepeat: false), at: 0.3) == .pass)
        #expect(machine.handle(.keyUp(code: 1), at: 0.4) == .pass)
    }

    @Test mutating func keyHeldBeforeHyperIsLeftAlone() {
        _ = machine.handle(.keyDown(code: 1, isRepeat: false), at: 0)
        _ = machine.handle(.hyperDown, at: 0.1)
        #expect(machine.handle(.keyDown(code: 1, isRepeat: true), at: 0.2) == .pass)
        #expect(machine.handle(.keyUp(code: 1), at: 0.3) == .pass)
    }

    @Test mutating func pressingAModifierCancelsTheTap() {
        _ = machine.handle(.hyperDown, at: 0)
        #expect(machine.handle(.modifierChanged, at: 0.05) == .pass)
        #expect(machine.handle(.hyperUp, at: 0.1) == .swallow)
    }

    @Test mutating func normalTypingIsUntouched() {
        #expect(machine.handle(.keyDown(code: 1, isRepeat: false), at: 0) == .pass)
        #expect(machine.handle(.keyUp(code: 1), at: 0.1) == .pass)
        #expect(machine.handle(.hyperUp, at: 0.2) == .swallow)
    }

    @Test mutating func shortcutRunsOnceAndAppsNeverSeeTheKey() {
        machine.shortcutKeys = [1]
        _ = machine.handle(.hyperDown, at: 0)
        #expect(machine.handle(.keyDown(code: 1, isRepeat: false), at: 0.05) == .runShortcut(code: 1))
        #expect(machine.handle(.keyDown(code: 1, isRepeat: true), at: 0.5) == .swallow)
        // Released after Hyper: the key-up still belongs to the shortcut.
        #expect(machine.handle(.hyperUp, at: 0.6) == .swallow)
        #expect(machine.handle(.keyUp(code: 1), at: 0.7) == .swallow)
        // Without Hyper it is an ordinary key again.
        #expect(machine.handle(.keyDown(code: 1, isRepeat: false), at: 1) == .pass)
        #expect(machine.handle(.keyUp(code: 1), at: 1.1) == .pass)
    }

    @Test mutating func shortcutRunsAgainWhileHyperStaysHeld() {
        machine.shortcutKeys = [1]
        _ = machine.handle(.hyperDown, at: 0)
        for press in 1...5 {
            let time = Double(press)
            #expect(machine.handle(.keyDown(code: 1, isRepeat: false), at: time) == .runShortcut(code: 1))
            #expect(machine.handle(.keyUp(code: 1), at: time + 0.1) == .swallow)
        }
        #expect(machine.handle(.hyperUp, at: 9) == .swallow)
    }

    @Test mutating func otherKeysStillGetModifiersWhenShortcutsExist() {
        machine.shortcutKeys = [1]
        _ = machine.handle(.hyperDown, at: 0)
        #expect(machine.handle(.keyDown(code: 2, isRepeat: false), at: 0.05) == .addModifiers)
    }

    @Test mutating func resetKeepsShortcuts() {
        machine.shortcutKeys = [1]
        machine.reset()
        #expect(machine.shortcutKeys == [1])
    }

    @Test mutating func resetReleasesAStuckHyper() {
        _ = machine.handle(.hyperDown, at: 0)
        machine.reset()
        #expect(machine.handle(.keyDown(code: 1, isRepeat: false), at: 1) == .pass)
    }
}

@Suite struct HyperKeyEventHandlerTests {
    private func key(_ code: Int64, down: Bool) throws -> CGEvent {
        let event = try #require(CGEvent(keyboardEventSource: nil, virtualKey: CGKeyCode(code), keyDown: down))
        event.flags = []
        return event
    }

    @Test(arguments: [true, false]) func addsModifiersToRealEvents(shift: Bool) throws {
        var handler = HyperKeyEventHandler(includesShift: shift)
        let hyper = HyperKeyEventHandler.hyperKeyCode
        guard case .swallow = handler.handle(.keyDown, try key(hyper, down: true), at: 0) else {
            Issue.record("Hyper key leaked"); return
        }
        let letter = try key(1, down: true)
        guard case .deliver = handler.handle(.keyDown, letter, at: 0.1) else {
            Issue.record("Letter was swallowed"); return
        }
        #expect(letter.flags.isSuperset(of: [.maskControl, .maskAlternate, .maskCommand]))
        #expect(letter.flags.contains(.maskShift) == shift)
        #expect(letter.getIntegerValueField(.keyboardEventKeycode) == 1)
    }

    @Test func leavesOrdinaryEventsUnchanged() throws {
        var handler = HyperKeyEventHandler()
        let letter = try key(1, down: true)
        let before = letter.flags
        _ = handler.handle(.keyDown, letter, at: 0)
        #expect(letter.flags == before)
    }
}

@Suite struct KeyMappingTests {
    private let other: KeyMapping.Entry = [KeyMapping.source: 1, KeyMapping.destination: 2]

    @Test func keepsMappingsFromOtherTools() {
        let added = KeyMapping.addingHyperKey(to: [other])
        #expect(added.count == 2)
        #expect(KeyMapping.addingHyperKey(to: added) == added)
        #expect(KeyMapping.removingHyperKey(from: added) == [other])
    }

    @Test func leavesAnotherToolsCapsLockMappingWhenRemoving() {
        let foreign: KeyMapping.Entry = [KeyMapping.source: KeyMapping.capsLock, KeyMapping.destination: 3]
        #expect(KeyMapping.removingHyperKey(from: [foreign]) == [foreign])
    }

    @Test func readsFlatAndPerKeyboardLists() {
        #expect(KeyMapping.entries(in: nil).isEmpty)
        #expect(KeyMapping.entries(in: [other]) == [other])
        #expect(KeyMapping.entries(in: ["kb1": [other], "kb2": [other]]) == [other])
    }
}

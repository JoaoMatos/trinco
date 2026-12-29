import AppKit
import ApplicationServices

/// Something a shortcut can do to the window in front. macOS covers the rest in Window › Move & Resize.
enum WindowAction: String, Codable, CaseIterable, Identifiable {
    case fullScreen, fill

    var id: Self { self }

    var name: String {
        switch self {
        case .fullScreen: String(localized: "Full Screen")
        case .fill: String(localized: "Fill Screen")
        }
    }

    var symbol: String {
        switch self {
        case .fullScreen: "arrow.up.left.and.arrow.down.right"
        case .fill: "macwindow"
        }
    }

    /// Acts on the app in front. Doing it a second time undoes it.
    @MainActor func perform() {
        var app = NSWorkspace.shared.frontmostApplication
        // When chosen in Trinco's own panel, the app that was in use still owns the menu bar.
        if app == .current { app = NSWorkspace.shared.menuBarOwningApplication }
        guard let app, let window = AppWindow(focusedIn: app.processIdentifier), perform(on: window) else {
            log.notice("window: \(rawValue, privacy: .public) did not work")
            NSSound.beep()
            return
        }
    }

    @MainActor func perform(on window: AppWindow) -> Bool {
        switch self {
        case .fullScreen: window.toggleFullScreen()
        case .fill: window.toggleFill()
        }
    }
}

/// A window of another app, changed through the accessibility interface. Its contents are never read.
@MainActor
struct AppWindow {
    private let element: AXUIElement
    /// The window filled last and where it was before, to put it back.
    private static var filled: (window: AXUIElement, previous: CGRect)?

    init?(focusedIn pid: pid_t) {
        let app = AXUIElementCreateApplication(pid)
        // An app that hangs must not take Trinco with it.
        AXUIElementSetMessagingTimeout(app, 1)
        for attribute in [kAXFocusedWindowAttribute, kAXMainWindowAttribute] {
            var value: CFTypeRef?
            guard AXUIElementCopyAttributeValue(app, attribute as CFString, &value) == .success,
                  let value, CFGetTypeID(value) == AXUIElementGetTypeID() else { continue }
            element = value as! AXUIElement
            AXUIElementSetMessagingTimeout(element, 1)
            return
        }
        return nil
    }

    /// Nil when the window has no full screen mode, as with most dialogs.
    var isFullScreen: Bool? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, "AXFullScreen" as CFString, &value) == .success else { return nil }
        return value as? Bool
    }

    /// In the coordinates used by accessibility: from the top left of the main display, downwards.
    var frame: CGRect? {
        var origin = CGPoint.zero, size = CGSize.zero
        guard read(kAXPositionAttribute, .cgPoint, &origin), read(kAXSizeAttribute, .cgSize, &size) else { return nil }
        return CGRect(origin: origin, size: size)
    }

    func toggleFullScreen() -> Bool {
        guard let isFullScreen else { return false }
        return AXUIElementSetAttributeValue(element, "AXFullScreen" as CFString, !isFullScreen as CFBoolean) == .success
    }

    func toggleFill() -> Bool {
        guard isFullScreen != true, let frame, let area = Self.usableArea(around: frame) else { return false }
        // Some apps only resize in steps, so close enough counts as filled.
        let isFilled = abs(frame.width - area.width) < 30 && abs(frame.height - area.height) < 30
        if isFilled, let filled = Self.filled, CFEqual(filled.window, element) {
            Self.filled = nil
            return move(to: filled.previous)
        }
        if !isFilled { Self.filled = (element, frame) }
        return move(to: area)
    }

    private func move(to frame: CGRect) -> Bool {
        // macOS limits a window's size by where it is, so set the size again once it has moved.
        _ = write(kAXSizeAttribute, .cgSize, frame.size)
        let moved = write(kAXPositionAttribute, .cgPoint, frame.origin)
        let resized = write(kAXSizeAttribute, .cgSize, frame.size)
        return moved && resized
    }

    /// The part of the window's display that the menu bar and Dock leave free.
    private static func usableArea(around frame: CGRect) -> CGRect? {
        guard let mainHeight = NSScreen.screens.first?.frame.height else { return nil }
        func flipped(_ rect: CGRect) -> CGRect {
            CGRect(x: rect.minX, y: mainHeight - rect.maxY, width: rect.width, height: rect.height)
        }
        func overlap(_ screen: NSScreen) -> CGFloat {
            let shared = flipped(screen.frame).intersection(frame)
            return shared.isNull ? 0 : shared.width * shared.height
        }
        return NSScreen.screens.max { overlap($0) < overlap($1) }.map { flipped($0.visibleFrame) }
    }

    private func read<T: BitwiseCopyable>(_ attribute: String, _ type: AXValueType, _ result: inout T) -> Bool {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, attribute as CFString, &value) == .success,
              let value, CFGetTypeID(value) == AXValueGetTypeID() else { return false }
        return AXValueGetValue(value as! AXValue, type, &result)
    }

    private func write<T: BitwiseCopyable>(_ attribute: String, _ type: AXValueType, _ new: T) -> Bool {
        var new = new
        guard let value = AXValueCreate(type, &new) else { return false }
        return AXUIElementSetAttributeValue(element, attribute as CFString, value) == .success
    }
}

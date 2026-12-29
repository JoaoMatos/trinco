import AppKit
import SwiftUI

/// Copies the colour under the pointer as `#RRGGBB`, with the magnifier that macOS provides.
@MainActor
enum ColorPicker {
    private static var sampler: NSColorSampler?

    static func pick() {
        guard sampler == nil else { return }
        let sampler = NSColorSampler()
        self.sampler = sampler
        sampler.show { color in
            MainActor.assumeIsolated {
                self.sampler = nil
                // Nil when cancelled with Escape.
                guard let color, let code = hex(color) else { return }
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(code, forType: .string)
                Toast.show(String(localized: "\(code) copied"), icon: .color(Color(nsColor: color)))
            }
        }
    }

    /// In sRGB, which is what web pages and design tools expect.
    static func hex(_ color: NSColor) -> String? {
        guard let color = color.usingColorSpace(.sRGB) else { return nil }
        let parts = [color.redComponent, color.greenComponent, color.blueComponent]
        return "#" + parts.map { String(format: "%02X", Int((min(max($0, 0), 1) * 255).rounded())) }.joined()
    }
}

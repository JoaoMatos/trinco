import AppKit
import TrincoCore
import Vision

/// Copies the text in a part of the screen. macOS shows its usual screenshot selection, and the text is
/// recognised on this Mac. The picture is deleted right after.
@MainActor
enum ScreenText {
    private static var isRunning = false

    static func copy() {
        guard !isRunning, isAllowed() else { return }
        isRunning = true
        Task {
            defer { isRunning = false }
            do {
                // Nothing to say when the selection was cancelled.
                guard let image = try await select() else { return }
                let text = try await recognise(image)
                guard !text.isEmpty else {
                    log.notice("screen text: none found")
                    Toast.show(String(localized: "No text found"), icon: .symbol("text.viewfinder"))
                    return
                }
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(text, forType: .string)
                log.notice("screen text: copied")
                Toast.show(String(localized: "Text copied"), detail: text, icon: .symbol("checkmark.circle.fill"))
            } catch {
                log.error("screen text: \(error.localizedDescription, privacy: .public)")
                Toast.show(String(localized: "Could not read the screen"), icon: .symbol("exclamationmark.triangle"))
            }
        }
    }

    private static func isAllowed() -> Bool {
        if CGPreflightScreenCaptureAccess() { return true }
        // macOS explains this itself, but only once. After that it silently does nothing.
        let asked = "screenText.askedPermission"
        if !UserDefaults.standard.bool(forKey: asked) {
            UserDefaults.standard.set(true, forKey: asked)
            CGRequestScreenCaptureAccess()
            return false
        }
        let alert = NSAlert()
        alert.messageText = String(localized: "Trinco needs permission to see the screen")
        alert.informativeText = String(localized: "Turn on Trinco under Screen & System Audio Recording, then quit Trinco and open it again. It only looks when you select something.")
        alert.addButton(withTitle: String(localized: "Open System Settings"))
        alert.addButton(withTitle: String(localized: "Cancel"))
        NSApp.activate()
        if alert.runModal() == .alertFirstButtonReturn,
           let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture") {
            NSWorkspace.shared.open(url)
        }
        return false
    }

    private static func select() async throws -> CGImage? {
        let file = FileManager.default.temporaryDirectory.appending(path: "trinco-\(UUID().uuidString).png")
        defer { try? FileManager.default.removeItem(at: file) }
        let process = Process()
        process.executableURL = URL(filePath: "/usr/sbin/screencapture")
        process.arguments = ["-i", "-x", "-o", "-t", "png", file.path]
        try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, Error>) in
            process.terminationHandler = { _ in done.resume() }
            do { try process.run() } catch {
                process.terminationHandler = nil
                done.resume(throwing: error)
            }
        }
        guard let data = try? Data(contentsOf: file), let source = CGImageSourceCreateWithData(data as CFData, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else { return nil }
        let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
        let isRetina = (properties?[kCGImagePropertyDPIWidth] as? Double ?? 72) > 100
        return isRetina ? image : enlarged(image)
    }

    /// Small letters on ordinary displays are misread, mostly in code. Four times larger, they rarely are.
    static func enlarged(_ image: CGImage) -> CGImage {
        let factor = 4
        guard max(image.width, image.height) * factor <= 12_000, let context = CGContext(
            data: nil, width: image.width * factor, height: image.height * factor, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return image }
        context.interpolationQuality = .high
        context.draw(image, in: CGRect(x: 0, y: 0, width: context.width, height: context.height))
        return context.makeImage() ?? image
    }

    nonisolated static func recognise(_ image: CGImage) async throws -> String {
        var request = RecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.automaticallyDetectsLanguage = true
        // Correction guesses at words, which spoils code, commands and names.
        request.usesLanguageCorrection = false
        let size = CGSize(width: image.width, height: image.height)
        return TextLayout.text(from: try await request.perform(on: image).compactMap { found in
            guard let text = found.topCandidates(1).first?.string else { return nil }
            let box = found.boundingBox.cgRect
            return TextLayout.Piece(text: text, frame: CGRect(
                x: box.minX * size.width, y: (1 - box.maxY) * size.height,
                width: box.width * size.width, height: box.height * size.height
            ))
        })
    }
}

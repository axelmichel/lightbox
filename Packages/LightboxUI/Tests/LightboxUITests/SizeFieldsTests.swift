#if os(macOS)
    import AppKit
    import LightboxCore
    import SwiftUI
    import Testing

    @testable import LightboxUI

    /// The Generate form's size, bound as `GenerateView` binds it.
    @MainActor @Observable private final class Form16x9 {
        var size: ImageSize? = ImageSize(width: 1344, height: 768)
    }

    @MainActor private struct Host: View {
        var model: Form16x9
        var body: some View {
            Form {
                if let size = model.size {
                    SizeFields(
                        width: Binding(get: { model.size?.width ?? size.width }, set: { model.size?.width = $0 }),
                        height: Binding(get: { model.size?.height ?? size.height }, set: { model.size?.height = $0 }))
                }
            }
            .frame(width: 600, height: 200)
        }
    }

    @MainActor private func textFields(_ view: NSView) -> [NSTextField] {
        view.subviews.flatMap { v -> [NSTextField] in
            (v as? NSTextField).map { $0.isEditable ? [$0] : [] } ?? textFields(v)
        }
    }

    /// Types `text` into the field without ending editing.
    @MainActor private func keys(_ text: String, into field: NSTextField, _ window: NSWindow) async throws {
        if field.currentEditor() == nil { window.makeFirstResponder(field) }
        let editor = try #require(field.currentEditor() as? NSTextView)
        editor.string = text
        field.textDidChange(Notification(name: NSText.didChangeNotification, object: editor))
        try await Task.sleep(for: .milliseconds(80))
    }

    /// Types `text` into the field and presses Return.
    @MainActor private func type(_ text: String, into field: NSTextField, _ window: NSWindow) async throws {
        try await keys(text, into: field, window)
        try #require(field.currentEditor() as? NSTextView).insertNewline(nil)
        try await Task.sleep(for: .milliseconds(100))
    }

    @MainActor @Suite(.serialized) struct SizeFieldsInAWindow {
        /// In a window, as the user types: the other side follows the format,
        /// and the field's own write when editing ends doesn't undo it.
        @Test func typedSizesKeepTheFormat() async throws {
            let model = Form16x9()
            let window = NSWindow(
                contentRect: .init(x: 0, y: 0, width: 600, height: 200), styleMask: [.titled], backing: .buffered,
                defer: false)
            window.contentView = NSHostingView(rootView: Host(model: model))
            window.makeKeyAndOrderFront(nil)
            window.isReleasedWhenClosed = false
            defer { window.close() }
            try await Task.sleep(for: .milliseconds(200))
            let content = try #require(window.contentView)
            try #require(textFields(content).count == 2)

            try await type("1600", into: textFields(content)[0], window)
            #expect(model.size == ImageSize(width: 1600, height: 904))
            try await type("1200", into: textFields(content)[1], window)
            #expect(model.size == ImageSize(width: 2136, height: 1200))
        }

        /// While typing, nothing is rounded or linked: "1" on the way to 1600
        /// must not make the picture 64 pixels wide.
        @Test func halfTypedNumbersChangeNothing() async throws {
            let model = Form16x9()
            let window = NSWindow(
                contentRect: .init(x: 0, y: 0, width: 600, height: 200), styleMask: [.titled], backing: .buffered,
                defer: false)
            window.contentView = NSHostingView(rootView: Host(model: model))
            window.makeKeyAndOrderFront(nil)
            window.isReleasedWhenClosed = false
            defer { window.close() }
            try await Task.sleep(for: .milliseconds(200))
            let content = try #require(window.contentView)
            let field = try #require(textFields(content).first)
            for text in ["", "1", "16", "160", "1600"] {
                try await keys(text, into: field, window)
                #expect(model.size == ImageSize(width: 1344, height: 768), "while typing \(text)")
            }
            try #require(field.currentEditor() as? NSTextView).insertNewline(nil)
            try await Task.sleep(for: .milliseconds(100))
            #expect(model.size == ImageSize(width: 1600, height: 904))
            // An emptied field gets its number back.
            try await type("", into: field, window)
            #expect(model.size == ImageSize(width: 1600, height: 904))
            #expect(field.stringValue == "1600")
        }
    }
#endif

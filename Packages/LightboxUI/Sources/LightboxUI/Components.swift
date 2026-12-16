import LightboxCore
import SwiftUI
import UniformTypeIdentifiers

#if os(macOS)
    import AppKit
#else
    import UIKit
#endif

/// Picker over a list from the server. Keeps a stored value that the server
/// no longer has (marked as missing), and falls back to a text field while
/// not connected.
struct CatalogPicker: View {
    let title: String
    @Binding var selection: String
    let options: [String]
    /// Label of the empty choice; `nil` = a value is required.
    var noneLabel: String?

    var body: some View {
        if options.isEmpty {
            TextField(title, text: $selection, prompt: Text(noneLabel ?? "connect to list the server's files"))
                .autocorrectionDisabled()
        } else {
            Picker(title, selection: $selection) {
                if let noneLabel {
                    Text(noneLabel).tag("")
                } else if selection.isEmpty {
                    Text("Choose…").tag("")
                }
                if !selection.isEmpty, !options.contains(selection) {
                    Text("\(selection) (not on server)").tag(selection)
                }
                ForEach(options, id: \.self) { Text($0).tag($0) }
            }
        }
    }
}

extension Binding where Value == String? {
    /// `nil` ↔ "".
    var orEmpty: Binding<String> {
        Binding<String>(get: { wrappedValue ?? "" }, set: { wrappedValue = $0.isEmpty ? nil : $0 })
    }
}

/// A CGImage, scaled to fit.
struct FittedImage: View {
    let image: CGImage

    var body: some View {
        Image(decorative: image, scale: 1).resizable().scaledToFit()
    }
}

/// PNG data for `fileExporter`.
struct PNGFile: FileDocument {
    static let readableContentTypes: [UTType] = [.png]
    var data: Data

    init(data: Data) { self.data = data }

    init(configuration: ReadConfiguration) throws {
        data = configuration.file.regularFileContents ?? Data()
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

/// A ComfyUI workflow file for `fileExporter`.
struct JSONFile: FileDocument {
    static let readableContentTypes: [UTType] = [.json]
    var data: Data

    init(data: Data) { self.data = data }

    init(configuration: ReadConfiguration) throws {
        data = configuration.file.regularFileContents ?? Data()
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

/// A multi-line text box for prompts: a fixed, roomy height with a visible
/// scroll bar once the text is longer, and the title above it.
struct PromptField: View {
    let title: String
    @Binding var text: String
    var placeholder = ""
    var height = 96.0

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
            TextEditor(text: $text)
                .font(.body)
                .scrollContentBackground(.hidden)
                .scrollIndicators(.visible)
                .padding(4)
                .frame(height: height)
                .background(Color.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 6))
                .overlay(alignment: .topLeading) {
                    if text.isEmpty {
                        Text(placeholder).foregroundStyle(.tertiary).padding(.horizontal, 9).padding(.vertical, 4)
                            .allowsHitTesting(false)
                    }
                }
                .overlay { RoundedRectangle(cornerRadius: 6).strokeBorder(.separator) }
                .accessibilityLabel(title)
        }
    }
}

/// A format menu (3:2, 16:9, …) and width and height fields, rounded to
/// multiples of 8 as the models need. `size` gives the pixels for a format.
/// Width and height are linked to the format: changing one sets the other.
/// Unlinked, the format is custom and they are set on their own.
struct SizeFields: View {
    @Binding var width: Int
    @Binding var height: Int
    var size: (AspectRatio) -> (width: Int, height: Int) = { $0.size(for: .sdxl) }
    @State private var link: SizeLink
    /// The numbers being typed. They are rounded and the linked side set
    /// only when editing ends, so a half-typed "1" never becomes 64.
    @State private var typedWidth: Int?
    @State private var typedHeight: Int?
    @FocusState private var focus: Side?

    private enum Side { case width, height }

    init(
        width: Binding<Int>, height: Binding<Int>,
        size: @escaping (AspectRatio) -> (width: Int, height: Int) = { $0.size(for: .sdxl) }
    ) {
        _width = width
        _height = height
        self.size = size
        _link = State(initialValue: SizeLink(width: width.wrappedValue, height: height.wrappedValue))
        _typedWidth = State(initialValue: width.wrappedValue)
        _typedHeight = State(initialValue: height.wrappedValue)
    }

    var body: some View {
        // One row where it fits; in a narrow panel the fields go under the menu.
        ViewThatFits(in: .horizontal) {
            HStack {
                format
                fields
            }
            VStack(alignment: .leading) {
                format
                HStack { fields }
            }
        }
        #if os(iOS)
            .keyboardType(.numberPad)
        #endif
        .onChange(of: [width, height]) { old, new in
            // Set from elsewhere (another preset, loaded settings): both
            // sides changed, but not as an edit here would (linked: in the
            // format; free: one side, or swapped). Take the size's format.
            guard old[0] != new[0], old[1] != new[1] else { return }
            let edited = link.isLinked ? link.fits(width: new[0], height: new[1]) : new == [old[1], old[0]]
            if !edited { link = SizeLink(width: new[0], height: new[1]) }
        }
        .onChange(of: [width, height]) { _, new in (typedWidth, typedHeight) = (new[0], new[1]) }
        .onChange(of: focus) { old, _ in
            if let old { commit(old) }
        }
    }

    /// Applies the number typed into `side`: rounded, and with the other
    /// side following while linked. An emptied field gets its value back.
    private func commit(_ side: Side) {
        // The other field may be being typed in already; a changed size
        // reaches both through `onChange`.
        switch side {
        case .width:
            if let typed = typedWidth, typed != width { (width, height) = link.size(width: typed, height: height) }
            typedWidth = width
        case .height:
            if let typed = typedHeight, typed != height { (width, height) = link.size(height: typed, width: width) }
            typedHeight = height
        }
    }

    private var format: some View {
        Menu(link.format?.label ?? "Custom") {
            ForEach([false, true], id: \.self) { portrait in
                Section(portrait ? "Portrait" : "Landscape") {
                    ForEach(AspectRatio.allCases.filter { $0.isPortrait == portrait }, id: \.self) { format in
                        let s = size(format)
                        Button("\(format.label)  \(s.width) × \(s.height)") {
                            link = SizeLink(format)
                            (width, height) = s
                        }
                    }
                }
            }
            Divider()
            Button("Custom") { link = .free }
        }
        .fixedSize()
        .help("Picture format")
    }

    @ViewBuilder private var fields: some View {
        // The letter after its number: forms would put a field's own label far to its left.
        number($typedWidth, .width, "Width")
        Text("w").foregroundStyle(.secondary)
        Toggle(
            "Keep Format",
            systemImage: "link",
            isOn: Binding(
                get: { link.isLinked },
                set: { link = $0 ? .linked(width: width, height: height) : .free })
        )
        .toggleStyle(.button)
        .labelStyle(.iconOnly)
        .help(link.isLinked ? "Width and height keep the format; click to set them on their own" : "Keep the format")
        number($typedHeight, .height, "Height")
        Text("h").foregroundStyle(.secondary)
        Button("Swap", systemImage: "arrow.left.arrow.right") {
            link = link.turned
            (width, height) = (height, width)
        }
        .labelStyle(.iconOnly)
        .help("Swap width and height")
    }

    private func number(_ value: Binding<Int?>, _ side: Side, _ name: String) -> some View {
        TextField(name, value: value, format: .number.grouping(.never))
            .labelsHidden()
            .textFieldStyle(.roundedBorder)
            .multilineTextAlignment(.trailing)
            .frame(width: 64)
            .focused($focus, equals: side)
            .onSubmit { commit(side) }
            .accessibilityLabel(name)
    }
}

/// A small rounded label, e.g. a preset's style.
struct Badge: View {
    let text: String
    var color: Color = .secondary

    var body: some View {
        Text(text)
            .font(.caption2.weight(.medium))
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .foregroundStyle(color)
            .background(color.opacity(0.12), in: Capsule())
    }
}

enum Pasteboard {
    static func copy(_ text: String) {
        #if os(macOS)
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(text, forType: .string)
        #else
            UIPasteboard.general.string = text
        #endif
    }

    static func copy(png: Data) {
        #if os(macOS)
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setData(png, forType: .png)
        #else
            UIPasteboard.general.setData(png, forPasteboardType: UTType.png.identifier)
        #endif
    }
}

/// The contents of a file from a file picker, which may be outside the sandbox.
func readPickedFile(_ url: URL) throws -> Data {
    let scoped = url.startAccessingSecurityScopedResource()
    defer { if scoped { url.stopAccessingSecurityScopedResource() } }
    return try Data(contentsOf: url)
}

/// The height of every panel's header row (gallery, layers, Generate), so
/// their buttons line up.
enum PanelHeader {
    static let height = 38.0
}

/// Shows or hides a side panel. It sits in the panel's own header while the
/// panel is open, and in the header now at that edge while it is closed, at
/// the same height.
struct PanelButton: View {
    let title: String
    let systemImage: String
    let action: () -> Void

    var body: some View {
        Button(title, systemImage: systemImage) { withAnimation { action() } }
            .labelStyle(.iconOnly)
            .buttonStyle(.borderless)
            .help(title)
    }
}

/// The panels' state, kept per device; read wherever their buttons are.
enum PanelKeys {
    static let generate = "showGeneratePanel"
    static let layers = "composeLayersShown"
    /// The node graph in place of the gallery.
    static let nodes = "showNodeGraph"
    static let layersWidth = "composeLayersWidth"
    /// Edit with Model / Redraw Area as a card over the canvas.
    static let modelEditOpen = "composeModelEditOverCanvas"
}

/// The LoRA Info page's symbol (not the layers one, which is compositions').
enum LoraInfoIcon {
    static let name = "puzzlepiece.extension"
}

/// Opens the LoRA Info page: the symbol only.
struct LoraInfoButton: View {
    let action: () -> Void

    var body: some View {
        Button("LoRA Info", systemImage: LoraInfoIcon.name, action: action)
            .labelStyle(.iconOnly)
            .buttonStyle(.borderless)
            .help("LoRA Info: trigger words, best settings and notes for the server's LoRAs")
    }
}

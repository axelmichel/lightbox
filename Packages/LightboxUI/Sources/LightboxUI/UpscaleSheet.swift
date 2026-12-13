import LightboxCore
import SwiftUI

/// How much to enlarge a picture, with which upscale model, and whether to
/// sample it again for finer detail.
struct UpscaleSheet: View {
    let item: GalleryItem
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @AppStorage("upscaleFactor") private var factor = Upscale.defaultFactor
    /// "" = Lanczos.
    @AppStorage("upscaleModel") private var model = ""
    @AppStorage("upscaleRefines") private var refines = false
    @AppStorage("upscaleRefine") private var refine = Upscale.defaultRefine

    var body: some View {
        let models = app.catalog.upscaleModels
        let chosen = models.contains(model) ? model : nil
        let preset = app.library.presets.first { $0.id == item.recipe.preset.id } ?? item.recipe.preset
        let refineProblem = Upscale.refineProblem(item, preset: preset, catalog: app.catalog)
        let refining = refines && refineProblem == nil
        let limit = refining ? min(Upscale.maxSide, Upscale.maxRefineSide(preset.family)) : Upscale.maxSide
        let size = Upscale.size(width: item.width, height: item.height, factor: factor, limit: limit)
        NavigationStack {
            Form {
                Section {
                    Picker("Enlarge", selection: $factor) {
                        ForEach(Upscale.factors, id: \.self) { f in
                            Text(f.formatted(.number.precision(.fractionLength(0...1))) + "×").tag(f)
                        }
                    }
                    .pickerStyle(.segmented)
                    Picker("Upscaler", selection: $model) {
                        Text("Lanczos (no model)").tag("")
                        ForEach(models, id: \.self) { Text($0).tag($0) }
                    }
                    LabeledContent("Size", value: "\(item.width) × \(item.height) → \(size.width) × \(size.height)")
                } footer: {
                    Text(
                        models.isEmpty
                            ? "The ComfyUI server has no upscale models; put one such as 4x-UltraSharp into its "
                                + "models/upscale_models folder for sharper results than Lanczos."
                            : "An upscale model sharpens edges and textures; Lanczos only smooths."
                    )
                }
                Section {
                    Toggle("Refine Details", isOn: $refines).disabled(refineProblem != nil)
                    if refining {
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text("Change")
                                Spacer()
                                Text("\(Int((refine * 100).rounded()))%").monospacedDigit().foregroundStyle(.secondary)
                            }
                            Slider(value: $refine, in: Upscale.refineRange) { Text("Change") }.labelsHidden()
                        }
                    }
                } footer: {
                    Text(
                        refineProblem
                            ?? "The enlarged picture is sampled again with its prompt, preset and seed, which draws "
                            + "finer detail. Above 40% things start to change. Takes as long as generating it at "
                            + "the new size; refined pictures go up to \(Upscale.maxRefineSide(preset.family)) pixels."
                    )
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Upscale")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Upscale") {
                        app.generation.upscale(
                            item, factor: factor, model: chosen, refine: refining ? refine : nil, app)
                        app.generation.focusRequests += 1
                        dismiss()
                    }
                    .disabled(app.generation.isRunning || (size.width <= item.width && size.height <= item.height))
                }
            }
        }
        #if os(macOS)
            .frame(minWidth: 460, minHeight: 340)
        #endif
    }
}

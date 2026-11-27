import LightboxCore
import SwiftUI

/// How many variants of a picture to make, and how much they may change.
struct VariantsSheet: View {
    let item: GalleryItem
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @AppStorage("variantStrength") private var strength = Variants.defaultStrength
    @AppStorage("variantCount") private var count = Variants.defaultCount

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("Change")
                            Spacer()
                            Text("\(Int((strength * 100).rounded()))%").monospacedDigit().foregroundStyle(.secondary)
                        }
                        Slider(value: $strength, in: Variants.strengthRange) {
                            Text("Change")
                        } minimumValueLabel: {
                            Text("Details").font(.caption)
                        } maximumValueLabel: {
                            Text("Layout").font(.caption)
                        }
                        .labelsHidden()
                    }
                    Stepper("Variants: \(count)", value: $count, in: Variants.countRange)
                } footer: {
                    Text(
                        "Each variant starts from this picture with its own seed and the same prompt and preset. "
                            + "Up to about 30% changes faces, hands and textures; above 50% poses and things start to move."
                    )
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Make Variants")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Make \(count == 1 ? "Variant" : "\(count) Variants")") {
                        app.generation.makeVariants(of: item, strength: strength, count: count, app)
                        app.generation.focusRequests += 1
                        dismiss()
                    }
                    .disabled(app.generation.isRunning)
                }
            }
        }
        #if os(macOS)
            .frame(minWidth: 420, minHeight: 260)
        #endif
    }
}

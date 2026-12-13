import ComfyKit
import Foundation
import LightboxCore

/// Variants of a gallery picture: its recipe sampled again, starting from
/// the picture itself instead of noise, once per seed. A low strength keeps
/// the picture and changes details; a high one keeps little more than the
/// colors and the layout.
enum Variants {
    /// How much may change, as the sampler's denoise.
    static let strengthRange = 0.1...0.8
    static let defaultStrength = 0.35
    static let countRange = 1...8
    static let defaultCount = 4

    /// One run: a picture for the gallery.
    struct Run: Sendable {
        var request: GenerationRequest
        var recipe: GenerationRecipe
    }

    /// The runs for `item` (whose picture is `png`) with `preset`, the
    /// recipe's preset as it is now. The prompt is composed, and so
    /// checked by the guard, with the current `rating`. Guides are left
    /// out: the picture itself holds the layout.
    static func plan(
        of item: GalleryItem, png: Data, preset: GenerationPreset, strength: Double, seeds: [Int],
        rating: ContentRating, catalog: ComfyCatalog, server: String?
    ) -> Result<[Run], GenerationModel.Problem> {
        func fail(_ message: String) -> Result<[Run], GenerationModel.Problem> {
            .failure(GenerationModel.Problem(message: message))
        }
        let recipe = item.recipe
        if let problem = problem(sampling: item, preset: preset, catalog: catalog, to: "make variants") {
            return fail(problem)
        }
        // The picture is encoded at its own size.
        let input: PromptInput
        let prompt: ComposedPrompt
        switch composed(item, preset: preset, width: item.width, height: item.height, rating: rating) {
        case .success(let r): (input, prompt) = r
        case .failure(let problem): return .failure(problem)
        }
        let preset = input.preset
        // The fixes the original had, where they still can run.
        let canFix = catalog.hasDetailer && preset.family != .flux2
        let faceDetector = canFix && recipe.faceDetector != nil ? catalog.faceDetector : nil
        let handDetector = canFix && recipe.handDetector != nil ? catalog.handDetector : nil
        let guideSize = preset.family == .sd15 ? 512 : 1024
        let finish = recipe.finish
        let strength = min(max(strength, strengthRange.lowerBound), strengthRange.upperBound)
        let filename = "variant-\(UUID().uuidString.prefix(8))"
        return .success(
            seeds.map { seed in
                var own = GenerationRecipe(
                    input: input, sent: prompt, seed: seed, finish: finish, faceDetector: faceDetector,
                    handDetector: handDetector, server: server)
                (own.variantOf, own.variantStrength) = (item.id, strength)
                let request = preset.request(
                    prompt, seed: seed,
                    faceFix: faceDetector.map {
                        DetailerRequest(detector: $0, denoise: finish.faceStrength, guideSize: guideSize)
                    },
                    handFix: handDetector.map {
                        DetailerRequest(detector: $0, denoise: finish.handStrength, guideSize: guideSize)
                    },
                    variation: VariationSource(image: png, denoise: strength, filename: filename))
                return Run(request: request, recipe: own)
            })
    }

    /// Why `item` can't be sampled again with `preset` (the recipe's preset
    /// as it is now) `to` do something, `nil` if it can.
    static func problem(sampling item: GalleryItem, preset: GenerationPreset, catalog: ComfyCatalog, to verb: String)
        -> String?
    {
        if item.isCutOut { return "A cut-out has no background to start from; use its original." }
        if preset.usesTemplate { return "Lightbox can't \(verb) yet with presets made from a ComfyUI workflow." }
        if preset.checkpoint.isEmpty {
            return "This picture wasn't generated, so there are no settings to \(verb) with."
        }
        if let problem = preset.problem(with: catalog) { return problem }
        if !catalog.nodes.isEmpty, !(catalog.has("LoadImage") && catalog.has("VAEEncode")) {
            return "The ComfyUI server can't start from a picture: it lacks LoadImage or VAEEncode."
        }
        return nil
    }

    /// The recipe's prompt with `preset` at `width`×`height`, composed and so
    /// checked by the guard with the current `rating`.
    static func composed(
        _ item: GalleryItem, preset: GenerationPreset, width: Int, height: Int, rating: ContentRating
    ) -> Result<(PromptInput, ComposedPrompt), GenerationModel.Problem> {
        var preset = preset
        (preset.width, preset.height) = (width, height)
        let recipe = item.recipe
        let input = PromptInput(
            preset: preset, prompt: recipe.prompt, negative: recipe.negative, extraLoras: recipe.extraLoras,
            modifiers: recipe.modifiers, rating: rating)
        do {
            return .success((input, try compose(input)))
        } catch {
            return .failure(GenerationModel.Problem(message: error.description))
        }
    }
}

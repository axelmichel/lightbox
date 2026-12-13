import ComfyKit
import Foundation
import LightboxCore

/// A gallery picture enlarged: by an upscale model (or only scaled), and if
/// wanted sampled again at the new size with its recipe at a low denoise,
/// which draws finer detail than the upscaler can (a hires fix).
enum Upscale {
    static let factors: [Double] = [1.5, 2, 3, 4]
    static let defaultFactor = 2.0
    /// The long side of an enlarged picture at most.
    static let maxSide = 4096
    /// How much refining may change, as the sampler's denoise.
    static let refineRange = 0.1...0.5
    static let defaultRefine = 0.3
    /// What the recipe records when no upscale model was used.
    static let lanczos = "lanczos"

    /// The long side sampled again at most: larger takes too long and
    /// repeats things in the picture. SD 1.5 drifts sooner.
    static func maxRefineSide(_ family: ModelFamily) -> Int { family == .sd15 ? 1536 : 2048 }

    /// `width`×`height` enlarged by `factor`, in multiples of 8, the long
    /// side at most `limit`.
    static func size(width: Int, height: Int, factor: Double, limit: Int = maxSide) -> (width: Int, height: Int) {
        let scale = min(factor, Double(limit) / Double(max(width, height, 1)))
        func side(_ s: Int) -> Int { max(8, Int((Double(s) * scale / 8).rounded(.down)) * 8) }
        return (side(width), side(height))
    }

    enum Job: Sendable {
        /// Enlarged only.
        case plain(UpscaleRequest)
        /// Enlarged and sampled again.
        case refined(GenerationRequest)
    }

    /// One run: the enlarged picture for the gallery.
    struct Run: Sendable {
        var job: Job
        var recipe: GenerationRecipe
    }

    /// Why refining `item` with `preset` (its recipe's preset as it is
    /// now) isn't possible, `nil` if it is.
    static func refineProblem(_ item: GalleryItem, preset: GenerationPreset, catalog: ComfyCatalog) -> String? {
        Variants.problem(sampling: item, preset: preset, catalog: catalog, to: "refine")
    }

    /// The run enlarging `item` (whose picture is `png`) by `factor` with
    /// the upscale `model` (`nil`: Lanczos only). With `refine` it is sampled
    /// again with `preset` at that denoise: the prompt is composed, and so
    /// checked by the guard, with the current `rating`; the original's seed
    /// is kept, guides and fixes are left out.
    static func plan(
        of item: GalleryItem, png: Data, factor: Double, model: String?, refine: Double?,
        preset: GenerationPreset, rating: ContentRating, catalog: ComfyCatalog, server: String?
    ) -> Result<Run, GenerationModel.Problem> {
        func fail(_ message: String) -> Result<Run, GenerationModel.Problem> {
            .failure(GenerationModel.Problem(message: message))
        }
        // ComfyUI's LoadImage drops the transparency.
        if item.isCutOut {
            return fail("A cut-out would lose its transparency; upscale its original, then remove the background.")
        }
        if !catalog.nodes.isEmpty {
            if !catalog.canScale {
                return fail("The ComfyUI server can't scale pictures: it lacks LoadImage or ImageScale.")
            }
            if let model {
                if !catalog.canUpscaleWithModel {
                    return fail("The ComfyUI server has no upscale model nodes; upscale with Lanczos instead.")
                }
                if !catalog.upscaleModels.contains(model) {
                    return fail("The ComfyUI server has no upscale model “\(model)”.")
                }
            }
        }
        let limit = refine == nil ? maxSide : min(maxSide, maxRefineSide(preset.family))
        let size = size(width: item.width, height: item.height, factor: factor, limit: limit)
        if size.width <= item.width && size.height <= item.height {
            return fail(
                refine == nil
                    ? "This picture is already as large as Lightbox makes them."
                    : "This picture is already as large as Lightbox refines them; upscale it without refining.")
        }
        let upscale = ImageUpscale(model: model, width: size.width, height: size.height)
        // The factor actually used, after the limit and rounding.
        let used = (Double(max(size.width, size.height)) / Double(max(item.width, item.height)) * 100).rounded() / 100
        let filename = "upscale-\(UUID().uuidString.prefix(8))"

        guard let refine else {
            var recipe = item.recipe
            (recipe.preset.width, recipe.preset.height) = size
            (recipe.upscaledFrom, recipe.upscaleFactor, recipe.upscaleModel) = (item.id, used, model ?? lanczos)
            recipe.upscaleRefine = nil
            return .success(
                Run(job: .plain(UpscaleRequest(image: png, filename: filename, upscale: upscale)), recipe: recipe))
        }

        if let problem = refineProblem(item, preset: preset, catalog: catalog) { return fail(problem) }
        let input: PromptInput
        let prompt: ComposedPrompt
        switch Variants.composed(item, preset: preset, width: size.width, height: size.height, rating: rating) {
        case .success(let r): (input, prompt) = r
        case .failure(let problem): return .failure(problem)
        }
        let denoise = min(max(refine, refineRange.lowerBound), refineRange.upperBound)
        let original = item.recipe
        var recipe = GenerationRecipe(
            input: input, sent: prompt, seed: original.seed, finish: original.finish, server: server)
        (recipe.variantOf, recipe.variantStrength) = (original.variantOf, original.variantStrength)
        (recipe.upscaledFrom, recipe.upscaleFactor, recipe.upscaleModel) = (item.id, used, model ?? lanczos)
        recipe.upscaleRefine = denoise
        let request = input.preset.request(
            prompt, seed: original.seed,
            variation: VariationSource(image: png, denoise: denoise, filename: filename, upscale: upscale))
        return .success(Run(job: .refined(request), recipe: recipe))
    }
}

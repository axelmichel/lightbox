import ComfyKit
import Foundation
import LightboxCore
import Testing

@testable import LightboxUI

private func catalog() throws -> ComfyCatalog {
    let url = URL(filePath: #filePath).deletingLastPathComponent()
        .appending(path: "../../../ComfyKit/Tests/ComfyKitTests/Fixtures/object_info.json").standardized
    return try ComfyCatalog(objectInfo: Data(contentsOf: url))
}

private let preset = GenerationPreset(
    name: "Anime", checkpoint: "Sample_Illustrious_v1.safetensors", steps: 28, width: 832, height: 1216)

/// A gallery picture made with `preset` from `prompt`. Not composed, so
/// that the planner's own check is tested (a recipe may be older than the guard).
private func item(_ prompt: String, faceFix: Bool = false) -> GalleryItem {
    let input = PromptInput(preset: preset, prompt: prompt, negative: "lowres", rating: .allAges)
    let recipe = GenerationRecipe(
        input: input, sent: ComposedPrompt(positive: prompt, negative: "lowres", loras: []), seed: 42,
        finish: FinishSettings(),
        faceDetector: faceFix ? "bbox/face_yolov8m.pt" : nil)
    return GalleryItem(width: 896, height: 1152, recipe: recipe)
}

private func plan(_ item: GalleryItem, preset p: GenerationPreset = preset, strength: Double = 0.35, seeds: [Int])
    throws -> Result<[Variants.Run], GenerationModel.Problem>
{
    Variants.plan(
        of: item, png: Data([1, 2, 3]), preset: p, strength: strength, seeds: seeds, rating: .allAges,
        catalog: try catalog(), server: "test-server")
}

@Test func variantsStartFromThePictureWithTheirOwnSeeds() throws {
    let original = item("two kids building a sandcastle on the beach", faceFix: true)
    let runs = try plan(original, seeds: [1, 2, 3]).get()
    #expect(runs.map(\.request.seed) == [1, 2, 3])
    #expect(runs.map(\.recipe.seed) == [1, 2, 3])
    for run in runs {
        let r = run.request
        #expect(r.variation?.image == Data([1, 2, 3]))
        #expect(r.variation?.denoise == 0.35)
        #expect(r.inpaint == nil && r.guides.isEmpty && r.batchSize == 1)
        // The picture's own size, not the preset's.
        #expect((r.width, r.height) == (896, 1152))
        #expect(r.positive.contains("sandcastle"))
        #expect(r.faceFix?.detector == "bbox/face_yolov8m.pt" && r.handFix == nil)
        #expect(run.recipe.variantOf == original.id && run.recipe.variantStrength == 0.35)
        #expect((run.recipe.preset.width, run.recipe.preset.height) == (896, 1152))
    }
}

@Test func variantStrengthStaysInRange() throws {
    let runs = try plan(item("a fox in the snow"), strength: 2, seeds: [1]).get()
    #expect(runs.first?.request.variation?.denoise == Variants.strengthRange.upperBound)
}

@Test func variantsGoThroughTheGuard() throws {
    guard case .failure = try plan(item("loli"), seeds: [1]) else {
        Issue.record("should be blocked")
        return
    }
    guard case .success = try plan(item("a girl and her little brother flying a kite in a park"), seeds: [1]) else {
        Issue.record("a normal scene with kids should pass")
        return
    }
}

@Test func variantsNeedAGeneratedPicture() throws {
    var cut = item("a fox")
    cut.edge = 0.5
    guard case .failure = try plan(cut, seeds: [1]) else {
        Issue.record("a cut-out has no background")
        return
    }

    let composed = GalleryItem(width: 512, height: 512, recipe: .composed(rating: .allAges))
    guard case .failure(let problem) = try plan(composed, preset: composed.recipe.preset, seeds: [1]) else {
        Issue.record("a composition has no model")
        return
    }
    #expect(problem.message.contains("wasn't generated"))
}

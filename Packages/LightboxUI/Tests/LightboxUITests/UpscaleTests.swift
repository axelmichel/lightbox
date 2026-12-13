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
private let model = "4x-made-up-upscaler.pth"

/// A gallery picture made with `preset` from `prompt`. Not composed, so
/// that the planner's own check is tested.
private func item(_ prompt: String, width: Int = 832, height: Int = 1216) -> GalleryItem {
    let input = PromptInput(preset: preset, prompt: prompt, negative: "lowres", rating: .allAges)
    let recipe = GenerationRecipe(
        input: input, sent: ComposedPrompt(positive: prompt, negative: "lowres", loras: []), seed: 42,
        finish: FinishSettings(), faceDetector: "bbox/face_yolov8m.pt")
    return GalleryItem(width: width, height: height, recipe: recipe)
}

private func plan(
    _ item: GalleryItem, factor: Double = 2, model: String? = model, refine: Double? = nil,
    preset p: GenerationPreset = preset, catalog c: ComfyCatalog? = nil
) throws -> Result<Upscale.Run, GenerationModel.Problem> {
    Upscale.plan(
        of: item, png: Data([1, 2, 3]), factor: factor, model: model, refine: refine, preset: p, rating: .allAges,
        catalog: try c ?? catalog(), server: "test-server")
}

@Test func upscaleSizesAreMultiplesOfEightWithinTheLimit() {
    #expect(Upscale.size(width: 832, height: 1216, factor: 2) == (1664, 2432))
    #expect(Upscale.size(width: 833, height: 1217, factor: 1.5) == (1248, 1824))
    // The long side stays within the limit, the shape stays the same.
    #expect(Upscale.size(width: 1024, height: 1536, factor: 4) == (2728, 4096))
    #expect(Upscale.size(width: 832, height: 1216, factor: 2, limit: 2048) == (1400, 2048))
}

@Test func aPlainUpscaleKeepsTheRecipe() throws {
    let original = item("two kids building a sandcastle on the beach")
    let run = try plan(original).get()
    guard case .plain(let request) = run.job else {
        Issue.record("should only be enlarged")
        return
    }
    #expect(request.image == Data([1, 2, 3]))
    #expect(request.upscale == ImageUpscale(model: model, width: 1664, height: 2432))
    #expect(run.recipe.prompt == original.recipe.prompt && run.recipe.seed == 42)
    #expect((run.recipe.preset.width, run.recipe.preset.height) == (1664, 2432))
    #expect(run.recipe.upscaledFrom == original.id && run.recipe.upscaleFactor == 2)
    #expect(run.recipe.upscaleModel == model && run.recipe.upscaleRefine == nil)

    let lanczos = try plan(original, factor: 4, model: nil).get()
    #expect(lanczos.recipe.upscaleModel == Upscale.lanczos)
    // Capped at 4096: what was actually used.
    #expect(lanczos.recipe.upscaleFactor == 3.37)
}

@Test func aPlainUpscaleWorksWithoutARecipe() throws {
    let composed = GalleryItem(width: 512, height: 512, recipe: .composed(rating: .allAges))
    let run = try plan(composed, preset: composed.recipe.preset).get()
    guard case .plain(let request) = run.job else {
        Issue.record("should only be enlarged")
        return
    }
    #expect((request.upscale.width, request.upscale.height) == (1024, 1024))
}

@Test func upscalingNeedsTheServersNodesAndModel() throws {
    guard case .failure(let missing) = try plan(item("a fox"), model: "4x-not-there.pth") else {
        Issue.record("the model isn't on the server")
        return
    }
    #expect(missing.message.contains("4x-not-there.pth"))

    var old = try catalog()
    old.nodes["ImageUpscaleWithModel"] = nil
    guard case .failure = try plan(item("a fox"), catalog: old) else {
        Issue.record("the server can't use upscale models")
        return
    }
    #expect((try? plan(item("a fox"), model: nil, catalog: old).get()) != nil)
    old.nodes["ImageScale"] = nil
    guard case .failure = try plan(item("a fox"), model: nil, catalog: old) else {
        Issue.record("the server can't scale")
        return
    }

    guard case .failure = try plan(item("a fox", width: 4096, height: 4096)) else {
        Issue.record("already as large as it gets")
        return
    }
    var cut = item("a fox")
    cut.edge = 0.5
    guard case .failure(let problem) = try plan(cut) else {
        Issue.record("a cut-out would lose its transparency")
        return
    }
    #expect(problem.message.contains("transparency"))
}

@Test func refiningSamplesTheEnlargedPictureAgain() throws {
    let original = item("two kids building a sandcastle on the beach")
    let run = try plan(original, factor: 1.5, refine: 0.3).get()
    guard case .refined(let r) = run.job else {
        Issue.record("should be sampled again")
        return
    }
    #expect((r.width, r.height) == (1248, 1824))
    #expect(r.variation?.upscale == ImageUpscale(model: model, width: 1248, height: 1824))
    #expect(r.variation?.denoise == 0.3 && r.variation?.image == Data([1, 2, 3]))
    #expect(r.seed == 42 && r.positive.contains("sandcastle"))
    #expect(r.faceFix == nil && r.handFix == nil && r.guides.isEmpty && r.batchSize == 1)
    #expect(run.recipe.upscaledFrom == original.id && run.recipe.upscaleRefine == 0.3)
    #expect(run.recipe.seed == 42 && run.recipe.faceDetector == nil)
    #expect((run.recipe.preset.width, run.recipe.preset.height) == (1248, 1824))

    // Refined pictures stay smaller, and the change within its range.
    let large = try plan(original, factor: 4, refine: 0.9).get()
    guard case .refined(let big) = large.job else { return }
    #expect((big.width, big.height) == (1400, 2048))
    #expect(big.variation?.denoise == Upscale.refineRange.upperBound)
}

@Test func refiningGoesThroughTheGuard() throws {
    guard case .failure = try plan(item("loli"), refine: 0.3) else {
        Issue.record("should be blocked")
        return
    }
    guard case .success = try plan(item("a girl and her little brother flying a kite in a park"), refine: 0.3) else {
        Issue.record("a normal scene with kids should pass")
        return
    }
}

@Test func refiningNeedsAGeneratedPicture() throws {
    let composed = GalleryItem(width: 512, height: 512, recipe: .composed(rating: .allAges))
    let c = try catalog()
    #expect(
        Upscale.refineProblem(composed, preset: composed.recipe.preset, catalog: c)?.contains("wasn't generated")
            == true)
    #expect(Upscale.refineProblem(item("a fox"), preset: preset, catalog: c) == nil)
    guard case .failure = try plan(composed, refine: 0.3, preset: composed.recipe.preset) else {
        Issue.record("a composition has no model")
        return
    }
}

/// Against the fake server (`tools/fake-comfyui`, see the README):
/// `COMFY_URL=http://localhost:8189 swift test --filter upscaleRunsOnTheServer`
@Test(.enabled(if: ProcessInfo.processInfo.environment["COMFY_URL"] != nil), .timeLimit(.minutes(1)))
func upscaleRunsOnTheServer() async throws {
    let base = try ComfyServer.normalizedURL(from: ProcessInfo.processInfo.environment["COMFY_URL"]!)
    let run = try plan(item("a lighthouse")).get()
    guard case .plain(let request) = run.job else { return }
    var promptID: String?
    var pictures: [GeneratedImage] = []
    for try await event in ComfyClient(baseURL: base).upscale(request) {
        if case .queued(let id) = event { promptID = id }
        if case .finished(let images) = event { pictures = images }
    }
    #expect(!pictures.isEmpty)
    let id = try #require(promptID)
    let (data, _) = try await URLSession.shared.data(from: base.appending(path: "history/\(id)"))
    let sent = try #require(JSONValue.parse(data)?[id]?["prompt"]?.array?[2].object)
    let types = Set(sent.values.compactMap { $0["class_type"]?.string })
    #expect(types == ["LoadImage", "UpscaleModelLoader", "ImageUpscaleWithModel", "ImageScale", "PreviewImage"])
    let load = try #require(sent.values.first { $0["class_type"]?.string == "LoadImage" })
    #expect(load["inputs"]?["image"]?.string?.hasPrefix("lightbox/upscale-") == true)
}

import Foundation
import LightboxCore

/// Whether the size fields keep width and height in a format. Linked, a
/// changed side sets the other; free, the format is custom and each side
/// is its own.
struct SizeLink: Equatable {
    /// The format chosen; `nil` = custom.
    var format: AspectRatio?
    /// Width divided by height, kept while linked; `nil` = free.
    var ratio: Double?

    var isLinked: Bool { ratio != nil }

    /// Linked to the format of `width` × `height` if it has one, else free.
    init(width: Int, height: Int) {
        format = AspectRatio.matching(width: width, height: height)
        ratio = format?.ratio
    }

    /// Linked to `format`.
    init(_ format: AspectRatio) {
        self.format = format
        ratio = format.ratio
    }

    /// Free: custom format.
    static let free = SizeLink(format: nil, ratio: nil)

    private init(format: AspectRatio?, ratio: Double?) {
        self.format = format
        self.ratio = ratio
    }

    /// Linked again: to the format of the size, or to its own ratio when it has none.
    static func linked(width: Int, height: Int) -> SizeLink {
        let format = AspectRatio.matching(width: width, height: height)
        return SizeLink(format: format, ratio: format?.ratio ?? Double(width) / Double(max(1, height)))
    }

    /// In multiples of 8, as the models need, from 64 to 4096.
    static func rounded(_ value: Int) -> Int { min(max(64, (value + 4) / 8 * 8), 4096) }

    /// The size after the width was set to `width` (rounded); linked, the
    /// height follows.
    func size(width: Int, height: Int) -> (width: Int, height: Int) {
        let w = Self.rounded(width)
        guard let ratio else { return (w, height) }
        return (w, Self.rounded(Int((Double(w) / ratio).rounded())))
    }

    /// The size after the height was set to `height` (rounded); linked, the
    /// width follows.
    func size(height: Int, width: Int) -> (width: Int, height: Int) {
        let h = Self.rounded(height)
        guard let ratio else { return (width, h) }
        return (Self.rounded(Int((Double(h) * ratio).rounded())), h)
    }

    /// The same link with width and height swapped.
    var turned: SizeLink { SizeLink(format: format?.turned, ratio: ratio.map { 1 / $0 }) }

    /// Whether `width` × `height` still fits the link (rounding to 8 is
    /// never exact). A free link fits anything.
    func fits(width: Int, height: Int) -> Bool {
        guard let ratio else { return true }
        guard width > 0, height > 0 else { return false }
        return abs(log(Double(width) / Double(height)) - log(ratio)) < 0.04
    }
}

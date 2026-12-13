import LightboxCore
import Testing

@testable import LightboxUI

@Test func aLinkedSizeKeepsItsFormat() {
    let link = SizeLink(.r21x9)
    #expect(link.isLinked && link.format == .r21x9)
    // The other side follows, in multiples of 8.
    #expect(link.size(width: 1500, height: 640) == (1504, 648))
    #expect(link.size(height: 900, width: 1536) == (2112, 904))
    #expect(link.fits(width: 1504, height: 648))
    #expect(!link.fits(width: 1024, height: 1024))
}

@Test func aFreeSizeSetsEachSideAlone() {
    let link = SizeLink.free
    #expect(!link.isLinked && link.format == nil)
    #expect(link.size(width: 1501, height: 640) == (1504, 640))
    #expect(link.size(height: 900, width: 1536) == (1536, 904))
    #expect(link.fits(width: 1, height: 4000))
}

@Test func aSizeStartsLinkedToItsFormat() {
    #expect(SizeLink(width: 1216, height: 832) == SizeLink(.r3x2))
    #expect(SizeLink(width: 1000, height: 200) == .free)
    // Linking a custom size keeps its own ratio.
    let custom = SizeLink.linked(width: 1000, height: 200)
    #expect(custom.isLinked && custom.format == nil)
    #expect(custom.size(width: 2000, height: 200) == (2000, 400))
    #expect(SizeLink.linked(width: 832, height: 1216) == SizeLink(.r2x3))
}

@Test func swappingTurnsTheFormat() {
    #expect(SizeLink(.r16x9).turned == SizeLink(.r9x16))
    #expect(SizeLink.free.turned == .free)
}

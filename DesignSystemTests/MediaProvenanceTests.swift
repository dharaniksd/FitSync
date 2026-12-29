import Foundation
import Testing
@testable import Registry

@Test func onlyVerifiedAIDisplaysDisclosure() {
    for classification in [MediaProvenance.Classification.unknown, .manuallyCreated, .licensed, .aiGenerated] {
        for verified in [nil, false, true] {
            let record = MediaProvenance(classification: classification, isVerified: verified)
            #expect(record.requiresDisclosure == (classification == .aiGenerated && verified == true))
        }
    }
    #expect(MediaProvenance.lookup("bundled:unlisted-ai-generated.gif").classification == .unknown)
}

@Test func licensedAIKeepsAttribution() throws {
    let record = MediaProvenance(classification: .aiGenerated, isVerified: true,
                                 licenseIdentifier: "example", attribution: "Creator")
    let data = try JSONEncoder().encode(record)
    let decoded = try JSONDecoder().decode(MediaProvenance.self, from: data)
    #expect(decoded.requiresDisclosure)
    #expect(decoded.licenseIdentifier == "example")
    #expect(decoded.attribution == "Creator")
}

@Test func tennisRejectsOnlyReviewedMedia() {
    #expect(!ReviewedMedia.allows("B2ariSf-WJ4", for: "Tennis"))
    #expect(!ReviewedMedia.allows("https://raw.githubusercontent.com/dharaniksd/GYM/main/exercise_gifs/Tennis.gif", for: "Tennis"))
    #expect(ReviewedMedia.allows("https://images.unsplash.com/photo-1554068865-24cecd4e34b8?w=800", for: "Tennis"))
    #expect(ReviewedMedia.allows("4zWu1yuJ0_g", for: "Rowing Machine"))
    #expect(!ReviewedMedia.allows("4zWu1yuJ0_g", for: "Ski Erg"))
}

@Test func validatesYouTubeDestinations() {
    for input in ["https://youtu.be/4zWu1yuJ0_g?t=15", "https://www.youtube.com/watch?v=4zWu1yuJ0_g", "youtube.com/shorts/4zWu1yuJ0_g", "4zWu1yuJ0_g"] {
        #expect(YouTubeHelper.extractVideoId(from: input) == "4zWu1yuJ0_g")
    }
    for input in ["https://youtu.be.example/4zWu1yuJ0_g", "https://example.org/watch?v=4zWu1yuJ0_g", "bad", "abcdefghij&"] {
        #expect(YouTubeHelper.extractVideoId(from: input) == nil)
        #expect(YouTubeHelper.watchURL(for: input) == nil)
    }
}

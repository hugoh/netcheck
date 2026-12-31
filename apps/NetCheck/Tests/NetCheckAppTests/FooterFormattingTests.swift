import Foundation
@testable import NetCheckApp
import Testing

struct FooterFormattingTests {
    @Test(arguments: [
        (0, "Updated just now"),
        (2, "Updated just now"),
        (3, "Updated 3 seconds ago"),
        (59, "Updated 59 seconds ago"),
        (60, "Updated 1 minute ago"),
        (125, "Updated 2 minutes ago"),
        (3599, "Updated 59 minutes ago"),
        (3600, "Updated 1 hour ago"),
        (18180, "Updated 5 hours ago"),
    ])
    func labelsElapsedTime(seconds: TimeInterval, expected: String) {
        let updated = Date(timeIntervalSince1970: 0)
        #expect(updatedAgoText(now: updated.addingTimeInterval(seconds), updated: updated) == expected)
    }
}

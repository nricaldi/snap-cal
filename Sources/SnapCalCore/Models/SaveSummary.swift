import Foundation

public struct SaveFailure: Hashable, Sendable {
    public var title: String
    public var reason: String

    public init(title: String, reason: String) {
        self.title = title
        self.reason = reason
    }
}

public struct SaveSummary: Hashable, Sendable {
    public var savedCount: Int
    public var failures: [SaveFailure]

    public init(savedCount: Int, failures: [SaveFailure]) {
        self.savedCount = savedCount
        self.failures = failures
    }
}

public import Path

extension Apple.Codesign {
    public struct Options: Sendable, Equatable {
        public let runtime: Swift.Bool

        public let timestamp: Swift.Bool

        public let entitlements: Path::Path?

        public let preserves: Swift.Bool

        public init(runtime: Swift.Bool = true, timestamp: Swift.Bool = true, entitlements: Path::Path? = nil, preserves: Swift.Bool = false) {
            self.runtime = runtime
            self.timestamp = timestamp
            self.entitlements = entitlements
            self.preserves = preserves
        }
    }
}

extension Apple.Codesign.Options {
    public var arguments: [Swift.String] {
        var arguments: [Swift.String] = []
        if runtime { arguments += ["--options", "runtime"] }
        if timestamp { arguments += ["--timestamp"] }
        if let entitlements { arguments += ["--entitlements", entitlements.string] }
        if preserves { arguments += ["--preserve-metadata=entitlements,requirements,flags"] }
        return arguments
    }
}

extension Apple.Codesign.Options: Swift.Hashable {}

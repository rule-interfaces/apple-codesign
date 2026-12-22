extension Apple.Codesign {
    public struct Failure: Swift.Error, Sendable, Equatable, CustomStringConvertible {
        public let description: Swift.String

        public init(_ description: Swift.String) {
            self.description = description
        }
    }
}

extension Apple.Codesign.Failure: Swift.Hashable {}

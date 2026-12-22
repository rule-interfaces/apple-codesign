import Plist

extension Apple.Codesign {
    public struct Signature: Sendable, Equatable {
        public let authority: Swift.String?

        public let team: Swift.String?

        public let runtime: Swift.Bool

        public let timestamped: Swift.Bool

        public let entitlements: [Swift.String]

        public init(authority: Swift.String?, team: Swift.String?, runtime: Swift.Bool, timestamped: Swift.Bool, entitlements: [Swift.String]) {
            self.authority = authority
            self.team = team
            self.runtime = runtime
            self.timestamped = timestamped
            self.entitlements = entitlements
        }
    }
}

extension Apple.Codesign.Signature {
    public init(details: Swift.String, entitlements: [Swift.UInt8]) {
        let lines = details.split(separator: "\n").map(Swift.String.init)
        func value(_ key: Swift.String) -> Swift.String? {
            lines.first { $0.hasPrefix("\(key)=") }.map { Swift.String($0.dropFirst(key.count + 1)) }
        }
        let directory = lines.first { $0.hasPrefix("CodeDirectory ") }
        self.init(
            authority: value("Authority"),
            team: value("TeamIdentifier").flatMap { $0 == "not set" ? nil : $0 },
            runtime: directory.map { $0.contains(/flags=0x[0-9a-f]+\([^)]*runtime[^)]*\)/) } ?? false,
            timestamped: value("Timestamp") != nil,
            entitlements: Self.granted(entitlements)
        )
    }

    static func granted(_ bytes: [Swift.UInt8]) -> [Swift.String] {
        guard !bytes.isEmpty else { return [] }
        do throws(Plist.Error) {
            let plist = try Plist.parse(bytes)
            return Swift.Dictionary(plist).map { members in
                members.filter { Swift.Bool($0.value) != false }.keys.sorted()
            } ?? []
        } catch {
            return []
        }
    }
}

extension Apple.Codesign.Signature: Swift.Hashable {}

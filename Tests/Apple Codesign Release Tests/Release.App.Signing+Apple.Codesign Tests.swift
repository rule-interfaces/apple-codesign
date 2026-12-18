#if Release
    import Apple_Codesign
    import Apple_Codesign_Release
    import Release_App
    import Testing

    @Suite
    struct `Release.App.Signing+Apple.Codesign Tests` {
        static let identities = [
            Apple.Codesign.Identity(name: "Developer ID Application: Example Person (TEAM000000)", team: "TEAM000000", expiry: nil),
            Apple.Codesign.Identity(name: "Apple Development: Example Person (TEAM000000)", team: "TEAM000000", expiry: nil),
            Apple.Codesign.Identity(name: "Developer ID Application: Someone (OTHER00000)", team: "OTHER00000", expiry: nil),
        ]

        static func signing(assessed: Swift.Bool = true) -> Release.App.Signing {
            .codesign(
                Apple.Codesign(
                    identities: { _ in Self.identities },
                    sign: { _ throws(Apple.Codesign.Failure) in },
                    read: { _ in nil },
                    verify: { _ throws(Apple.Codesign.Failure) in },
                    assess: { _ throws(Apple.Codesign.Failure) in
                        guard assessed else { throw .init("Gatekeeper refuses the app") }
                    }
                )
            )
        }

        @Test
        func `only the team's Developer ID identities are offered`() {
            #expect(Self.signing().identities(team: "TEAM000000").map(\.name) == ["Developer ID Application: Example Person (TEAM000000)"])
        }

        @Test
        func `a refused assessment is a release failure with what Gatekeeper said`() {
            #expect(throws: Release.App.Failure("Gatekeeper refuses the app")) {
                try Self.signing(assessed: false).assess("/tmp/Example.app")
            }
        }
    }
#endif

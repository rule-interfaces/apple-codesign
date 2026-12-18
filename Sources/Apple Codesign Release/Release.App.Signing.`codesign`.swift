#if Release
    public import Apple_Codesign
    public import Release_App

    extension Release.App.Signing {
        public static func codesign(_ codesign: Apple.Codesign) -> Self {
            Self(
                identities: { input in
                    codesign.identities()
                        .filter { $0.team == input.team && $0.name.hasPrefix("Developer ID Application:") }
                        .map { Release.App.Signing.Identity(name: $0.name, team: $0.team, expiry: $0.expiry) }
                },
                sign: { input throws(Release.App.Failure) in
                    do throws(Apple.Codesign.Failure) {
                        try codesign.sign(input.path, as: input.identity.name, options: .init(preserves: input.keeping == .bundle))
                    } catch {
                        throw .init(error.description)
                    }
                },
                inspect: { input in
                    codesign.read(input.path).map {
                        Release.App.Signing.Signature(
                            authority: $0.authority,
                            team: $0.team,
                            runtime: $0.runtime,
                            timestamped: $0.timestamped,
                            entitlements: $0.entitlements
                        )
                    }
                },
                assess: { input throws(Release.App.Failure) in
                    do throws(Apple.Codesign.Failure) {
                        try codesign.verify(input.app)
                        try codesign.assess(input.app)
                    } catch {
                        throw .init(error.description)
                    }
                }
            )
        }
    }
#endif

public import Interface
public import Path
public import Process
public import Process_Interface

extension Apple {
    @Interface(inputConformances: ["Swift.Sendable"])
    public struct Codesign: Codesign.Interface, Sendable {
        public protocol Interface {
            func identities() -> [Apple.Codesign.Identity]

            func sign(_ path: Path::Path, as identity: Swift.String, options: Apple.Codesign.Options) throws(Apple.Codesign.Failure)

            func read(_ path: Path::Path) -> Apple.Codesign.Signature?

            func verify(_ path: Path::Path) throws(Apple.Codesign.Failure)

            func assess(_ path: Path::Path) throws(Apple.Codesign.Failure)
        }
    }
}

extension Apple.Codesign {
    public static func process(_ running: Process.Running) -> Self {
        Self(
            identities: { _ in
                let found = Apple.Codesign.Said(running, ["security", "find-identity", "-v", "-p", "codesigning"])
                return Apple.Codesign.Identity.listed(found.output).map { listed in
                    let certificates = Apple.Codesign.Said(running, ["security", "find-certificate", "-Z", "-a", "-c", listed.name, "-p"])
                    return Apple.Codesign.Identity(
                        name: listed.name,
                        team: listed.team,
                        expiry: Apple.Codesign.Identity.expiry(of: listed.hash, in: certificates.output)
                    )
                }
            },
            sign: { input throws(Apple.Codesign.Failure) in
                try Apple.Codesign.Said(running, ["codesign", "--force", "--sign", input.identity] + input.options.arguments + [input.path.string])
                    .succeeded("codesign could not sign \(input.path.string)")
            },
            read: { input in
                let details = Apple.Codesign.Said(running, ["codesign", "-d", "--verbose=4", input.path.string])
                guard details.status == .exited(code: 0) else { return nil }
                let entitlements = Apple.Codesign.Said(running, ["codesign", "-d", "--entitlements", "-", "--xml", input.path.string])
                return Apple.Codesign.Signature(details: details.error, entitlements: entitlements.bytes)
            },
            verify: { input throws(Apple.Codesign.Failure) in
                try Apple.Codesign.Said(running, ["codesign", "--verify", "--strict", "--deep", "--verbose=2", input.path.string])
                    .succeeded("the signature of \(input.path.string) does not verify")
            },
            assess: { input throws(Apple.Codesign.Failure) in
                try Apple.Codesign.Said(running, ["spctl", "--assess", "--type", "execute", input.path.string])
                    .succeeded("Gatekeeper refuses \(input.path.string)")
            }
        )
    }
}

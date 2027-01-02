import Apple_Codesign
import Apple_Codesign_Test_Support
import Path
import Process
import Process_Interface
import Testing
import Time

@Suite
struct `Apple.Codesign Tests` {
    static let app: Path::Path = "/tmp/Example.app"

    static let listed = """
          1) 0123456789ABCDEF0123456789ABCDEF01234567 "Developer ID Application: Example Person (TEAM000000)"
          2) 89ABCDEF0123456789ABCDEF0123456789ABCDEF "Apple Development: Example Person (OTHER00000)"
             2 valid identities found
        """

    static let details = """
        Executable=/Applications/Example.app/Contents/MacOS/Example
        Identifier=com.example.app
        CodeDirectory v=20500 size=1234 flags=0x10000(runtime) hashes=28+7 location=embedded
        Authority=Developer ID Application: Example Person (TEAM000000)
        Authority=Developer ID Certification Authority
        Timestamp=18 Dec 2026 at 10:00:00
        TeamIdentifier=TEAM000000
        """

    static let entitlements = Swift.Array(
        """
        <?xml version="1.0" encoding="UTF-8"?>
        <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
        <plist version="1.0"><dict>
        <key>com.apple.security.app-sandbox</key><true/>
        <key>com.apple.security.get-task-allow</key><false/>
        <key>com.apple.security.network.client</key><true/>
        </dict></plist>
        """.utf8
    )

    static func running(_ answers: [Swift.String: Process.Output], calls: Calls) -> Process.Running {
        Process.Running { input in
            let line = ([input.configuration.executable] + input.configuration.arguments).joined(separator: " ")
            calls.append(line)
            return answers.first { line.hasPrefix($0.key) }?.value ?? Process.Output(status: .exited(code: 1), stdout: [], stderr: [])
        }
    }

    final class Calls: @unchecked Sendable {
        var lines: [Swift.String] = []
        func append(_ line: Swift.String) { lines.append(line) }
    }

    @Test
    func `the listed identities are read with their team`() {
        let listed = Apple.Codesign.Identity.listed(Self.listed)
        #expect(listed.map(\.name) == ["Developer ID Application: Example Person (TEAM000000)", "Apple Development: Example Person (OTHER00000)"])
        #expect(listed.map(\.team) == ["TEAM000000", "OTHER00000"])
        #expect(listed.first?.hash == "0123456789ABCDEF0123456789ABCDEF01234567")
    }

    @Test
    func `a signature is read from the details and the entitlements`() {
        let signature = Apple.Codesign.Signature(details: Self.details, entitlements: Self.entitlements)
        #expect(signature.authority == "Developer ID Application: Example Person (TEAM000000)")
        #expect(signature.team == "TEAM000000")
        #expect(signature.runtime)
        #expect(signature.timestamped)
        #expect(signature.entitlements == ["com.apple.security.app-sandbox", "com.apple.security.network.client"])
    }

    @Test
    func `a signature without the runtime flag or a timestamp says so`() {
        let bare = Apple.Codesign.Signature(details: "CodeDirectory v=20500 size=1 flags=0x2(adhoc) hashes=1+0\nTeamIdentifier=not set", entitlements: [])
        #expect(bare.runtime == false)
        #expect(bare.timestamped == false)
        #expect(bare.team == nil)
        #expect(bare.entitlements.isEmpty)
    }

    @Test
    func `signing passes the identity and the options to codesign`() throws {
        let calls = Calls()
        let codesign = Apple.Codesign.process(Self.running(["codesign --force": .init(status: .exited(code: 0), stdout: [], stderr: [])], calls: calls))
        try codesign.sign("/tmp/Example.app", as: "Developer ID Application: Example Person (TEAM000000)", options: .init(preserves: true))
        #expect(
            calls.lines == [
                "codesign --force --sign Developer ID Application: Example Person (TEAM000000) --options runtime --timestamp --preserve-metadata=entitlements,requirements,flags \(Self.app.string)"
            ]
        )
    }

    @Test
    func `what was signed verifies and has a signature, and a refused verification does not`() throws {
        let done = Process.Output(status: .exited(code: 0), stdout: [], stderr: [])
        let said = Process.Output(status: .exited(code: 0), stdout: [], stderr: Swift.Array(Self.details.utf8))
        let signed = ["codesign --force": done, "codesign --verify": done, "codesign -d --verbose=4": said]
        let codesign = Apple.Codesign.process(Self.running(signed, calls: Calls()))
        #expect(try Apple.Codesign.Laws.signs(Self.app, as: "identity", with: codesign, options: .init(preserves: true)))
        let unverified = Apple.Codesign.process(Self.running(["codesign --force": done], calls: Calls()))
        #expect(try !Apple.Codesign.Laws.signs(Self.app, as: "identity", with: unverified, options: .init(preserves: true)))
    }

    @Test
    func `a refused assessment throws what spctl said`() {
        let refused = Process.Output(status: .exited(code: 3), stdout: [], stderr: Swift.Array("/tmp/Example.app: rejected".utf8))
        let codesign = Apple.Codesign.process(Self.running(["spctl": refused], calls: Calls()))
        #expect(throws: Apple.Codesign.Failure("Gatekeeper refuses \(Self.app.string):\n/tmp/Example.app: rejected")) {
            try codesign.assess("/tmp/Example.app")
        }
    }

    @Test
    func `an unsigned path has no signature`() {
        let codesign = Apple.Codesign.process(Self.running([:], calls: Calls()))
        #expect(codesign.read("/tmp/Example.app") == nil)
    }

    static let certificates = """
        SHA-256 hash: 63343ABFB89A6A03EBB57E9B3F5FA7BE7C4F5C756F3017B3A8C488C3653E9179
        SHA-1 hash: B52CB02FD567E0359FE8FA4D4C41037970FE01B0
        -----BEGIN CERTIFICATE-----
        MIICQzCCAcmgAwIBAgIILcX8iNLFS5UwCgYIKoZIzj0EAwMwZzEbMBkGA1UEAwwS
        QXBwbGUgUm9vdCBDQSAtIEczMSYwJAYDVQQLDB1BcHBsZSBDZXJ0aWZpY2F0aW9u
        IEF1dGhvcml0eTETMBEGA1UECgwKQXBwbGUgSW5jLjELMAkGA1UEBhMCVVMwHhcN
        MTQwNDMwMTgxOTA2WhcNMzkwNDMwMTgxOTA2WjBnMRswGQYDVQQDDBJBcHBsZSBS
        b290IENBIC0gRzMxJjAkBgNVBAsMHUFwcGxlIENlcnRpZmljYXRpb24gQXV0aG9y
        aXR5MRMwEQYDVQQKDApBcHBsZSBJbmMuMQswCQYDVQQGEwJVUzB2MBAGByqGSM49
        AgEGBSuBBAAiA2IABJjpLz1AcqTtkyJygRMc3RCV8cWjTnHcFBbZDuWmBSp3ZHtf
        TjjTuxxEtX/1H7YyYl3J6YRbTzBPEVoA/VhYDKX1DyxNB0cTddqXl5dvMVztK517
        IDvYuVTZXpmkOlEKMaNCMEAwHQYDVR0OBBYEFLuw3qFYM4iapIqZ3r6966/ayySr
        MA8GA1UdEwEB/wQFMAMBAf8wDgYDVR0PAQH/BAQDAgEGMAoGCCqGSM49BAMDA2gA
        MGUCMQCD6cHEFl4aXTQY2e3v9GwOAEZLuN+yRhHFD/3meoyhpmvOwgPUnPWTxnS4
        at+qIxUCMG1mihDK1A3UT82NQz60imOlM27jbdoXt2QfyFMm+YhidDkLF1vLUagM
        6BgD56KyKA==
        -----END CERTIFICATE-----
        SHA-256 hash: B0B1730ECBC7FF4505142C49F1295E6EDA6BCAED7E2C68C5BE91B5A11001F024
        SHA-1 hash: 611E5B662C593A08FF58D14AE22452D198DF6C60
        -----BEGIN CERTIFICATE-----
        MIIEuzCCA6OgAwIBAgIBAjANBgkqhkiG9w0BAQUFADBiMQswCQYDVQQGEwJVUzET
        MBEGA1UEChMKQXBwbGUgSW5jLjEmMCQGA1UECxMdQXBwbGUgQ2VydGlmaWNhdGlv
        biBBdXRob3JpdHkxFjAUBgNVBAMTDUFwcGxlIFJvb3QgQ0EwHhcNMDYwNDI1MjE0
        MDM2WhcNMzUwMjA5MjE0MDM2WjBiMQswCQYDVQQGEwJVUzETMBEGA1UEChMKQXBw
        bGUgSW5jLjEmMCQGA1UECxMdQXBwbGUgQ2VydGlmaWNhdGlvbiBBdXRob3JpdHkx
        FjAUBgNVBAMTDUFwcGxlIFJvb3QgQ0EwggEiMA0GCSqGSIb3DQEBAQUAA4IBDwAw
        ggEKAoIBAQDkkakJH5HbHkdQ6wXtXnmELes2oldMVeyLGYne+Uts9QerIjAC6Bg+
        +FAJ039BqJj50cpmnCRrEdCju+QbKsMflZ56DKRHi1vUFjczy8QPTc4UadHJGXL1
        XQ7Vf1+b8iUDulWPTV0N8WQ1IxVLFVkds5T39pyez1C6wVhQZ48ItCD3y6wsIG9w
        tj8BMIy3Q88PnT3zK0koGsj+zrW5DtleHNbLPbU6rfQPDgCSC7EhFi501TwN22IW
        q6NxkkdTVcGvL0Gz+PvjcM3mo0xFfh9Ma1CWQYnEdGILEINBhzOKgbEwWOxaBDKM
        aLOPHd5lc/9nXmW8Sdh2nzMUZaF3lMktAgMBAAGjggF6MIIBdjAOBgNVHQ8BAf8E
        BAMCAQYwDwYDVR0TAQH/BAUwAwEB/zAdBgNVHQ4EFgQUK9BpR5R2Cf70a40uQKb3
        R01/CF4wHwYDVR0jBBgwFoAUK9BpR5R2Cf70a40uQKb3R01/CF4wggERBgNVHSAE
        ggEIMIIBBDCCAQAGCSqGSIb3Y2QFATCB8jAqBggrBgEFBQcCARYeaHR0cHM6Ly93
        d3cuYXBwbGUuY29tL2FwcGxlY2EvMIHDBggrBgEFBQcCAjCBthqBs1JlbGlhbmNl
        IG9uIHRoaXMgY2VydGlmaWNhdGUgYnkgYW55IHBhcnR5IGFzc3VtZXMgYWNjZXB0
        YW5jZSBvZiB0aGUgdGhlbiBhcHBsaWNhYmxlIHN0YW5kYXJkIHRlcm1zIGFuZCBj
        b25kaXRpb25zIG9mIHVzZSwgY2VydGlmaWNhdGUgcG9saWN5IGFuZCBjZXJ0aWZp
        Y2F0aW9uIHByYWN0aWNlIHN0YXRlbWVudHMuMA0GCSqGSIb3DQEBBQUAA4IBAQBc
        NplMLXi37Yyb3PN3m/J20ncwT8EfhYOFG5k9RzfyqZtAjizUsZAS2L70c5vu0mQP
        y3lPNNiiPvl4/2vIB+x9OYOLUyDTOMSxv5pPCmv/K/xZpwUJfBdAVhEedNO3iyM7
        R6PVbyTi69G3cN8PReEnyvFteO3ntRcXqNx+IjXKJdXZD9Zr1KIkIxH3oayPc4Fg
        xhtbCS+SsvhESPBgOJ4V9T0mZyCKM2r3DYLP3uujL/lTaltkwGMzd/c6ByxW69oP
        IQ7aunMZT7XZNn/Bh1XZp5m5MkL72NVxnn6hUrcbvZNCJBIqxw8dtk2cXmPIS4AX
        UKqK1drk/NAJBzewdXUh
        -----END CERTIFICATE-----
        SHA-256 hash: C2B9B042DD57830E7D117DAC55AC8AE19407D38E41D88F3215BC3A890444A050
        SHA-1 hash: 14698989BFB2950921A42452646D37B50AF017E2
        -----BEGIN CERTIFICATE-----
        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
        -----END CERTIFICATE-----
        """

    @Test
    func `the expiry is read from the certificate with the identity's hash`() {
        let expiry = Apple.Codesign.Identity.expiry(of: "B52CB02FD567E0359FE8FA4D4C41037970FE01B0", in: Self.certificates)
        #expect(expiry == Time.Instant(secondsSinceUnixEpoch: 2_187_800_346))
    }

    @Test
    func `a hash that no certificate has has no expiry`() {
        #expect(Apple.Codesign.Identity.expiry(of: "0123456789ABCDEF0123456789ABCDEF01234567", in: Self.certificates) == nil)
    }

    @Test
    func `each listed identity is answered with the expiry of its certificate`() {
        let found = """
              1) B52CB02FD567E0359FE8FA4D4C41037970FE01B0 "Developer ID Application: Example Person (TEAM000000)"
            """
        let codesign = Apple.Codesign.process(
            Self.running(
                [
                    "security find-identity": .init(status: .exited(code: 0), stdout: Swift.Array(found.utf8), stderr: []),
                    "security find-certificate": .init(status: .exited(code: 0), stdout: Swift.Array(Self.certificates.utf8), stderr: []),
                ],
                calls: Calls()
            )
        )
        #expect(
            codesign.identities() == [
                Apple.Codesign.Identity(
                    name: "Developer ID Application: Example Person (TEAM000000)",
                    team: "TEAM000000",
                    expiry: Time.Instant(secondsSinceUnixEpoch: 2_187_800_346)
                )
            ]
        )
    }

    @Test
    func `a refused verification without any output throws the refusal alone`() {
        let silent = Process.Output(status: .exited(code: 1), stdout: nil, stderr: nil)
        let codesign = Apple.Codesign.process(Self.running(["codesign --verify": silent], calls: Calls()))
        #expect(throws: Apple.Codesign.Failure("the signature of \(Self.app.string) does not verify")) {
            try codesign.verify("/tmp/Example.app")
        }
    }

    @Test
    func `details without a code directory and entitlements that are no dictionary give neither`() {
        let signature = Apple.Codesign.Signature(
            details: "TeamIdentifier=TEAM000000",
            entitlements: Swift.Array("<plist version=\"1.0\"><array/></plist>".utf8)
        )
        #expect(signature.runtime == false)
        #expect(signature.entitlements.isEmpty)
    }
}

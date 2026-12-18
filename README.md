# apple-codesign

Apple's code signing, for Swift

Class: composition.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €1,000 a year.

## Install

- `.package(url: "https://github.com/rule-interfaces/apple-codesign", branch: "main")`
- `.product(name: "Apple Codesign", package: "apple-codesign")`
- `.product(name: "Apple Codesign Release", package: "apple-codesign")`

## Products

- `Apple Codesign` (library)
- `Apple Codesign Release` (library)

## Traits

- `Release`

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Operations

### `Apple.Codesign`

- `identities()`
- `sign(_:as:options:)`
- `read(_:)`
- `verify(_:)`
- `assess(_:)`

## Laws

- `identities()` lists what `security find-identity -v -p codesigning` lists. Each identity's team is the ten characters in parentheses at the end of its name. Its expiry is the `notAfter` of the certificate whose SHA-1 hash is the identity's, as `security find-certificate -Z -a -c` gives it; it is nil when no such certificate can be read.
- `sign(_:as:options:)` runs `codesign --force --sign` with the identity's name. `Apple.Codesign.Options` adds the hardened runtime and a secure timestamp by default, an entitlements file when it names one, and keeps the entitlements, requirements and flags already in a bundle when `preserves` is true.
- `read(_:)` is nil for a path that `codesign -d` cannot read. Otherwise its authority is the first `Authority` line, its team the `TeamIdentifier` (nil when not set), `runtime` whether the code directory's flags hold `runtime`, `timestamped` whether a `Timestamp` line is there, and its entitlements the keys whose value is not `false`, sorted.
- A failed `sign`, `verify` or `assess` throws `Apple.Codesign.Failure` with the last lines the tool wrote.
- `Release.App.Signing.codesign(_:)` offers only the Developer ID Application identities of the team asked for. It signs with the hardened runtime and a timestamp, and keeps a bundle's metadata when release keeps the bundle. Its assessment verifies the signature and then asks Gatekeeper.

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

## Interface

### Apple_Codesign

- `Apple.Codesign` (struct)
- `Apple.Codesign.Failure` (struct)
- `Apple.Codesign.Identity` (struct)
- `Apple.Codesign.Interface` (protocol)
- `Apple.Codesign.Options` (struct)
- `Apple.Codesign.Said` (struct)
- `Apple.Codesign.Signature` (struct)

## Operations

### `Apple.Codesign`

- `identities()`
- `sign(_:as:options:)`
- `read(_:)`
- `verify(_:)`
- `assess(_:)`

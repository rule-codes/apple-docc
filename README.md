# apple-docc

Not affiliated with or endorsed by Apple.

The syntax Apple DocC adds to CommonMark: block directives and asides

Class: standard.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €2,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/apple-docc", branch: "main")`
- `.product(name: "Apple DocC", package: "apple-docc")`

Module `Either` here has the same name as the one of pointfreeco/swift-prelude; to use both, write:

`.product(name: "Either", package: "swift-prelude", moduleAliases: ["Either": "PointFreeEither"])`

Module `Tagged` here has the same name as the one of pointfreeco/swift-tagged; to use both, write:

`.product(name: "Tagged", package: "swift-tagged", moduleAliases: ["Tagged": "PointFreeTagged"])`

## Products

- `Apple DocC` (library)

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### Apple_DocC

- `Apple.DocC` (enum)
- `Apple.DocC.Aside` (struct)
- `Apple.DocC.Aside.Kind` (struct)
- `Apple.DocC.Directive` (struct)
- `Apple.DocC.Directive.Argument` (struct)
- `Apple.DocC.Directive.Argument.Error` (enum)
- `Apple.DocC.Directive.Argument.Extent` (struct)
- `Apple.DocC.Directive.Start` (struct)
- `Apple.DocC.Directive.Start.State` (struct)

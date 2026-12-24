public import Apple
public import Text

extension Apple.DocC.Directive.Argument {
    public enum Error: Swift.Error, Sendable {
        case missingComma(Text.Range?)
        case missingValue(Text.Range?)
        case repeatedName(String, Text.Range?)
        case unterminatedQuote(Text.Range?)
    }
}

extension Apple.DocC.Directive.Argument.Error {
    public var range: Text.Range? {
        switch self {
        case .missingComma(let range), .missingValue(let range), .repeatedName(_, let range), .unterminatedQuote(let range):
            range
        }
    }
}

extension Apple.DocC.Directive.Argument.Error: Swift.Hashable {
    public static func == (lhs: Self, rhs: Self) -> Bool {
        switch (lhs, rhs) {
        case (.missingComma, .missingComma), (.missingValue, .missingValue), (.unterminatedQuote, .unterminatedQuote): true
        case (.repeatedName(let lhs, _), .repeatedName(let rhs, _)): lhs == rhs
        default: false
        }
    }

    public func hash(into hasher: inout Hasher) {
        switch self {
        case .missingComma: hasher.combine(0)
        case .missingValue: hasher.combine(1)

        case .repeatedName(let name, _):
            hasher.combine(2)
            hasher.combine(name)

        case .unterminatedQuote: hasher.combine(3)
        }
    }
}

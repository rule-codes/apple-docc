import ASCII
import Apple
import CommonMark
import Standard_Library_Extensions
import Standard_Library_Extensions_Span
import Text

extension Apple.DocC.Directive.Start {
    struct Arguments: Sendable {
        var list: [Apple.DocC.Directive.Argument] = []
        var errors: [Apple.DocC.Directive.Argument.Error] = []
        private var expected = Expected.first
    }
}

extension Apple.DocC.Directive.Start.Arguments {
    private enum Expected: Sendable {
        case first
        case argument
        case value(Name)
        case comma
    }

    private struct Name: Sendable {
        let text: String
        let range: Text.Range?
    }
}

extension Apple.DocC.Directive.Start.Arguments {
    mutating func read(_ line: borrowing CommonMark.Extension.Line, from start: Int) -> Int? {
        var index = Self.skipSpaces(line.bytes, from: start)
        while let byte = line.bytes.element(at: index) {
            switch byte {
            case .ascii.rightParenthesis:
                switch expected {
                case .value(let name): errors.append(.missingValue(name.range))
                case .argument: errors.append(.missingValue(Self.range(line, at: index)))
                case .first, .comma: break
                }
                expected = .comma
                return index &+ 1

            case .ascii.comma:
                switch expected {
                case .value(let name): errors.append(.missingValue(name.range))
                case .first, .argument: errors.append(.missingValue(Self.range(line, at: index)))
                case .comma: break
                }
                expected = .argument
                index &+= 1

            default:
                index = token(line, from: index)
            }
            index = Self.skipSpaces(line.bytes, from: index)
        }
        return nil
    }

    mutating func end() {
        if case .value(let name) = expected {
            errors.append(.missingValue(name.range))
            expected = .comma
        }
    }

    private mutating func token(_ line: borrowing CommonMark.Extension.Line, from start: Int) -> Int {
        if case .comma = expected {
            errors.append(.missingComma(Self.range(line, at: start)))
            expected = .argument
        }
        let name = Self.name(line.bytes, from: start)
        if case .value(let pending) = expected {
            guard let name, Self.isSeparated(line.bytes, at: name.after) else { return value(line, from: start, name: pending) }
            errors.append(.missingValue(pending.range))
        }
        guard let name else { return value(line, from: start, name: nil) }
        let text = Self.string(line.bytes, name.range)
        let range = line.range(of: name.range)
        if list.contains(where: { $0.name == text }) {
            errors.append(.repeatedName(text, range))
        }
        expected = .value(Name(text: text, range: range))
        return name.after
    }

    private mutating func value(_ line: borrowing CommonMark.Extension.Line, from start: Int, name: Name?) -> Int {
        let isQuoted = line.bytes.element(at: start) == .ascii.quotationMark
        var index = isQuoted ? start &+ 1 : start
        var end = index
        var value: [Byte] = []
        value.reserveCapacity(line.bytes.count)
        var length = 0
        var isClosed = false
        while var byte = line.bytes.element(at: index) {
            if isQuoted, byte == .ascii.quotationMark {
                index &+= 1
                end = index
                length = value.count
                isClosed = true
                break
            }
            if !isQuoted, byte == .ascii.comma || byte == .ascii.rightParenthesis { break }
            if !isQuoted, Self.isSpace(byte) {
                let next = Self.skipSpaces(line.bytes, from: index)
                if Self.startsArgument(line.bytes, at: next) { break }
            }
            if byte == .ascii.backslash, let next = line.bytes.element(at: index &+ 1), Self.isPunctuation(next) {
                index &+= 1
                byte = next
            }
            value.append(byte)
            index &+= 1
            if isQuoted || !Self.isSpace(byte) {
                end = index
                length = value.count
            }
        }
        if isQuoted, !isClosed {
            errors.append(.unterminatedQuote(line.range(of: Range(from: start, upTo: end))))
        }
        let extent = line.range(of: Range(from: start, upTo: end)).flatMap { Self.extent(name: name?.range, value: $0) }
        list.append(Apple.DocC.Directive.Argument(name: name?.text, value: String(decoding: value.prefix(max(0, length)), as: UTF8.self), extent: extent))
        expected = .comma
        return index
    }
}

extension Apple.DocC.Directive.Start.Arguments {
    private static func extent(name: Text.Range?, value: Text.Range) -> Apple.DocC.Directive.Argument.Extent? {
        guard let name else { return Apple.DocC.Directive.Argument.Extent(range: value, value: value) }
        do throws(Text.Range.Error) {
            let range = try Text.Range(start: name.start, end: value.end)
            return Apple.DocC.Directive.Argument.Extent(range: range, name: name, value: value)
        } catch {
            return nil
        }
    }

    private static func name(_ bytes: Span<Byte>, from start: Int) -> (range: Range<Int>, after: Int)? {
        var index = start
        while let byte = bytes.element(at: index), isName(byte, isFirst: index == start) { index &+= 1 }
        let end = index
        guard end > start else { return nil }
        index = skipSpaces(bytes, from: index)
        guard bytes.element(at: index) == .ascii.colon else { return nil }
        index &+= 1
        if bytes.element(at: index) == .ascii.solidus, bytes.element(at: index &+ 1) == .ascii.solidus { return nil }
        return (start..<end, index)
    }

    private static func isSeparated(_ bytes: Span<Byte>, at index: Int) -> Bool {
        guard let byte = bytes.element(at: index) else { return true }
        return isSpace(byte) || byte == .ascii.quotationMark
    }

    private static func startsArgument(_ bytes: Span<Byte>, at index: Int) -> Bool {
        if bytes.element(at: index) == .ascii.quotationMark { return true }
        guard let name = name(bytes, from: index) else { return false }
        return isSeparated(bytes, at: name.after)
    }

    private static func isName(_ byte: Byte, isFirst: Bool) -> Bool {
        if byte == .ascii.underline { return true }
        guard let code = code(byte) else { return false }
        return code.isLetter || (!isFirst && code.isDigit)
    }

    private static func isPunctuation(_ byte: Byte) -> Bool {
        code(byte)?.isPunctuation == true
    }

    private static func code(_ byte: Byte) -> ASCII.Code? {
        do throws(ASCII.Code.Error) {
            return try ASCII.Code(byte)
        } catch {
            return nil
        }
    }

    private static func isSpace(_ byte: Byte) -> Bool {
        byte == .ascii.space || byte == .ascii.tab
    }

    static func skipSpaces(_ bytes: Span<Byte>, from start: Int) -> Int {
        var index = start
        while let byte = bytes.element(at: index), isSpace(byte) { index &+= 1 }
        return index
    }

    private static func range(_ line: borrowing CommonMark.Extension.Line, at index: Int) -> Text.Range? {
        line.range(of: Range(from: index, upTo: index &+ 1))
    }

    static func string(_ bytes: Span<Byte>, _ range: Range<Int>) -> String {
        var copy: [Byte] = []
        copy.reserveCapacity(range.count)
        for index in range {
            if let byte = bytes.element(at: index) { copy.append(byte) }
        }
        return String(decoding: copy, as: UTF8.self)
    }
}

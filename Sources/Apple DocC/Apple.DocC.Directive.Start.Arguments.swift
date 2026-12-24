import ASCII
import Apple
import CommonMark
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
        while index < line.bytes.count {
            switch line.bytes[index] {
            case .ascii.rightParenthesis:
                switch expected {
                case .value(let name): errors.append(.missingValue(name.range))
                case .argument: errors.append(.missingValue(line.range(of: index..<index + 1)))
                case .first, .comma: break
                }
                expected = .comma
                return index + 1

            case .ascii.comma:
                switch expected {
                case .value(let name): errors.append(.missingValue(name.range))
                case .first, .argument: errors.append(.missingValue(line.range(of: index..<index + 1)))
                case .comma: break
                }
                expected = .argument
                index += 1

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
            errors.append(.missingComma(line.range(of: start..<start + 1)))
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
        let isQuoted = line.bytes[start] == .ascii.quotationMark
        var index = isQuoted ? start + 1 : start
        var end = index
        var value: [Byte] = []
        value.reserveCapacity(line.bytes.count - index)
        var length = 0
        var isClosed = false
        while index < line.bytes.count {
            var byte = line.bytes[index]
            if isQuoted, byte == .ascii.quotationMark {
                index += 1
                end = index
                length = value.count
                isClosed = true
                break
            }
            if !isQuoted, byte == .ascii.comma || byte == .ascii.rightParenthesis { break }
            if !isQuoted, Self.isSpace(byte) {
                let next = Self.skipSpaces(line.bytes, from: index)
                if next < line.bytes.count, Self.startsArgument(line.bytes, at: next) { break }
            }
            if byte == .ascii.backslash, index + 1 < line.bytes.count, Self.isPunctuation(line.bytes[index + 1]) {
                index += 1
                byte = line.bytes[index]
            }
            value.append(byte)
            index += 1
            if isQuoted || !Self.isSpace(byte) {
                end = index
                length = value.count
            }
        }
        value.removeLast(value.count - length)
        if isQuoted, !isClosed {
            errors.append(.unterminatedQuote(line.range(of: start..<end)))
        }
        let extent = line.range(of: start..<end).map { Self.extent(name: name?.range, value: $0) }
        list.append(Apple.DocC.Directive.Argument(name: name?.text, value: String(decoding: value, as: UTF8.self), extent: extent))
        expected = .comma
        return index
    }
}

extension Apple.DocC.Directive.Start.Arguments {
    private static func extent(name: Text.Range?, value: Text.Range) -> Apple.DocC.Directive.Argument.Extent {
        guard let name else { return .init(range: value, value: value) }
        do throws(Text.Range.Error) {
            return .init(range: try Text.Range(start: name.start, end: value.end), name: name, value: value)
        } catch {
            preconditionFailure("A value ends before its name starts: \(error)")
        }
    }

    private static func name(_ bytes: Span<Byte>, from start: Int) -> (range: Range<Int>, after: Int)? {
        var index = start
        while index < bytes.count, isName(bytes[index], isFirst: index == start) { index += 1 }
        guard index > start else { return nil }
        let end = index
        index = skipSpaces(bytes, from: index)
        guard index < bytes.count, bytes[index] == .ascii.colon else { return nil }
        index += 1
        if index + 1 < bytes.count, bytes[index] == .ascii.solidus, bytes[index + 1] == .ascii.solidus { return nil }
        return (start..<end, index)
    }

    private static func isSeparated(_ bytes: Span<Byte>, at index: Int) -> Bool {
        index == bytes.count || isSpace(bytes[index]) || bytes[index] == .ascii.quotationMark
    }

    private static func startsArgument(_ bytes: Span<Byte>, at index: Int) -> Bool {
        if bytes[index] == .ascii.quotationMark { return true }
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
        while index < bytes.count, isSpace(bytes[index]) { index += 1 }
        return index
    }

    private static func string(_ bytes: Span<Byte>, _ range: Range<Int>) -> String {
        var copy: [Byte] = []
        copy.reserveCapacity(range.count)
        for index in range { copy.append(bytes[index]) }
        return String(decoding: copy, as: UTF8.self)
    }
}

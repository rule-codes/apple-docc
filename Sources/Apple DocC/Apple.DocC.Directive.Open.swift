import ASCII
public import Apple
public import CommonMark

extension Apple.DocC.Directive {
    struct Open: CommonMark.Parser.Block {
        let name: String
        var arguments: [String] = []
        var state: State = .name
        var indentation: Int?

        init(name: String) {
            self.name = name
        }
    }
}

extension Apple.DocC.Directive.Open {
    enum State: Equatable {
        case name
        case arguments
        case contents
        case done
    }
}

extension Apple.DocC.Directive.Open {
    var isContainer: Bool { state == .contents }

    var acceptsLines: Bool { state == .arguments }

    var isInterruptible: Bool { false }

    mutating func `continue`(_ line: inout CommonMark.Parser.Line) -> CommonMark.Parser.Continuation {
        switch state {
        case .arguments:
            return .matched

        case .contents:
            if !line.isBlank {
                let inner = indentation ?? line.indent
                indentation = inner
                line.advance(by: min(line.indent, inner), columns: true)
                line.findNextNonspace()
            }
            return .matched

        case .name, .done:
            return .unmatched
        }
    }

    func closes(_ line: CommonMark.Parser.Line) -> Bool {
        state == .contents && line.byte(at: line.nextNonspace) == .ascii.rightCurlyBracket
    }

    mutating func add(_ line: CommonMark.Parser.Line) {
        read(line.bytes, from: line.offset, opening: false)
    }

    func finish(
        _ blocks: [CommonMark.Block],
        inlines: (String) -> [CommonMark.Inline]
    ) -> CommonMark.Block {
        .extension(Apple.DocC.Directive(name: name, arguments: arguments, blocks: blocks))
    }

    mutating func read(_ bytes: [Byte], from start: Int, opening: Bool) {
        var index = start
        if opening {
            index = Self.skipSpaces(bytes, from: index)
            if index < bytes.count, bytes[index] == .ascii.leftParenthesis {
                state = .arguments
                index += 1
            }
        }
        if state == .arguments {
            index = Self.skipSpaces(bytes, from: index)
            let segmentStart = index
            var isQuoted = false
            while index < bytes.count, bytes[index] != .ascii.lf {
                let byte = bytes[index]
                if byte == .ascii.backslash {
                    index += 2
                    continue
                }
                if byte == .ascii.quotationMark {
                    isQuoted.toggle()
                } else if byte == .ascii.rightParenthesis, !isQuoted {
                    break
                }
                index += 1
            }
            let segmentEnd = min(index, bytes.count)
            var trimmedEnd = segmentEnd
            while trimmedEnd > segmentStart, bytes[trimmedEnd - 1] == .ascii.lf { trimmedEnd -= 1 }
            if trimmedEnd > segmentStart {
                arguments.append(String(decoding: bytes[segmentStart..<trimmedEnd], as: UTF8.self))
            }
            guard index < bytes.count, bytes[index] == .ascii.rightParenthesis else { return }
            index += 1
        }
        index = Self.skipSpaces(bytes, from: index)
        if index < bytes.count, bytes[index] == .ascii.leftCurlyBracket {
            state = .contents
        } else {
            state = .done
        }
    }

    static func skipSpaces(_ bytes: [Byte], from start: Int) -> Int {
        var index = start
        while index < bytes.count, bytes[index] == .ascii.space || bytes[index] == .ascii.tab { index += 1 }
        return index
    }
}

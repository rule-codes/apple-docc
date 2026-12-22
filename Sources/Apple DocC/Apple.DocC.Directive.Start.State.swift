import ASCII
public import Apple
import CommonMark

extension Apple.DocC.Directive.Start {
    public struct State: Sendable {
        let name: String
        var arguments: [String] = []

        init(name: String) {
            self.name = name
        }
    }
}

extension Apple.DocC.Directive.Start.State {
    mutating func open(_ line: Span<Byte>, from start: Int) -> CommonMark.Extension.Content {
        let index = Self.skipSpaces(line, from: start)
        if index < line.count, line[index] == .ascii.leftParenthesis {
            return read(line, from: index + 1)
        }
        return Self.contents(line, from: index)
    }

    mutating func read(_ line: Span<Byte>, from start: Int) -> CommonMark.Extension.Content {
        let start = Self.skipSpaces(line, from: start)
        var index = start
        var isQuoted = false
        while index < line.count {
            let byte = line[index]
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
        let end = min(index, line.count)
        if end > start {
            var bytes: [Byte] = []
            bytes.reserveCapacity(end - start)
            for index in start..<end { bytes.append(line[index]) }
            arguments.append(String(decoding: bytes, as: UTF8.self))
        }
        guard index < line.count else { return .lines }
        return Self.contents(line, from: index + 1)
    }

    static func contents(_ line: Span<Byte>, from start: Int) -> CommonMark.Extension.Content {
        let index = skipSpaces(line, from: start)
        return index < line.count && line[index] == .ascii.leftCurlyBracket ? .blocks(closing: .ascii.rightCurlyBracket) : .none
    }

    static func skipSpaces(_ line: Span<Byte>, from start: Int) -> Int {
        var index = start
        while index < line.count, line[index] == .ascii.space || line[index] == .ascii.tab { index += 1 }
        return index
    }
}

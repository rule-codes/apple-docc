import ASCII
public import Apple
import CommonMark

extension Apple.DocC.Directive.Start {
    public struct State: Sendable {
        let name: String
        var arguments = Arguments()

        init(name: String) {
            self.name = name
        }
    }
}

extension Apple.DocC.Directive.Start.State {
    mutating func open(_ line: borrowing CommonMark.Extension.Line, from start: Int) -> CommonMark.Extension.Content {
        let index = Apple.DocC.Directive.Start.Arguments.skipSpaces(line.bytes, from: start)
        if index < line.bytes.count, line.bytes[index] == .ascii.leftParenthesis {
            return read(line, from: index + 1)
        }
        return Self.contents(line.bytes, from: index)
    }

    mutating func read(_ line: borrowing CommonMark.Extension.Line, from start: Int) -> CommonMark.Extension.Content {
        guard let end = arguments.read(line, from: start) else { return .lines }
        return Self.contents(line.bytes, from: end)
    }

    static func contents(_ line: Span<Byte>, from start: Int) -> CommonMark.Extension.Content {
        let index = Apple.DocC.Directive.Start.Arguments.skipSpaces(line, from: start)
        return index < line.count && line[index] == .ascii.leftCurlyBracket ? .blocks(closing: .ascii.rightCurlyBracket) : .none
    }
}

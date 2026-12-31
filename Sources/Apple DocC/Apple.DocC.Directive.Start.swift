import ASCII
public import Apple
public import CommonMark
import Standard_Library_Extensions_Span

extension Apple.DocC.Directive {
    public struct Start: CommonMark.Extension.Start {
        public init() {}
    }
}

extension Apple.DocC.Directive.Start {
    public func open(
        _ line: CommonMark.Extension.Line,
        after paragraph: CommonMark.Extension.Line,
        in place: CommonMark.Extension.Place
    ) -> CommonMark.Extension.Match<State>? {
        let bytes = line.bytes
        guard place == .document || place == .own, bytes.element(at: 0) == .ascii.commercialAt else { return nil }
        var end = 1
        while let byte = bytes.element(at: end), !Self.endsName(byte) { end &+= 1 }
        guard end > 1 else { return nil }
        var state = State(name: Arguments.string(bytes, 1..<end))
        let content = state.open(line, from: end)
        return CommonMark.Extension.Match(state: state, content: content)
    }

    public func read(_ line: CommonMark.Extension.Line, into state: inout State) -> CommonMark.Extension.Content {
        state.read(line, from: 0)
    }

    public func finish(
        _ state: State,
        blocks: CommonMark.Located<[CommonMark.Block]>,
        inlines: (CommonMark.Extension.Passage) -> CommonMark.Located<[CommonMark.Inline]>
    ) -> CommonMark.Located<CommonMark.Block> {
        var arguments = state.arguments
        arguments.end()
        let directive = Apple.DocC.Directive(name: state.name, arguments: arguments.list, errors: arguments.errors, blocks: blocks.value)
        return CommonMark.Located(.extension(directive), extents: blocks.extents)
    }

    static func endsName(_ byte: Byte) -> Bool {
        switch byte {
        case .ascii.leftParenthesis, .ascii.rightParenthesis, .ascii.comma, .ascii.colon,
            .ascii.leftCurlyBracket, .ascii.space, .ascii.tab, .ascii.lf:
            true

        default:
            false
        }
    }
}

extension Apple.DocC.Directive.Start: Swift.Equatable {}
extension Apple.DocC.Directive.Start: Swift.Hashable {}

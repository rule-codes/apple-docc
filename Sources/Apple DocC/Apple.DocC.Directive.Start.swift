public import ASCII
public import Apple
public import CommonMark

extension Apple.DocC.Directive {
    public struct Start: CommonMark.Extension.Start {
        public init() {}
    }
}

extension Apple.DocC.Directive.Start {
    public func open(
        _ line: Span<Byte>,
        after paragraph: Span<Byte>,
        in place: CommonMark.Extension.Place
    ) -> CommonMark.Extension.Match<State>? {
        guard place == .document || place == .own, line[0] == .ascii.commercialAt else { return nil }
        var end = 1
        while end < line.count, !Self.endsName(line[end]) { end += 1 }
        guard end > 1 else { return nil }
        var name: [Byte] = []
        name.reserveCapacity(end - 1)
        for index in 1..<end { name.append(line[index]) }
        var state = State(name: String(decoding: name, as: UTF8.self))
        let content = state.open(line, from: end)
        return CommonMark.Extension.Match(state: state, content: content)
    }

    public func read(_ line: Span<Byte>, into state: inout State) -> CommonMark.Extension.Content {
        state.read(line, from: 0)
    }

    public func finish(
        _ state: State,
        blocks: [CommonMark.Block],
        inlines: (String) -> [CommonMark.Inline]
    ) -> CommonMark.Block {
        .extension(Apple.DocC.Directive(name: state.name, arguments: state.arguments, blocks: blocks))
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

public import Apple
public import CommonMark

extension Apple.DocC {
    public struct Aside: Sendable {
        public var kind: Kind
        public var blocks: [CommonMark.Block]

        public init(kind: Kind, blocks: [CommonMark.Block]) {
            self.kind = kind
            self.blocks = blocks
        }
    }
}

extension Apple.DocC.Aside {
    public init(quote blocks: [CommonMark.Block]) {
        guard case .paragraph(var content) = blocks.first,
            case .text(let text) = content.first,
            let colon = text.firstIndex(of: ":")
        else {
            self.init(kind: .note, blocks: blocks)
            return
        }
        let rest = text[text.index(after: colon)...].drop { $0 == " " || $0 == "\t" }
        content[0] = .text(String(rest))
        var remaining = blocks
        remaining[0] = .paragraph(content)
        self.init(kind: Kind(name: String(text[..<colon])), blocks: remaining)
    }
}

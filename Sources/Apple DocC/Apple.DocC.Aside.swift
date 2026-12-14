public import Apple
public import CommonMark

extension Apple.DocC {
    public struct Aside: CommonMark.Block.Extension {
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

extension Apple.DocC.Aside {
    public static func read(_ blocks: [CommonMark.Block]) -> [CommonMark.Block] {
        var result: [CommonMark.Block] = []
        result.reserveCapacity(blocks.count)
        for block in blocks {
            switch block {
            case .quote(let quote):
                result.append(.extension(Apple.DocC.Aside(quote: quote)))

            case .list(var list):
                for index in list.items.indices {
                    list.items[index].blocks = read(list.items[index].blocks)
                }
                result.append(.list(list))

            default:
                result.append(block)
            }
        }
        return result
    }
}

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
        read(CommonMark.Located(blocks), in: "").value
    }

    public static func read(
        _ blocks: CommonMark.Located<[CommonMark.Block]>,
        in markdown: String,
        parser: CommonMark.Parser = Apple.DocC.parser
    ) -> CommonMark.Located<[CommonMark.Block]> {
        var result = CommonMark.Located<[CommonMark.Block]>([], extents: blocks.extents)
        result.value.reserveCapacity(blocks.value.count)
        for index in blocks.value.indices {
            let isLocated = index < blocks.extents.count
            switch blocks.value[index] {
            case .quote(let quote):
                let aside = Apple.DocC.Aside(quote: quote)
                result.value.append(.extension(aside))
                if isLocated {
                    let extents = blocks.extents[index].children
                    result.extents[index].children = aside.extents(of: quote, extents, in: markdown, parser)
                }

            case .list(var list):
                for item in list.items.indices {
                    let extents = isLocated ? blocks.extents[index].children[item].children : []
                    let inner = read(CommonMark.Located(list.items[item].blocks, extents: extents), in: markdown, parser: parser)
                    list.items[item].blocks = inner.value
                    if isLocated { result.extents[index].children[item].children = inner.extents }
                }
                result.value.append(.list(list))

            case let block:
                result.value.append(block)
            }
        }
        return result
    }

    func extents(
        of quote: [CommonMark.Block],
        _ extents: [CommonMark.Extent],
        in markdown: String,
        _ parser: CommonMark.Parser
    ) -> [CommonMark.Extent] {
        guard case .paragraph(let before) = quote.first, case .text(let text) = before.first,
            case .paragraph(let after) = blocks.first, case .text(let rest) = after.first,
            text.utf8.count > rest.utf8.count, let extent = extents.first?.children.first,
            let place = parser.extent(
                of: (text.utf8.count - rest.utf8.count)..<text.utf8.count,
                of: extent,
                in: markdown
            )
        else { return extents }
        var extents = extents
        extents[0].children[0] = place
        return extents
    }
}

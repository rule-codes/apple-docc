import Apple
import Apple_DocC
import CommonMark
import Testing

@Suite
struct `Apple.DocC Tests` {
    func directive(_ block: CommonMark.Block?) -> Apple.DocC.Directive? {
        guard case .extension(let node) = block else { return nil }
        return node as? Apple.DocC.Directive
    }

    @Test
    func `a directive line interrupts a paragraph and holds its arguments`() {
        let document = CommonMark.Document(Apple.DocC.parser.parse("# Title\n@T(0:00, Brandon)\nText\n"))
        #expect(document.blocks.count == 3)
        let timestamp = directive(document.blocks[1])
        #expect(timestamp?.name == "T")
        #expect(timestamp?.arguments.map(\.value) == ["0:00", "Brandon"])
        #expect(timestamp?.blocks.isEmpty == true)
        guard case .paragraph = document.blocks[2] else {
            Issue.record("the line after the directive is a paragraph")
            return
        }
    }

    @Test
    func `a directive without braces ends at its line`() {
        let document = CommonMark.Document(Apple.DocC.parser.parse("Before\n@Comment(x)\nAfter\n"))
        #expect(document.blocks.count == 3)
        #expect(directive(document.blocks[1])?.name == "Comment")
    }

    @Test
    func `a directive with braces holds the blocks up to its closing brace`() {
        let document = CommonMark.Document(Apple.DocC.parser.parse("@Button(/episodes) {\n  See **all**\n}\nAfter\n"))
        #expect(document.blocks.count == 2)
        let button = directive(document.blocks.first)
        #expect(button?.name == "Button")
        #expect(button?.arguments.map(\.value) == ["/episodes"])
        guard case .paragraph(let content) = button?.blocks.first else {
            Issue.record("the directive holds a paragraph")
            return
        }
        #expect(content.plainText == "See all")
    }

    @Test
    func `a closing brace closes the innermost directive`() {
        let document = CommonMark.Document(Apple.DocC.parser.parse("@Outer {\n@Inner {\nText\n}\nMore\n}\n"))
        let outer = directive(document.blocks.first)
        #expect(outer?.blocks.count == 2)
        #expect(directive(outer?.blocks.first)?.name == "Inner")
    }

    @Test
    func `arguments may continue over several lines`() {
        let document = CommonMark.Document(Apple.DocC.parser.parse("@Video(\n  source: \"a.mp4\",\n  poster: \"b.jpg\"\n)\n"))
        #expect(directive(document.blocks.first)?.arguments == [.init(name: "source", value: "a.mp4"), .init(name: "poster", value: "b.jpg")])
    }

    @Test
    func `a directive inside fenced code is code`() {
        let document = CommonMark.Document(Apple.DocC.parser.parse("```\n@T(0:00)\n}\n```\n"))
        guard case .code(let code) = document.blocks.first else {
            Issue.record("the fence holds code")
            return
        }
        #expect(code.text == "@T(0:00)\n}\n")
    }

    @Test
    func `an aside takes its kind from the text before the first colon`() {
        let quote = CommonMark.Document(CommonMark.Parser().parse("> Warning: Careful now\n"))
        guard case .quote(let blocks) = quote.blocks.first else {
            Issue.record("a block quote")
            return
        }
        let aside = Apple.DocC.Aside(quote: blocks)
        #expect(aside.kind.name == "Warning")
        guard case .paragraph(let content) = aside.blocks.first else {
            Issue.record("the aside keeps its paragraph")
            return
        }
        #expect(content.plainText == "Careful now")
    }

    @Test
    func `an aside without a colon is a note`() {
        let aside = Apple.DocC.Aside(quote: [.paragraph([.text("Plain")])])
        #expect(aside.kind == .note)
        #expect(Apple.DocC.Aside.Kind(name: "SeeAlso").displayName == "See Also")
    }

    @Test
    func `a block quote inside a list item is read as an aside`() {
        let document = CommonMark.Document(CommonMark.Parser().parse("> Tip: Top\n\n- > Note: Nested\n"))
        let blocks = Apple.DocC.Aside.read(document.blocks)
        guard case .extension(let top as Apple.DocC.Aside) = blocks.first else {
            Issue.record("the quote is an aside")
            return
        }
        #expect(top.kind.name == "Tip")
        guard case .list(let list) = blocks.last,
            case .extension(let nested as Apple.DocC.Aside) = list.items.first?.blocks.first
        else {
            Issue.record("the quote in the list item is an aside")
            return
        }
        #expect(nested.kind == .note)
    }

    @Test
    func `a directive has a range and gives those of its blocks`() throws {
        let source = "a\n@Outer(x) {\n  *b*\n  @Inner\n}\nc\n"
        let document = Apple.DocC.parser.located(source)
        #expect(document.extents.map { $0.text(in: source) } == ["a", "a", "@Outer(x) {\n  *b*\n  @Inner\n}", "c", "c"])
        #expect(document.extents[2].children.map { $0.text(in: source) } == ["*b*", "@Inner"])
        #expect(document.extents[2].children[0].children.map { $0.text(in: source) } == ["*b*"])
    }

    @Test
    func `an aside gives the ranges of the blocks after its kind`() throws {
        let source = "> Tip: &amp; *b*\n\n- > Plain\n\n- > Note:\n"
        let blocks = Apple.DocC.parser.located(source).located
        let asides = Apple.DocC.Aside.read(blocks, in: source)
        #expect(asides.value == Apple.DocC.Aside.read(blocks.value))
        let tip = try #require(asides.extents.first)
        #expect(tip.text(in: source) == "> Tip: &amp; *b*")
        #expect(tip.children.map { $0.text(in: source) } == ["Tip: &amp; *b*"])
        #expect(tip.children[0].children.map { $0.text(in: source) } == ["&amp; ", "*b*"])
        let items = try #require(asides.extents.last).children
        #expect(items[0].children[0].children[0].children.map { $0.text(in: source) } == ["Plain"])
        #expect(items[1].children[0].children[0].children.map { $0.text(in: source) } == [""])
    }
}

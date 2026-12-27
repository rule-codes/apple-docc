import ASCII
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

    @Test
    func `an empty line opens no directive`() {
        let empty: [Byte] = []
        let line = CommonMark.Extension.Line(empty.span)
        let match = Apple.DocC.Directive.Start().open(line, after: line, in: .document)
        #expect(match == nil)
    }

    @Test
    func `an item without a range is still read as an aside`() throws {
        let source = "- > Tip: a\n- > Note: b\n"
        var blocks = Apple.DocC.parser.located(source).located
        let first = try #require(blocks.extents.first?.children.first)
        blocks.extents[0].children = [first]
        let asides = Apple.DocC.Aside.read(blocks, in: source)
        #expect(asides.value == Apple.DocC.Aside.read(blocks.value))
        let items = try #require(asides.extents.first).children
        #expect(items.count == 1)
        #expect(items[0].children[0].children[0].children.map { $0.text(in: source) } == ["a"])
    }

    @Test
    func `a range outside the text stays as it is given`() {
        let blocks = Apple.DocC.parser.located("> Tip: a\n").located
        #expect(Apple.DocC.Aside.read(blocks, in: "> Tip:").extents == blocks.extents)
    }

    @Test(arguments: [
        ("SeeAlso", "See Also"), ("NonMutatingVariant", "Non-Mutating Variant"), ("MutatingVariant", "Mutating Variant"),
        ("ToDo", "To Do"), ("Warning", "Warning"),
    ])
    func `a kind of several words is shown with spaces`(_ name: String, _ shown: String) {
        #expect(Apple.DocC.Aside.Kind(name: name).displayName == shown)
    }

    @Test
    func `a block that is no quote stays as it is`() {
        let blocks = Apple.DocC.parser.located("# Title\n\nText: more\n").located
        #expect(Apple.DocC.Aside.read(blocks, in: "# Title\n\nText: more\n") == blocks)
    }

    @Test
    func `an aside drops the spaces and tabs after its colon and no others`() {
        let aside = Apple.DocC.Aside(quote: [.paragraph([.text("Tip: \t a b ")]), .thematicBreak])
        #expect(aside == Apple.DocC.Aside(kind: .init(name: "Tip"), blocks: [.paragraph([.text("a b ")]), .thematicBreak]))
    }

    @Test
    func `a line with an at sign and no name is text`() {
        for source in ["@\n", "@ T\n", "@(x)\n", "@{\n", "a@b\n"] {
            #expect(directive(CommonMark.Document(Apple.DocC.parser.parse(source)).blocks.first) == nil)
        }
    }

    @Test
    func `a directive opens in the document and in a directive, not in a quote or a list`() {
        let blocks = CommonMark.Document(Apple.DocC.parser.parse("> @T(a)\n\n- @T(b)\n")).blocks
        #expect(blocks.first == .quote([.paragraph([.text("@T(a)")])]))
        #expect(blocks.last == .list(.init(kind: .bullet, isTight: true, items: [.init(blocks: [.paragraph([.text("@T(b)")])])])))
    }

    @Test(arguments: ["(", ")", ",", ":", "{", " ", "\t"])
    func `the name of a directive ends at a delimiter`(_ end: String) {
        #expect(directive(CommonMark.Document(Apple.DocC.parser.parse("@Row\(end)x\n")).blocks.first)?.name == "Row")
    }

    @Test
    func `spaces may stand before the parenthesis and the brace`() {
        let row = directive(CommonMark.Document(Apple.DocC.parser.parse("@Row \t(a) \t{\nText\n}\n")).blocks.first)
        #expect(row?.arguments == [.init(value: "a")])
        #expect(row?.blocks == [.paragraph([.text("Text")])])
        #expect(directive(CommonMark.Document(Apple.DocC.parser.parse("@Row x {\nText\n")).blocks.first)?.blocks.isEmpty == true)
    }

    @Test(arguments: ["> a \\* &amp; b\n", "> &amp;\n", "> a  \n", "> a\n> b\n", "> \\\n", "> \u{E9}\n"])
    func `an aside without a colon keeps the ranges of its quote`(_ source: String) {
        let blocks = Apple.DocC.parser.located(source).located
        #expect(Apple.DocC.Aside.read(blocks, in: source).extents == blocks.extents)
    }
}

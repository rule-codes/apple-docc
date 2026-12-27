import ASCII
import Apple
import Apple_DocC
import CommonMark
import Testing
import Text

@Suite
struct `Apple.DocC.Directive.Argument Tests` {
    struct Missing: Swift.Error {}

    func directive(_ source: String) throws -> Apple.DocC.Directive {
        let document = CommonMark.Document(Apple.DocC.parser.parse(source))
        guard case .extension(let node as Apple.DocC.Directive) = document.blocks.first else { throw Missing() }
        return node
    }

    func located(_ source: String) throws -> Apple.DocC.Directive {
        guard case .extension(let node as Apple.DocC.Directive) = Apple.DocC.parser.located(source).located.value.first else {
            throw Missing()
        }
        return node
    }

    func text(_ range: Text.Range, in source: String) -> String {
        CommonMark.Extent(range).text(in: source)
    }

    @Test
    func `an argument has a name and a value, or only a value`() throws {
        let image = try directive("@Image(source: \"slothy-hero.png\", alt: \"An illustration of a sleeping sloth.\")\n")
        #expect(
            image.arguments == [
                .init(name: "source", value: "slothy-hero.png"),
                .init(name: "alt", value: "An illustration of a sleeping sloth."),
            ]
        )
        #expect(try directive("@Snippet(\"Package/Snippets/Example\")\n").arguments == [.init(value: "Package/Snippets/Example")])
        #expect(try directive("@Redirected(from: \"old\")\n").arguments == [.init(name: "from", value: "old")])
        #expect(image.errors.isEmpty)
    }

    @Test
    func `a quoted value resolves its escapes and an unquoted value needs no quotes`() throws {
        let image = try directive("@Image(source: sloth.png, alt: \"A \\\"sleepy\\\" sloth, (resting) \\\\ \\n\")\n")
        #expect(image.arguments.map(\.value) == ["sloth.png", "A \"sleepy\" sloth, (resting) \\ \\n"])
        #expect(image.errors.isEmpty)
        let available = try directive("@Available(iOS, introduced: \"15.0\")\n")
        #expect(available.arguments == [.init(value: "iOS"), .init(name: "introduced", value: "15.0")])
        let action = try directive("@CallToAction(url: https://example.com/a, purpose: link)\n")
        #expect(action.arguments.map(\.value) == ["https://example.com/a", "link"])
        #expect(try directive("@Small( Copyright 2024 )\n").arguments == [.init(value: "Copyright 2024")])
    }

    @Test
    func `arguments go on over several lines up to the parenthesis`() throws {
        let video = try directive(
            "@Video(\n    poster: \"poster.png\",\n\n    source:\n    \"video.mov\",\n    alt: \"A sloth\"\n) {\n    Caption\n}\n"
        )
        #expect(video.arguments.map(\.name) == ["poster", "source", "alt"])
        #expect(video.arguments.map(\.value) == ["poster.png", "video.mov", "A sloth"])
        #expect(video.blocks.count == 1)
        #expect(video.errors.isEmpty)
    }

    @Test
    func `an argument gives the ranges of itself, its name and its value`() throws {
        let source = "@Image(source: \"a.png\",\n  alt: b c )\n"
        let image = try located(source)
        let extents = try image.arguments.map { try #require($0.extent) }
        #expect(extents.map { text($0.range, in: source) } == ["source: \"a.png\"", "alt: b c"])
        #expect(extents.compactMap(\.name).map { text($0, in: source) } == ["source", "alt"])
        #expect(extents.map { text($0.value, in: source) } == ["\"a.png\"", "b c"])
        #expect(try directive(source) == image)
        #expect(try directive(source).arguments.allSatisfy { $0.extent == nil })
    }

    @Test
    func `an argument without a name has the range of its value`() throws {
        let source = "@T(0:00, \"b c\")\n"
        let extents = try located(source).arguments.map { try #require($0.extent) }
        #expect(extents.map { text($0.range, in: source) } == ["0:00", "\"b c\""])
        #expect(extents.allSatisfy { $0.name == nil && $0.value == $0.range })
    }

    @Test
    func `a directive inside directives gives the ranges in the whole source`() throws {
        let source = "@Row {\n    @Column {\n        @Image(source: \"a.png\",\n            alt: b)\n    }\n}\n"
        let row = try located(source)
        guard case .extension(let column as Apple.DocC.Directive) = row.blocks.first,
            case .extension(let image as Apple.DocC.Directive) = column.blocks.first
        else {
            Issue.record("an image in a column in a row")
            return
        }
        #expect(image.arguments.compactMap(\.extent).map { text($0.value, in: source) } == ["\"a.png\"", "b"])
    }

    @Test
    func `values that are equal hash alike, whatever their ranges`() throws {
        let source = "@Image(source: a.png, alt: \"b\")\n"
        let arguments = try located(source).arguments
        #expect(Set(arguments) == Set(try directive(source).arguments))

        let wrong = "@Image(source: a.png alt: , source: b.png)\n"
        let errors = try located(wrong).errors
        #expect(Set(errors) == [.missingComma(nil), .missingValue(nil), .repeatedName("source", nil)])
        #expect(Set(try directive("@Image(alt: \"b)\n").errors) == [.unterminatedQuote(nil)])
    }

    @Test
    func `a wrong list gives errors with their ranges and keeps the block`() throws {
        let source = "@Image(source: \"a.png\" alt: , source: b.png) {\n  Text\n}\n"
        let image = try located(source)
        #expect(image.errors == [.missingComma(nil), .missingValue(nil), .repeatedName("source", nil)])
        #expect(image.errors.compactMap(\.range).map { text($0, in: source) } == ["a", "alt", "source"])
        #expect(image.arguments.map(\.value) == ["a.png", "b.png"])
        #expect(image.blocks.count == 1)

        #expect(try directive("@Image(source: a.png alt: \"b\")\n").errors == [.missingComma(nil)])
        #expect(try directive("@Image(source: a.png,)\n").errors == [.missingValue(nil)])
        #expect(try directive("@Image(, source: a.png)\n").errors == [.missingValue(nil)])
        #expect(try directive("@Image(source:\n alt: \"b\")\n").errors == [.missingValue(nil)])
        #expect(try directive("@Image(source:\n").errors == [.missingValue(nil)])
        #expect(try directive("@Image(alt: \"b)\n)\n").errors == [.unterminatedQuote(nil)])
    }

    @Test
    func `a value on a line that stands before its name has no range`() throws {
        let start = Apple.DocC.Directive.Start()
        let first = [Byte](utf8: "@Image(source:")
        let second = [Byte](utf8: "a.png)")
        let line = CommonMark.Extension.Line(first.span, at: 100)
        guard var state = start.open(line, after: line, in: .document)?.state else { throw Missing() }
        let content = start.read(CommonMark.Extension.Line(second.span, at: 0), into: &state)
        #expect(content == .none)
        let block = start.finish(state, blocks: CommonMark.Located([]), inlines: { _ in CommonMark.Located([]) })
        guard case .extension(let image as Apple.DocC.Directive) = block.value else { throw Missing() }
        #expect(image.arguments == [.init(name: "source", value: "a.png")])
        #expect(image.arguments.map(\.extent) == [nil])
    }

    @Test
    func `a name holds letters, underlines and, after its first character, digits`() throws {
        #expect(try directive("@A(_x1: b)\n").arguments == [.init(name: "_x1", value: "b")])
        #expect(try directive("@A(1x: b)\n").arguments == [.init(value: "1x: b")])
        #expect(try directive("@A(\u{E9}: b)\n").arguments == [.init(value: "\u{E9}: b")])
        #expect(try directive("@A(x : b)\n").arguments == [.init(name: "x", value: "b")])
        #expect(try directive("@A(x:/b)\n").arguments == [.init(name: "x", value: "/b")])
        #expect(try directive("@A(x:/)\n").arguments == [.init(name: "x", value: "/")])
        #expect(try directive("@A(x://b)\n").arguments == [.init(value: "x://b")])
        #expect(try directive("@A(x:b/c)\n").arguments == [.init(name: "x", value: "b/c")])
        #expect(try directive("@A(: b)\n").arguments == [.init(value: ": b")])
    }

    @Test
    func `an unquoted value ends before the next argument only`() throws {
        let quoted = try directive("@A(b \"c\")\n")
        #expect(quoted.arguments == [.init(value: "b"), .init(value: "c")])
        #expect(quoted.errors == [.missingComma(nil)])
        let named = try directive("@A(x: a y:\"b\")\n")
        #expect(named.arguments == [.init(name: "x", value: "a"), .init(name: "y", value: "b")])
        #expect(named.errors == [.missingComma(nil)])
        #expect(try directive("@A(x: a y:b)\n").arguments == [.init(name: "x", value: "a y:b")])
        #expect(try directive("@A(x: y:b)\n").arguments == [.init(name: "x", value: "y:b")])
        #expect(try directive("@A(x: a y:\n b)\n").arguments == [.init(name: "x", value: "a"), .init(name: "y", value: "b")])
    }

    @Test
    func `a name without a value is an error at its name`() throws {
        for source in ["@A(x:)\n", "@A(x:, y: b)\n", "@A(x: y: b)\n", "@A(x:\n"] {
            let node = try located(source)
            #expect(node.errors == [.missingValue(nil)])
            #expect(node.errors.compactMap(\.range).map { text($0, in: source) } == ["x"])
        }
        let trailing = "@A(b, )\n"
        #expect(try located(trailing).errors.compactMap(\.range).map { text($0, in: trailing) } == [")"])
        let leading = "@A(, b)\n"
        #expect(try located(leading).errors.compactMap(\.range).map { text($0, in: leading) } == [","])
        #expect(try directive("@A()\n").errors.isEmpty)
        #expect(try directive("@A(\n").errors.isEmpty)
    }

    @Test
    func `a backslash escapes punctuation and stays before anything else`() throws {
        #expect(try directive("@A(a\\,b\\c\\)\n").arguments == [.init(value: "a,b\\c)")])
        #expect(try directive("@A(\"a\\\"\n").arguments == [.init(value: "a\"")])
        #expect(try directive("@A(a\\\n").arguments == [.init(value: "a\\")])
    }

    @Test
    func `an unterminated quote is an error over the rest of its line`() throws {
        let source = "@A(x: \"b c \n)\n"
        let node = try located(source)
        #expect(node.arguments == [.init(name: "x", value: "b c ")])
        #expect(node.errors.compactMap(\.range).map { text($0, in: source) } == ["\"b c "])
    }

    @Test
    func `errors of different kinds or names differ`() {
        let errors: [Apple.DocC.Directive.Argument.Error] = [
            .missingComma(nil), .missingValue(nil), .unterminatedQuote(nil), .repeatedName("a", nil), .repeatedName("b", nil),
        ]
        #expect(Set(errors).count == 5)
        #expect(Set(errors.map(\.hashValue)).count == 5)
        #expect(Set([Apple.DocC.Directive.Argument(value: "a"), .init(name: "a", value: "a"), .init(value: "b")]).count == 3)
    }
}

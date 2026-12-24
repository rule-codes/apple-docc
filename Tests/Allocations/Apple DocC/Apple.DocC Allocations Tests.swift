#if (os(macOS) || os(Linux)) && !DEBUG
    import ASCII
    import Apple
    import Apple_DocC
    import Benchmark
    import CommonMark
    import Testing

    extension Allocations {
        // CEILING: The directive keeps its name, its arguments and its blocks, each in its own storage.
        @Test
        func `Apple.DocC.Directive.init(name:arguments:errors:blocks:) keeps its parts`() {
            Self.record("Apple.DocC.Directive.init(name:arguments:errors:blocks:)", expected: 0) {
                Benchmark.consume(Apple.DocC.Directive(name: "T", arguments: [], blocks: []))
            }
        }

        @Test
        func `Apple.DocC.Aside.init(kind:blocks:) keeps its parts`() {
            Self.record("Apple.DocC.Aside.init(kind:blocks:)", expected: 0) {
                Benchmark.consume(Apple.DocC.Aside(kind: .note, blocks: []))
            }
        }

        // CEILING: A quote that names its kind builds the text after the colon as a new string.
        @Test
        func `Apple.DocC.Aside.init(quote:) reads the kind`() {
            let blocks: [CommonMark.Block] = [.paragraph([.text("Note: Careful")])]
            Self.record("Apple.DocC.Aside.init(quote:)", expected: 4) {
                Benchmark.consume(Apple.DocC.Aside(quote: blocks))
            }
        }

        // CEILING: Reading builds the result array and one aside for each quote.
        @Test
        func `Apple.DocC.Aside.read(_:) turns quotes into asides`() {
            let blocks: [CommonMark.Block] = [.quote([.paragraph([.text("Note: Careful")])])]
            Self.record("Apple.DocC.Aside.read(_:)", expected: 6) {
                Benchmark.consume(Apple.DocC.Aside.read(blocks))
            }
        }

        // CEILING: The parser builds its nodes, the directive's open state and the directive.
        @Test
        func `Apple.DocC.Directive.Start.open(_:after:in:) opens a directive`() {
            let parser = Apple.DocC.parser
            Self.record("Apple.DocC.Directive.Start.open(_:after:in:)", expected: 7) {
                Benchmark.consume(parser.parse("@T(0:00)\n"))
            }
        }

        static let line = [Byte](utf8: ")")
        static let state = Apple.DocC.Directive.Start()
            .open(CommonMark.Extension.Line([Byte](utf8: "@T(").span), after: CommonMark.Extension.Line([Byte]().span), in: .document)!.state

        @Test
        func `Apple.DocC.Directive.Start.read(_:into:) makes no allocation at the end of the arguments`() {
            Self.record("Apple.DocC.Directive.Start.read(_:into:)", expected: 0) {
                var state = Self.state
                Benchmark.consume(Apple.DocC.Directive.Start().read(CommonMark.Extension.Line(Self.line.span), into: &state))
            }
        }

        // CEILING: The block and the directive in it, which is larger than an existential, each have their own storage.
        @Test
        func `Apple.DocC.Directive.Start.finish(_:blocks:inlines:) gives the directive`() {
            Self.record("Apple.DocC.Directive.Start.finish(_:blocks:inlines:)", expected: 2) {
                Benchmark.consume(Apple.DocC.Directive.Start().finish(Self.state, blocks: CommonMark.Located([]), inlines: { _ in CommonMark.Located([]) }))
            }
        }

        // CEILING: Reading builds the result array.
        @Test
        func `Apple.DocC.Aside.read(_:in:parser:) builds the result`() {
            let blocks = CommonMark.Located<[CommonMark.Block]>([.thematicBreak])
            Self.record("Apple.DocC.Aside.read(_:in:parser:)", expected: 1) {
                Benchmark.consume(Apple.DocC.Aside.read(blocks, in: "***"))
            }
        }
    }
#endif

#if (os(macOS) || os(Linux)) && !DEBUG
    import Apple
    import Apple_DocC
    import Benchmark
    import CommonMark
    import Testing

    extension Allocations {
        // CEILING: The directive keeps its name, its arguments and its blocks, each in its own storage.
        @Test
        func `Apple.DocC.Directive.init(name:arguments:blocks:) keeps its parts`() {
            Self.record("Apple.DocC.Directive.init(name:arguments:blocks:)", expected: 0) {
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

        // CEILING: The parser builds its lines, containers and the directive's open state.
        @Test
        func `Apple.DocC.Directive.Start.start(_:in:) opens a directive`() {
            let parser = Apple.DocC.parser
            Self.record("Apple.DocC.Directive.Start.start(_:in:)", expected: 9) {
                Benchmark.consume(parser.parse("@T(0:00)\n"))
            }
        }
    }
#endif

import ASCII
public import Apple
public import CommonMark

extension Apple.DocC.Directive {
    public struct Start: CommonMark.Parser.Start {
        public init() {}

        public func start(
            _ line: inout CommonMark.Parser.Line,
            in container: CommonMark.Parser.Container
        ) -> CommonMark.Parser.Opening? {
            guard !line.isIndented, Self.admits(container) else { return nil }
            let bytes = line.bytes
            var index = line.nextNonspace
            guard index < bytes.count, bytes[index] == .ascii.commercialAt else { return nil }
            index += 1
            let nameStart = index
            while index < bytes.count, !Self.endsName(bytes[index]) { index += 1 }
            guard index > nameStart else { return nil }
            var open = Open(name: String(decoding: bytes[nameStart..<index], as: UTF8.self))
            open.read(bytes, from: index, opening: true)
            line.advanceToEnd()
            return CommonMark.Parser.Opening(block: open)
        }

        static func admits(_ container: CommonMark.Parser.Container) -> Bool {
            switch container.kind {
            case .document:
                return true

            case .extension:
                return (container.block as? Open)?.state == .contents

            case .paragraph:
                if container.parent == .document { return true }
                return (container.parentBlock as? Open)?.state == .contents

            default:
                return false
            }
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
}

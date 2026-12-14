public import Apple
public import CommonMark

extension Apple.DocC {
    public struct Directive: CommonMark.Block.Extension {
        public var name: String
        public var arguments: [String]
        public var blocks: [CommonMark.Block]

        public init(name: String, arguments: [String], blocks: [CommonMark.Block]) {
            self.name = name
            self.arguments = arguments
            self.blocks = blocks
        }
    }
}

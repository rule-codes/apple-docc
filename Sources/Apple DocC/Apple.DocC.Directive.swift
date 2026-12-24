public import Apple
public import CommonMark

extension Apple.DocC {
    public struct Directive: CommonMark.Block.Extension {
        public var name: String
        public var arguments: [Argument]
        public var errors: [Argument.Error]
        public var blocks: [CommonMark.Block]

        public init(name: String, arguments: [Argument], errors: [Argument.Error] = [], blocks: [CommonMark.Block]) {
            self.name = name
            self.arguments = arguments
            self.errors = errors
            self.blocks = blocks
        }
    }
}

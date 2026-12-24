public import Apple
public import Text

extension Apple.DocC.Directive.Argument {
    public struct Extent: Sendable, Hashable {
        public var range: Text.Range
        public var name: Text.Range?
        public var value: Text.Range

        public init(range: Text.Range, name: Text.Range? = nil, value: Text.Range) {
            self.range = range
            self.name = name
            self.value = value
        }
    }
}

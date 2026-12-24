public import Apple

extension Apple.DocC.Directive {
    public struct Argument: Sendable {
        public var name: String?
        public var value: String
        public var extent: Extent?

        public init(name: String? = nil, value: String, extent: Extent? = nil) {
            self.name = name
            self.value = value
            self.extent = extent
        }
    }
}

extension Apple.DocC.Directive.Argument: Swift.Hashable {
    public static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.name == rhs.name && lhs.value == rhs.value
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(name)
        hasher.combine(value)
    }
}

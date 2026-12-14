public import Apple

extension Apple.DocC.Aside {
    public struct Kind: Sendable, Hashable {
        public var name: String

        public init(name: String) {
            self.name = name
        }
    }
}

extension Apple.DocC.Aside.Kind {
    public static let note = Self(name: "Note")

    public var displayName: String {
        switch name {
        case "SeeAlso": "See Also"
        case "NonMutatingVariant": "Non-Mutating Variant"
        case "MutatingVariant": "Mutating Variant"
        case "ToDo": "To Do"
        default: name
        }
    }
}

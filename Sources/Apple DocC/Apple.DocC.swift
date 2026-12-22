public import Apple
public import CommonMark

extension Apple {
    public enum DocC {}
}

extension Apple.DocC {
    public static let starts: [any CommonMark.Extension.Start] = [Directive.Start()]

    public static var parser: CommonMark.Parser {
        var parser = CommonMark.Parser()
        parser.starts = starts
        return parser
    }
}

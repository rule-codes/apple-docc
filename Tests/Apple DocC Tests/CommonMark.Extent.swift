import CommonMark
import Text

extension CommonMark.Extent {
    func text(in source: String) -> String {
        let start = Int(bitPattern: range.start)
        let end = Int(bitPattern: range.end)
        return String(decoding: Array(source.utf8)[start..<end], as: UTF8.self)
    }
}

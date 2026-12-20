import ASCII
import Apple
import Cardinal
import CommonMark

extension Apple.DocC.Directive.Open {
    enum State: Equatable {
        case name
        case arguments
        case contents
        case done
    }
}

# apple-docc

Use this package when you read Markdown with the syntax that Apple's DocC adds to CommonMark: block directives such as `@Video(source: "a.mp4")` or `@Button(/path) { … }`, and asides such as `> Note: …`. Parse with `Apple.DocC.parser`, or add `Apple.DocC.starts` to the starts of a `CommonMark.Parser` beside other extensions; a directive is the block extension `Apple.DocC.Directive`. Read a block quote as an aside with `Apple.DocC.Aside(quote:)`.

## Laws

- A directive starts on a line whose first character after at most three spaces of indentation is `@`, followed by a name that runs up to `(`, `)`, `,`, `:`, `{`, a space or a tab. It starts only in the document or in the contents of another directive, and it interrupts a paragraph there. Inside a code block it is code.
- The text between `(` and the first `)` outside double quotes is the directive's arguments, one string for each line it spans, without the line's leading spaces and tabs. A backslash escapes the character after it.
- A directive whose `)` (or name, when it has no arguments) is followed by `{` holds the blocks of the lines that follow, up to the line whose first character after indentation is `}`. That line closes the innermost such directive and every block inside it. The indentation of its first content line is removed from each content line. Any other directive holds no blocks and ends with its line.
- An aside's kind is the text before the first colon of the first text of its first paragraph, and its blocks are the quote's blocks with that text and the spaces and tabs after the colon removed. A quote without that colon is a `note` aside with all its blocks. The display names of `SeeAlso`, `NonMutatingVariant`, `MutatingVariant` and `ToDo` are `See Also`, `Non-Mutating Variant`, `Mutating Variant` and `To Do`; any other kind displays its name.

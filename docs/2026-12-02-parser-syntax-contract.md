# Pkl syntax contract for Sublime Text

## Target and implementation handoff

Implement the scope behavior in `syntaxes/Pkl.sublime-syntax` for the Pkl 0.33.1 parser and Sublime Text build 4214. Preserve the package resource `Packages/Pkl/Pkl.sublime-syntax`, syntax `version: 2`, base scope `source.pkl`, and associations for `.pkl` and `.pcf`. The input grammar is checkout `48aed14` plus the existing local changes. Its SHA-256 is `8dd8b264d9958812e72de72d75f18b12f789eb71072f672236691318f29ad780`.

The fixtures are the acceptance contract. Keep their inputs and assertions while implementing the grammar. If an expectation needs revision, identify the fixture, its parser evidence and the replacement selector before changing that contract. Use contexts and lexical boundaries to fix each family and rerun its checks before moving to the next family.

1. Resolve lexer precedence, number/operator boundaries, identifiers and string transitions.
2. Separate module directives from expressions and build contexts for class, method, parameter and type roles.
3. Distinguish generic arguments from comparisons and object entries from subscripts. Then verify nested expressions and object bodies.
4. Verify syntax recovery and the exhaustive symbol fixture. Run all fixtures and the separate Regex Compatibility check against the final package.

## Reference parser and scope policy

The pinned upstream release is **Pkl 0.33.1** at `98b6f96b697292a9aadfb7632e1892efa838a12b`. The Java lexer and parser supply lexical categories, parser roles and valid alternatives. Test code was written as small witnesses to those branches. Additional examples were checked against the upstream language fixtures, including `syntax/shebang.pkl`, `basic/comments.pkl`, `basic/importGlob.pkl`, and the predicate and spread examples in `generators/`. [Release](https://github.com/apple/pkl/releases/tag/0.33.1) · [Lexer.java][lexer] · [ParserImpl.java][parser] · [Upstream language fixtures][fixtures]

The published `org.pkl-lang:pkl-parser:0.33.1` JAR was executed against every individual case with `new Parser().parseModule(source)`. The oracle accepted 41 cases and rejected the four deliberately malformed recovery cases. It also accepted all eleven valid combined fixtures, rejected the four recovery fixtures, and confirmed AST roles for alias, generic, comparison, subscript and object-entry witnesses. The parser was fed source reconstructed from each labeled case. The reconstruction drops the test header and all `^`, `<-` and `@` directives, including those inside multiline strings. L09 uses a plain `#!/usr/bin/env pkl` first line in the oracle. The artifact SHA-256 was `b66ad0da2a35f0a859e327e773fe3b4a1b0983cfc281c7f6ab91abc903c1ced1`. Runtime evaluation, module loading and type checking are outside this parser check. The native fixture suite runs in Sublime without Java. [Published parser JAR][jar]

Sublime selectors are chosen separately from parser roles. This contract uses declarations under `entity.name.*`, calls under `meta.function-call variable.function` or `support.function`, inherited types under `entity.other.inherited-class`, Pkl user-defined type uses and generic parameters under `storage.type`, and known built-in types under `support.type` where those leaves are asserted. The Pkl choice of `storage.type` keeps ordinary type uses outside the default definition index. General identifiers use `variable.other` and property names use `variable.other.member`. Parameter declarations use `variable.parameter`. Annotation names use `variable.annotation`. Scoped declaration and use names must remain distinct even when their spelling is identical. [Sublime scope naming][scope] · [Sublime indexing][indexing]

Maintain the documented families in the fixtures. Structural selectors describe regions and token selectors describe their contents. Use the existing Pkl families where the fixtures pin them, including string interpolation, type constraints, class delimiters, entry context and import keywords. Scope ordinary type uses and constructor type names without producing definition symbols. Keep exact package preferences so existing navigation behavior remains verifiable.

The symbol fixture checks both buffer and project-index definitions on four genuine declarations. It expects an inherited-class reference and a genuine function-call reference, and checks that ordinary type mentions and construction types produce no symbol entries with the shipped default preferences. Its symbol assertions are exhaustive, so any additional definition or reference is reported. [Sublime native symbol assertions][tests]

## Known failures captured

| Previously reproduced failure | Contract case | Required behavior |
| --- | --- | --- |
| `import "pkl:math" as numbers` treats the alias as a cast type | D01, with T06 as the cast control | Scope the alias as a name and keep the cast type in type context. |
| `class SomeAnnotation extends Annotation {}` marks `Annotation` illegal | D02 | Give the valid superclass the inherited-class role. |
| `v = label == other` treats `label` as a property declaration | E01 | Give `v` the property-name leaf and both operands ordinary variable leaves. A `meta.property` region may enclose the expression. |
| `function identity<T>(argument: T): T = argument` loses generic delimiters and type parameters | D04 | Scope type parameters and preserve the function's parameter, return and body roles. |
| `values[identity(1 + 2)]` is read as an object entry | E04, with O02 as the object-entry control | Parse embedded call and arithmetic in subscript context and recover after the closing bracket. |
| Five-hash raw strings lose delimiter and interpolation tracking | S06 and S07 | Recognize matching raw markers and shorter near misses. S07 extends the witness to eight-hash multiline strings. |
| Type uses appear in the definition list and callable references are missing | Y01 | Distinguish true definitions, true references and ordinary type uses. |

## Changes to prior pilot assertions

The three original pilot fixture files remain in the suite with 104 assertions. The expressions fixture is byte-identical. The other two fixtures have 15 revised selectors. The constructor witness also renames its result property to `intValue`.

| Pilot token | Former selector family | Required selector family |
| --- | --- | --- |
| `extends StringBuilder`, `extends Parent$`, `extends Bird` | `entity.name.class` | `entity.other.inherited-class - entity.name.class` |
| `extends FileOutput` | `storage.type.class` | `entity.other.inherited-class - entity.name.class` |
| `new StringBuilder`, `new String١`, `new MixinFactory` | `entity.name.class` | `storage.type - entity.name.class` |
| `new Int {}` | `invalid.illegal` | `(support.type \| storage.type) - invalid - entity.name` |
| `@Deprecated` name | `entity.name.type` | `variable.annotation - entity.name.type` |
| `typealias` introducer | `keyword.declaration.class` | `keyword.declaration.type` |
| `ByName<T>` binder, nested `T`, both uses of `Port` in the method signature and `Bird` in the generic type arguments | `entity.name.type` | `storage.type - entity.name.type` |

Pkl parses `new Int {}` as a construction expression with a declared type. At evaluation time the resolver checks the enclosing module before looking up `Int` in the base module. The fixture therefore requires a type-use scope and leaves constructability to the evaluator. The other constructor and superclass cases still check identifier boundaries and declaration scopes. The original pilot passed its 104 assertions on this grammar before the role expectations were corrected. [Pkl type resolution](https://github.com/apple/pkl/blob/98b6f96b697292a9aadfb7632e1892efa838a12b/pkl-core/src/main/java/org/pkl/core/ast/type/ResolveSimpleDeclaredTypeNode.java)

## Acceptance and reproduction

Run the two [native runner commands](../scripts/README.md) against the same candidate grammar. The Linux command runs the fixture suite and the macOS command checks Regex Compatibility. The built-in Sublime commands below support inspection and reproduction.

Expose the repository's `syntaxes/` as `Packages/Pkl`. In Sublime open `Pkl.sublime-syntax`, select **Tools → Build System → Syntax Tests** and run **Build**. The shebang fixture's first line is itself the tested shebang. Its header names the same grammar as the other fixtures. Check that all 18 fixtures run and that their 409 explicit assertion markers pass. The 15 contract fixtures contain 305 markers and the three pilot files contain 104. Exhaustive symbol checking also reports any unasserted symbols. [Syntax Tests build][tests]

Run **Build With… → Regex Compatibility** on the same grammar. The existing grammar still reports two patterns using negative lookbehind, in the float and single-bar matching rules. The final grammar must load and compile successfully and report **zero incompatible regex patterns** with Sublime's native check. A green scope suite alone leaves this gate unfinished. Confirm this independent result on the actual grammar resource rather than inferring modern regex support from `version: 2` or another regex engine. [Sublime engine selection](https://forum.sublimetext.com/t/whats-sublimes-new-regex-engine/18944/3) · [Syntax version behavior](https://www.sublimetext.com/docs/syntax.html#compatibility)

The suite covers representative parser alternatives and their highlighter boundaries. Module resolution, evaluation, deep type inference, LSP behavior, editor file association testing, arbitrary raw-marker lengths beyond the exercised samples, and new index preferences for ordinary type mentions are outside the fixture contract. Preserve the language's accepted delimiter behavior to the extent supported by a modern-compatible implementation and document any remaining finite limits. The fixtures verify single-line raw depths 1, 2, 4 and 5 and multiline raw depth 8. Physical-newline continuation in string escapes is another unexercised lexer branch.

## Measured baseline

The official standalone Sublime runner for Linux build 4214 executed all 18 fixtures from the first snapshot with no grammar compile or fixture format errors. It reported 115 scope mismatches and 18 symbol diagnostics. Subsequent revisions corrected the `as` marker and buffer-definition assertions and extended coverage of scope boundaries, recovery and whitespace in calls and comparisons. The native Linux result for the current 409-marker suite is pending.

## Case manifest

Fixture names below have the prefix `syntax_test_pkl_contract_` and suffix `.pkl`. Case IDs also appear next to the witness in each file. The oracle column records parser acceptance. Recovery checks assert Sublime's behavior around invalid source, independently of the parser's error wording.

| Case | Fixture | Oracle | Parser or lexer production | Scope contract |
| --- | --- | --- | --- | --- |
| L01 | `lexical` | Accept | `lexNumber`, `parseExprAtom` | Decimal digits, grouping, and unary negation |
| L02 | `lexical` | Accept | `lexHexNumber`, `lexBinNumber`, `lexOctNumber` | Hexadecimal, binary, and octal branches |
| L03 | `lexical` | Accept | `lexDotNumber`, `lexNumber`, `lexExponent`, `parseExprRest` | Leading dot, fractional exponent, and exponent-only floats |
| L04 | `lexical` | Accept | `lexIdentifier`, `getKeywordOrIdentifier` | Boolean and null tokens are distinct from identifier prefixes |
| L05 | `lexical` | Accept | `isIdentifierStart`, `isIdentifierPart`, `lexIdentifier` | Identifier boundaries with Unicode combining and decimal characters |
| L06 | `lexical` | Accept | `lexQuotedIdentifier`, `parseIdentifier` | Quoted identifier containing spaces, punctuation, and a keyword |
| L07 | `lexical` | Accept | `lexSlash`, `lexBlockComment`, `parseDocComment` | Line, documentation and non-nesting block comments |
| L08 | `lexical` | Accept | `nextDefault`, `parseArgumentList`, `next` | Separator and terminator boundaries |
| L09 | `shebang` | Accept | `lexShebang`, `parseModule` | Initial shebang prefix and interpreter text, then recovery on the first property |
| S01 | `strings` | Accept | `lexEscape`, `lexUnicodeEscape`, `parseSingleLineStringLiteralExpr` | Ordinary string and supported short and Unicode escapes |
| S02 | `strings` | Accept | `lexEscape`, `parseSingleLineStringLiteralExpr`, `parseExprRest` | Nested call and bracket inside an interpolation |
| S03 | `strings` | Accept | `lexMultiString`, `parseMultiLineStringLiteralExpr`, `parseSingleLineStringLiteralExpr` | Triple quotes and nested strings inside an interpolation |
| S04 | `strings` | Accept | `lexStringStartPounds`, `lexString`, `lexEscape` | Raw n=1, closer with too few hashes, and inactive escape and interpolation |
| S05 | `strings` | Accept | `lexStringStartPounds`, `lexString`, `lexEscape` | Raw n=2 and n=4 controls |
| S06 | `raw_strings` | Accept | `lexStringStartPounds`, `lexString`, `lexEscape` | Raw n=5 with n=4 near misses and exact close |
| S07 | `raw_multiline` | Accept | `lexStringStartPounds`, `lexMultiString`, `lexEscape` | Raw multiline n=8 with same-line interpolation and exact line close |
| D01 | `declarations` | Accept | `parseModuleDecl`, `parseQualifiedIdentifier`, `parseImportDecl` | Qualified module declaration and import alias |
| D02 | `declarations` | Accept | `parseAnnotation`, `parseClass`, `parseType` | Annotation access, body, and class extending Annotation |
| D03 | `declarations` | Accept | `parseClass`, `parseTypeParameterList`, `parseClassProperty` | Class type parameters with variance, declared properties, and body exit |
| D04 | `declarations` | Accept | `parseClassMethod`, `parseTypeParameterList`, `parseParameterList`, `parseTypeAnnotation` | Class method parameters and generic method declaration |
| D05 | `declarations` | Accept | `parseClassProperty`, `parseBodyList` | Class property amendment body and consecutive declarations |
| D06 | `amends` | Accept | `parseExtendsAmendsDecl` | Standalone amends directive and following property |
| T01 | `types` | Accept | `parseTypeAlias`, `parseTypeArgumentList`, `parseTypeEnd` | Typealias parameter, nested user generics, and nullable suffix |
| T02 | `types` | Accept | `parseType`, `parseTypeAtom` | Union string literals and preferred member |
| T03 | `types` | Accept | `parseTypeAtom`, `parseTypeEnd` | Parenthesized nullable type and a type constraint with a nested call |
| T04 | `types` | Accept | `parseTypeAtom` | Function type with nested function type and a zero-argument control |
| T05 | `types` | Accept | `parseTypeAtom` | Dedicated unknown, nothing, module and this type atoms |
| T06 | `types` | Accept | `parseExpr`, `parseType`, `parseQualifiedIdentifier` | Qualified cast and a type test with non-identifier left side |
| E01 | `expressions` | Accept | `parseClassProperty`, `parseExpr` | Property declaration, comparison operands, assignment, comparison and logical operators |
| E02 | `expressions` | Accept | `parseExpr`, `parseExprAtom`, `parseExprRest` | Arithmetic, pipe, null propagation, and null assertion |
| E03 | `expressions` | Accept | `tryParseTypeArgumentList`, `parseExpr`, `parseExprRest` | Generic calls and comparisons with and without spaces around the angle brackets. The call scope includes its argument and closing parenthesis and ends before the following operator. |
| E04 | `expressions` | Accept | `parseExprRest`, `parseArgumentList` | Subscript parses an expression and exits before member access |
| E05 | `expressions` | Accept | `parseFunctionLiteralOrParenthesized`, `parseFunctionLiteral` | Lambda parameter list versus parenthesized expression |
| E06 | `expressions` | Accept | `parseExprAtom`, `parseParameter` | Conditional, let binding, throw and trace expressions |
| E07 | `expressions` | Accept | `parseImportDecl`, `parseExprAtom` | Import and read expression variants |
| E08 | `expressions` | Accept | `parseExprAtom`, `parseExprRest` | Implicit receiver and super subscript versus ordinary member |
| O01 | `objects` | Accept | `parseExprAtom`, `parseExprRest`, `parseObjectProperty` | Typed and inferred new and parenthesized expression amendment |
| O02 | `objects` | Accept | `parseObjectEntry`, `parseExpr`, `parseBodyList` | Object entries with expression key and entry-body amendment |
| O03 | `objects` | Accept | `parseMemberPredicate`, `parseForGenerator`, `parseWhenGenerator`, `parseObjectSpread` | Predicate, for and when generators and nullable spread |
| O04 | `objects` | Accept | `parseObjectBody`, `parseObjectElement`, `parseObjectProperty` | Object element and parameter versus typed object property |
| Y01 | `symbols` | Accept | `parseClass`, `parseTypeAlias`, `parseClassMethod`, `parseExprAtom` | Exhaustive definitions and references on same spelling |
| R01 | `recovery_string` | Reject | `parseSingleLineStringLiteralExpr` | Unclosed single-line string ends before a following property |
| R02 | `recovery_escape` | Reject | `lexEscape` | Invalid escape is bounded and the string closes normally |
| R03 | `recovery_brackets` | Reject | `parseModuleMember` | Stray bracket is localized before a new property |
| R04 | `recovery_generic` | Reject | `tryParseTypeArgumentList`, `parseModuleMember` | Incomplete generic call stays outside later declaration |

[lexer]: https://github.com/apple/pkl/blob/98b6f96b697292a9aadfb7632e1892efa838a12b/pkl-parser/src/main/java/org/pkl/parser/Lexer.java
[parser]: https://github.com/apple/pkl/blob/98b6f96b697292a9aadfb7632e1892efa838a12b/pkl-parser/src/main/java/org/pkl/parser/ParserImpl.java
[fixtures]: https://github.com/apple/pkl/tree/98b6f96b697292a9aadfb7632e1892efa838a12b/pkl-core/src/test/files/LanguageSnippetTests/input
[jar]: https://repo.maven.apache.org/maven2/org/pkl-lang/pkl-parser/0.33.1/pkl-parser-0.33.1.jar
[scope]: https://www.sublimetext.com/docs/scope_naming.html
[indexing]: https://www.sublimetext.com/docs/indexing.html
[tests]: https://www.sublimetext.com/docs/syntax.html#testing

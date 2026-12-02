# Pkl scope test pilot

This report records the earlier native test pilot. The [parser-derived syntax contract](2026-12-02-parser-syntax-contract.md) supersedes it for the rewritten grammar.

The native Sublime Text fixtures cover declarations, expression context changes, and token boundaries. They check the relevant selectors on representative tokens and exclude scopes that arise from a competing grammar rule.

## Run the fixtures

Expose the repository's `syntaxes/` directory as `Packages/Pkl` in Sublime Text. Open `Pkl.sublime-syntax`, select **Tools → Build System → Syntax Tests**, and run **Build**. Open one fixture and run the same build to check it on its own. The header uses the full package path so the test still targets this grammar when a second Pkl syntax is installed. [Sublime Text syntax testing](https://www.sublimetext.com/docs/syntax.html#testing)

## Native test results

Sublime Text 4214 passed 104 assertions across three files. The same fixtures passed 88 assertions before the fixes. The 16 failing assertions covered logical operators, prefixes of import/read identifiers, and class-name boundaries in declarations, construction, and inheritance.

| Fixture | Assertions |
| --- | ---: |
| `syntax_test_pkl_declarations.pkl` | 43 |
| `syntax_test_pkl_expressions.pkl` | 34 |
| `syntax_test_pkl_boundaries.pkl` | 27 |

The native compatibility check reports the two existing negative lookbehinds in the floating-point and union-operator rules. Bat 0.26.1 loaded the grammar into a temporary syntax cache and rendered the boundary fixture.

## Reproduced scope gaps

The separate diagnostic probe reproduced 10 scope assertion failures across these six examples on both grammar versions.

| Pkl snippet | Scope behavior in Sublime Text 4214 |
| --- | --- |
| `import "pkl:math" as numbers` | The alias `numbers` receives `entity.name.type.pkl` from the cast context. |
| `class SomeAnnotation extends Annotation {}` | The standard annotation base class receives `invalid.illegal.pkl`. |
| `v = label == other` | The comparison operand `label` receives `meta.property.pkl`. |
| `function identity<T>(argument: T): T = argument` | The method's generic delimiters and parameter name are unscoped. |
| `indexed = values[identity(1 + 2)]` | The call receives `meta.key.pkl` and the arithmetic operator has no operator scope. |
| `arbitrary = #####"raw \#####(1)"#####` | The five-hash delimiters and interpolation are not recognized. |

The native symbol list and indexed-symbol list reported the three declarations in this example and all five references to `Bird` and `Species`. The reference list returned zero entries.

```pkl
class Bird {}
typealias Species = Bird
function identify(bird: Bird): Bird = bird
identified: Species = new Bird {}
```

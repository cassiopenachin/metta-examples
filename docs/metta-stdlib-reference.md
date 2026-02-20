# MeTTa Standard Library Reference

Complete reference for all stdlib functions organized by category.

Source: [Corelib](https://trueagi-io.github.io/hyperon-experimental/generated/corelib/)

---

## Arithmetic

| Function | Type | Description |
|----------|------|-------------|
| `+` | `(-> Number Number Number)` | Addition |
| `-` | `(-> Number Number Number)` | Subtraction |
| `*` | `(-> Number Number Number)` | Multiplication |
| `/` | `(-> Number Number Number)` | Division |
| `%` | `(-> Number Number Number)` | Modulo |

## Comparison

| Function | Type | Description |
|----------|------|-------------|
| `<` | `(-> Number Number Bool)` | Less than |
| `<=` | `(-> Number Number Bool)` | Less than or equal |
| `>` | `(-> Number Number Bool)` | Greater than |
| `>=` | `(-> Number Number Bool)` | Greater than or equal |
| `==` | `(-> $t $t Bool)` | Equality (same-type arguments, evaluates args) |

## Logic

| Function | Type | Description |
|----------|------|-------------|
| `and` | `(-> Bool Bool Bool)` | Logical AND |
| `or` | `(-> Bool Bool Bool)` | Logical OR |
| `not` | `(-> Bool Bool)` | Logical NOT |
| `xor` | `(-> Bool Bool Bool)` | Exclusive OR |

## Control Flow

| Function | Type | Description |
|----------|------|-------------|
| `if` | `(-> Bool Atom Atom $t)` | Conditional: `(if <cond> <then> <else>)`. Branches are NOT evaluated until selected |
| `case` | `(-> Atom Expression %Undefined%)` | Multi-pattern match: `(case <value> ((<pat1> <result1>) (<pat2> <result2>) ...))`. Evaluates value, tests patterns sequentially |
| `switch` | `(-> %Undefined% Expression %Undefined%)` | Similar to case |
| `let` | `(-> Atom %Undefined% Atom %Undefined%)` | Bind and substitute: `(let <pattern> <value> <body>)`. Value is evaluated, pattern is not. Unifies pattern with value, substitutes bindings into body |
| `let*` | `(-> Expression Atom %Undefined%)` | Sequential let bindings: `(let* ((<pat1> <val1>) (<pat2> <val2>) ...) <body>)` |
| `if-equal` | `(-> Atom Atom Atom Atom %Undefined%)` | Direct equality check without Bool conversion |
| `if-decons-expr` | `(-> Expression Variable Variable Atom Atom %Undefined%)` | Check if expression is non-empty; deconstruct or fallback |

## Evaluation Control

| Function | Type | Description |
|----------|------|-------------|
| `eval` | `(-> Atom Atom)` | One evaluation step |
| `evalc` | `(-> Atom SpaceType Atom)` | Evaluate in specified space |
| `chain` | `(-> Atom Variable Atom %Undefined%)` | Evaluate first arg, bind to var, then evaluate third |
| `function` | `(-> Atom Atom)` | Evaluate until `(return ...)` |
| `return` | `(-> $t $t)` | Return value from `function` |
| `metta` | `(-> Atom Type SpaceType Atom)` | Run MeTTa interpreter on atom |
| `quote` | `(-> Atom Atom)` | Prevent reduction of argument |
| `unquote` | `(-> %Undefined% %Undefined%)` | Unquote a quoted atom |
| `noeval` | `(-> Atom Atom)` | Identity that prevents evaluation |
| `empty` | `%Undefined%` | Remove branch from nondeterministic result |
| `nop` | `%Undefined%` | Returns unit `()` |
| `id` | `(-> $t $t)` | Identity function |

## Pattern Matching & Unification

| Function | Type | Description |
|----------|------|-------------|
| `match` | `(-> SpaceType Atom Atom %Undefined%)` | Search space for matching pattern, return output template. Neither pattern nor template are evaluated before matching |
| `unify` | `(-> Atom Atom Atom Atom %Undefined%)` | Unify two atoms; return third arg if match, fourth if not |

## Nondeterminism

| Function | Type | Description |
|----------|------|-------------|
| `superpose` | `(-> Expression %Undefined%)` | Turn tuple into nondeterministic result: `(superpose (A B C))` → A, B, C |
| `collapse` | `(-> Atom Atom)` | Collect nondeterministic results into tuple: `(collapse (f))` → `(r1 r2 ...)` |
| `collapse-bind` | `(-> Atom Expression)` | Like collapse but includes bindings |
| `superpose-bind` | `(-> Expression Atom)` | Inverse of collapse-bind |

## Set Operations (Nondeterministic)

| Function | Type | Description |
|----------|------|-------------|
| `unique` | `(-> Atom %Undefined%)` | Deduplicate nondeterministic results |
| `union` | `(-> Atom Atom %Undefined%)` | Union of two nondeterministic inputs |
| `intersection` | `(-> Atom Atom %Undefined%)` | Intersection of two nondeterministic inputs |
| `subtraction` | `(-> Atom Atom %Undefined%)` | Set difference of two nondeterministic inputs |

## Set Operations (Tuple-based)

| Function | Type | Description |
|----------|------|-------------|
| `unique-atom` | `(-> Expression Atom)` | Deduplicate tuple |
| `union-atom` | `(-> Expression Expression Atom)` | Union of two tuples |
| `intersection-atom` | `(-> Expression Expression Atom)` | Intersection of two tuples |
| `subtraction-atom` | `(-> Expression Expression Atom)` | Set difference of two tuples |

## Expression Manipulation

| Function | Type | Description |
|----------|------|-------------|
| `car-atom` | `(-> Expression %Undefined%)` | First element of expression |
| `cdr-atom` | `(-> Expression Expression)` | All elements except first |
| `cons-atom` | `(-> Atom Expression Atom)` | Prepend atom to expression |
| `decons-atom` | `(-> Expression Atom)` | Split into `(<head> <tail>)` |
| `index-atom` | `(-> Expression Number Atom)` | Get element at index |
| `size-atom` | `(-> Expression Number)` | Number of elements |

## List Operations (Higher-order)

| Function | Type | Description |
|----------|------|-------------|
| `map-atom` | `(-> Expression Variable Atom Expression)` | Apply template to each element: `(map-atom (1 2 3) $x (+ $x 1))` → `(2 3 4)` |
| `filter-atom` | `(-> Expression Variable Atom Expression)` | Filter by predicate: `(filter-atom (1 2 3 4 5) $x (> $x 3))` → `(4 5)` |
| `foldl-atom` | `(-> Expression Atom Variable Variable Atom %Undefined%)` | Fold left: `(foldl-atom (1 2 3) 0 $acc $x (+ $acc $x))` → `6` |
| `for-each-in-atom` | `(-> Expression Atom (->))` | Apply function to each element (side effects) |
| `min-atom` | `(-> %Undefined% Number)` | Minimum value in expression |
| `max-atom` | `(-> %Undefined% Number)` | Maximum value in expression |
| `sort-strings` | `(-> Expression Expression)` | Alphabetical sort of string expression |

## Atomspace Operations

| Function | Type | Description |
|----------|------|-------------|
| `add-atom` | `(-> SpaceType Atom (->))` | Add atom without reducing it |
| `add-atoms` | `(-> SpaceType Expression (->))` | Add multiple atoms |
| `add-reduct` | `(-> SpaceType %Undefined% (->))` | Reduce atom then add |
| `add-reducts` | `(-> SpaceType %Undefined% (->))` | Reduce multiple atoms then add |
| `remove-atom` | `(-> SpaceType Atom (->))` | Remove atom from space |
| `get-atoms` | `(-> SpaceType Atom)` | Get all atoms in space |
| `new-space` | `(-> SpaceType)` | Create new empty atomspace |
| `context-space` | `(-> SpaceType)` | Get current evaluation context space |

## State

| Function | Type | Description |
|----------|------|-------------|
| `new-state` | `(-> $t (StateMonad $t))` | Create mutable state wrapping a value |
| `get-state` | `(-> (StateMonad $t) $t)` | Read current value |
| `change-state!` | `(-> (StateMonad $t) $t (StateMonad $t))` | Update state value |

## Type Operations

| Function | Type | Description |
|----------|------|-------------|
| `get-type` | `(-> Atom %Undefined%)` | Get declared type (does NOT evaluate argument) |
| `get-type-space` | `(-> SpaceType Atom Atom)` | Get type relative to specified space |
| `get-metatype` | `(-> Atom Atom)` | Get metatype: Symbol/Expression/Variable/Grounded |
| `is-function` | `(-> Type Bool)` | Check if type is arrow type |
| `type-cast` | `%Undefined%` | Cast atom to type using space context |
| `match-types` | `%Undefined%` | Check if two types unify; returns then/else |

## Equality & Assertions

| Function | Type | Description |
|----------|------|-------------|
| `=` | `(-> $t $t %Undefined%)` | Define reduction rule |
| `==` | `(-> $t $t Bool)` | Equality check (evaluates both sides) |
| `=alpha` | `(-> Atom Atom Bool)` | Alpha equivalence (variable renaming) |
| `assertEqual` | `(-> Atom Atom (->))` | Assert two expressions evaluate to same results |
| `assertEqualToResult` | `(-> Atom Atom (->))` | Assert expr evaluates to given result set (second arg NOT evaluated) |
| `assertAlphaEqual` | `(-> Atom Atom (->))` | Assert alpha equality of evaluation results |
| `assertAlphaEqualToResult` | `(-> Atom Atom (->))` | Alpha equality without evaluating second arg |
| `assertIncludes` | `(-> Atom Expression (->))` | Assert second arg content is subset of first's results |

## I/O & Debugging

| Function | Type | Description |
|----------|------|-------------|
| `println!` | `(-> %Undefined% (->))` | Print to console; argument IS evaluated |
| `trace!` | `(-> %Undefined% Atom %Undefined%)` | Print first arg, return second |
| `format-args` | `(-> String Expression String)` | Fill `{}` placeholders in string |

## Token & Module Operations

| Function | Type | Description |
|----------|------|-------------|
| `bind!` | `(-> Symbol %Undefined% (->))` | Register parser token: `(bind! &x (new-space))` |
| `import!` | `(-> Atom Atom (->))` | Import module, bind to token |
| `include` | `(-> Atom %Undefined%)` | Import into &self space |
| `register-module!` | `(-> Atom (->))` | Load module from filesystem path |
| `git-module!` | `(-> Atom (->))` | Import from git repository |
| `mod-space!` | `(-> Atom SpaceType)` | Get module's space |
| `print-mods!` | `(-> (->))` | Print all loaded modules |
| `pragma!` | `%Undefined%` | Change global setting |

## Error Handling

| Function | Type | Description |
|----------|------|-------------|
| `Error` | `(-> Atom Atom ErrorType)` | Error constructor |
| `if-error` | `(-> Atom Atom Atom %Undefined%)` | Branch on whether atom is an error |
| `return-on-error` | `(-> Atom Atom %Undefined%)` | Return first arg if error/empty, else second |

## Variable Operations

| Function | Type | Description |
|----------|------|-------------|
| `sealed` | `(-> Expression Atom Atom)` | Replace variables with unique ones except those in ignore list |
| `atom-subst` | `(-> Atom Variable Atom Atom)` | Substitute variable in template |
| `capture` | `(-> Atom Atom)` | Wrap atom and capture current space |

## Math Functions

| Function | Type | Description |
|----------|------|-------------|
| `abs-math` | `(-> Number Number)` | Absolute value |
| `sqrt-math` | `(-> Number Number)` | Square root |
| `pow-math` | `(-> Number Number Number)` | Exponentiation |
| `log-math` | `(-> Number Number Number)` | Logarithm (base, value) |
| `ceil-math` | `(-> Number Number)` | Ceiling |
| `floor-math` | `(-> Number Number)` | Floor |
| `round-math` | `(-> Number Number)` | Round to nearest integer |
| `trunc-math` | `(-> Number Number)` | Truncate to integer |
| `sin-math` | `(-> Number Number)` | Sine (radians) |
| `cos-math` | `(-> Number Number)` | Cosine |
| `tan-math` | `(-> Number Number)` | Tangent |
| `asin-math` | `(-> Number Number)` | Arc sine |
| `acos-math` | `(-> Number Number)` | Arc cosine |
| `atan-math` | `(-> Number Number)` | Arc tangent |
| `isnan-math` | `(-> Number Bool)` | Is NaN |
| `isinf-math` | `(-> Number Bool)` | Is infinite |

---

## Extension Modules

### Random (`import! &rng random`)

| Function | Type | Description |
|----------|------|-------------|
| `flip` | `(-> Bool)` | Random boolean |
| `new-random-generator` | `(-> Number RandomGenerator)` | Create seeded RNG |
| `random-int` | `(-> RandomGenerator Number Number Number)` | Random int in range |
| `random-float` | `(-> RandomGenerator Number Number Number)` | Random float in range |
| `set-random-seed` | `(-> RandomGenerator Number (->))` | Set new seed |
| `reset-random-generator` | `(-> RandomGenerator ())` | Reset to default |

### File I/O (`import! &fio fileio`)

| Function | Type | Description |
|----------|------|-------------|
| `file-open!` | `(-> String String FileHandle)` | Open file (options: r,w,c,a,t) |
| `file-read-to-string!` | `(-> FileHandle String)` | Read entire file |
| `file-read-exact!` | `(-> FileHandle Number String)` | Read N bytes |
| `file-write!` | `(-> FileHandle String ())` | Write to file |
| `file-seek!` | `(-> FileHandle Number ())` | Set cursor position |
| `file-get-size!` | `(-> FileHandle Number)` | File size |

### JSON (`import! &json json`)

| Function | Type | Description |
|----------|------|-------------|
| `json-decode` | `(-> String Atom)` | JSON string to MeTTa atoms |
| `json-encode` | `(-> Atom String)` | MeTTa atoms to JSON string |
| `dict-space` | `(-> Expression Grounded)` | Create space from key-value pairs |
| `get-keys` | `(-> Grounded Atom)` | Get all keys from dict-space |
| `get-value` | `(-> Grounded Atom %Undefined%)` | Get value by key |

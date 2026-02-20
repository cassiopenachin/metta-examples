# MeTTa Language Reference

Core specification of the MeTTa (Meta Type Talk) language: syntax, evaluation semantics, matching/unification, and the minimal instruction set.

Sources: [Spec](https://trueagi-io.github.io/hyperon-experimental/metta/), [Minimal MeTTa](https://trueagi-io.github.io/hyperon-experimental/minimal-metta/)

---

## 1. Syntax

### Grammar

```
METTA      ::= { [ '!', [ DELIM ] ], ATOM, [ DELIM ] }
ATOM       ::= SYMBOL | VARIABLE | GROUNDED | EXPRESSION
SYMBOL     ::= WORD
WORD       ::= ( CHAR | '#' ), { CHAR | '"' | '#' }
VARIABLE   ::= '$', ( CHAR | '"' ), { CHAR | '"' }
GROUNDED   ::= STRING | WORD
EXPRESSION ::= '(', { ATOM, [ DELIM ] }, ')'
STRING     ::= '"', { CHAR | WHITESPACE | '#' | '(' | ')' | ';' }, '"'
COMMENT    ::= ';', { ... } EOL
```

- Atoms preceded by `!` are evaluated immediately; others are added to the atomspace
- `$` prefix creates a Variable (e.g. `$x`, `$my-arg`)
- `#` is reserved for internal use
- Comments start with `;`

### Atom Kinds (Metatypes)

| Metatype     | Description                              | Examples                    |
|-------------|------------------------------------------|-----------------------------|
| `Symbol`    | Named concept/identifier                 | `A`, `foo`, `Parent`        |
| `Variable`  | Pattern placeholder (prefix `$`)         | `$x`, `$_`, `$who`         |
| `Expression`| Parenthesized sequence of atoms          | `(f A)`, `(+ 1 2)`         |
| `Grounded`  | Host-language binary object              | `1`, `2.5`, `"hello"`, `+` |

`Symbol`, `Variable`, `Grounded`, `Expression` are all subtypes of `Atom`.

### Special Symbols

| Symbol | Purpose | Example |
|--------|---------|---------|
| `=`    | Define reduction rules ("can be evaluated as") | `(= (square $x) (* $x $x))` |
| `:`    | Type declaration | `(: foo (-> A B))` |
| `->`   | Function type constructor | `(-> Number Number Number)` |

### Special Result Atoms

| Atom | Meaning |
|------|---------|
| `Empty` / `(empty)` | No result; branch pruned from output |
| `NotReducible` | Expression cannot reduce further; returned as-is |
| `(Error <atom> <message>)` | Evaluation failed with error |
| `()` | Unit value (for side-effect functions) |

### Elementary Types

`Type`, `%Undefined%`, `Atom`, `Symbol`, `Variable`, `Expression`, `Grounded`

- `%Undefined%` matches any type (gradual typing)
- `Atom` as parameter type prevents argument reduction (lazy evaluation)

---

## 2. Evaluation Semantics

MeTTa uses **applicative evaluation order** by default: arguments are evaluated before being passed to functions. However, arguments of type `Atom` are NOT evaluated (enabling lazy/quoted semantics).

### Core Evaluation Algorithm (`metta`)

**Input:** atom, expected type, context space, variable bindings
**Output:** list of (Atom, Bindings) pairs

```
if atom is Empty or Error: return as-is
if expected type is Atom or matches metatype: return as-is
if atom is Symbol/Grounded/(): return type_cast(atom, type, space, bindings)
else (Expression):
    results = interpret_expression(atom, type, space, bindings)
    if any non-error results: return those
    else: return errors
```

### Expression Evaluation (`interpret_expression`)

1. Extract the operator (first element)
2. Look up operator's types
3. For each function type:
   - Check argument count and types
   - Match return type against expected type
   - If valid: evaluate via `interpret_function` then `metta_call`
4. If operator has non-function or `%Undefined%` type: try as tuple

### Function Call (`metta_call`)

For **grounded operations** (like `+`, `*`): call native function with args.
For **symbolic functions**: query space for `(= <expr> $X)`, bind `$X`, evaluate further.

If no match found: return expression unchanged (not reduced).
If empty result: return `Empty`.

### Evaluation Chaining

Results are evaluated further recursively:
```metta
(= (square $x) (* $x $x))
! (square 3)
; (square 3) -> (* 3 3) -> 9
```

### Nondeterministic Evaluation

Functions can have multiple equalities. ALL matching equalities produce results:
```metta
(= (bin) 0)
(= (bin) 1)
! (bin)  ; returns both 0 and 1
```

Nondeterministic results propagate through function calls:
```metta
(= (triple $x) ($x $x $x))
! (triple (bin))  ; (0 0 0) and (1 1 1)
```

---

## 3. Matching and Unification

### match_atoms Algorithm

Two-way unification of atoms producing variable bindings:

```
Symbol + Symbol (same name): success, empty bindings
Variable + Variable: equality relation {$a = $b}
Variable + Atom: assignment {$var <- atom}
Expression + Expression (same length): recursively match each position, merge bindings
Grounded + Grounded: delegated to grounded matching
Otherwise: failure (empty result)
```

### Binding Operations

- **Assignment**: `$x <- SomeValue` — variable bound to a concrete value
- **Equality**: `$x = $y` — variables linked together
- **Merge**: combining binding sets; conflicts resolved by further unification

### The `match` Function

```metta
!(match <space> <pattern> <output-template>)
```

- Searches space for atoms unifying with pattern
- Substitutes bindings into output template
- Returns all matches (nondeterministic)
- Pattern and template are NOT evaluated (type `Atom`)
- The output template IS evaluated after substitution

```metta
(Parent Tom Bob)
(Parent Pam Bob)
!(match &self (Parent $x Bob) $x)  ; Tom, Pam
```

### The `unify` Function

```metta
!(unify <atom1> <atom2> <then> <else>)
```

- Unifies two patterns (not searching a space)
- Returns `<then>` with bindings if successful, `<else>` if not

```metta
!(unify (parent $x Bob) (parent Tom $y) ($x $y) Fail)
; (Tom Bob)
```

---

## 4. Type System

### Type Declarations

```metta
(: a A)                        ; atom 'a' has type 'A'
(: foo (-> A B))               ; function from A to B
(: bar (-> A B C))             ; function from (A, B) to C
(: Cons (-> $t (List $t) (List $t)))  ; parametric type
```

### Type Checking Rules

- Arrow types in the **first** position of a tuple trigger type reduction
- Argument types must unify with parameter types
- Return type is derived from the function's type signature
- `%Undefined%` matches any type (gradual typing)
- Type errors produce `(Error <expr> (BadType ...))` or `(Error <expr> (BadArgType ...))`

### Metatypes as Types

- `Atom` type for a parameter prevents evaluation of that argument
- This is how `if`, `match`, `quote`, `case` receive unevaluated expressions
- `(: if (-> Bool Atom Atom $t))` — condition is evaluated, branches are not

### Parametric Types

```metta
(: Nil (List $t))
(: Cons (-> $t (List $t) (List $t)))
!(get-type (Cons 1 (Cons 2 Nil)))     ; (List Number)
!(get-type (Cons True (Cons 1 Nil)))   ; error (Bool != Number)
```

### Auto Type Checking

```metta
!(pragma! type-check auto)  ; enable pre-add type checking
```

---

## 5. Minimal Instruction Set

These are the primitive operations from which all of MeTTa can be built:

### `eval`
```metta
(eval <atom>)
```
Evaluates atom by: (1) querying space for `(= <atom> $var)` matches, or (2) calling grounded function. Returns list of results.

### `chain`
```metta
(chain <atom> <var> <template>)
```
Evaluates `<atom>`, binds result to `<var>` in `<template>`. Multiple results produce multiple template instances.

### `function` / `return`
```metta
(function <atom>)
```
Evaluates `<atom>` until it produces `(return <value>)`, then returns `<value>`. Non-returning branches become `(Error NoReturn)`.

### `unify`
```metta
(unify <atom> <pattern> <then> <else>)
```
Pattern match: success yields `<then>` with bindings; failure yields `<else>`.

### `cons-atom` / `decons-atom`
```metta
(cons-atom <head> <tail>)       ; construct expression
(decons-atom <expr>)            ; split into (<head> <tail>)
```

### `collapse-bind`
```metta
(collapse-bind <atom>)
```
Collects all nondeterministic evaluation results into `(<atom> <bindings>)` pairs.

### `superpose-bind`
```metta
(superpose-bind ((<atom> <bindings>) ...))
```
Distributes collected alternatives back into separate evaluation branches.

---

## 6. Module System

### Module Structure
- Each module has its own Space and Tokenizer
- `&self` resolves to the module's space
- Modules form a hierarchy: `top:mod1:sub_a`
- Only "downward" dependencies allowed (no circular imports)

### Import Operations

```metta
!(import! &people people_kb)   ; import module, bind space to &people
!(include other_module)        ; import into &self space
!(register-module! /path/to/mod)  ; register from filesystem
!(git-module! "https://...")   ; import from git repo
```

### Module File Formats
- Single `.metta` file
- Directory with `module.metta`
- Python module (`.py` or `__init__.py`)

### Module Resolution Order
1. Already-loaded modules in current context
2. PkgInfo location specifications
3. Catalogs (module's resource dir, `hyperon/exts/`, OS config dirs)

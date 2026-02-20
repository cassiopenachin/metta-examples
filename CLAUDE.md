# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

A collection of MeTTa (Meta Type Theory and Atoms) programming examples maintained by TrueAGI. These are reference implementations and explorations, not production code. Each subdirectory is a self-contained example with its own README.

## Running Examples

MeTTa files are executed directly — there is no build step:

```bash
metta path/to/example.metta
```

Some examples also support the MeTTaLog compiler:

```bash
mettalog --compile=full path/to/example.metta
```

Python helper scripts (data converters, grounded operations) run with standard Python 3. Python integration uses the `hyperon` library.

## Language & Syntax

MeTTa uses S-expression syntax with pattern matching and unification:

```metta
; Define facts
(parent homer bart)

; Define rules via equality
(= (ancestor $x $y) (parent $x $y))

; Import modules
!(import! &self module-name)

; Query the knowledge base
!(match &self (parent $x $y) ($x $y))
```

Key concepts:
- `&self` refers to the current knowledge space (atom space)
- `!` at the start of a line executes an expression
- `match` performs pattern matching against the knowledge base
- `=` defines functional/rule relationships
- `$var` denotes logic variables

## Common Gotchas

See `docs/metta-patterns-cookbook.md` for full BAD/GOOD code examples.

- **`assertEqual` has `Atom`-typed params** — arguments are not evaluated. `(assertEqual (size-atom (my-func)) 9)` silently gives wrong results because `(my-func)` is never called. Use `let` to evaluate first: `(let $v (my-func) (assertEqual (size-atom $v) 9))`.
- **`collapse`/`superpose` order is implementation-dependent** — the spec treats nondeterministic results as unordered sets. Don't rely on `collapse` preserving `superpose` order. Hardcode explicit sequences or use `map-atom`/`foldl-atom` when order matters.
- **`import!` only accepts bare same-directory module names** — no path separators. `(import! &self ../shared/utils)` and `(import! &self subdir/helpers)` both fail. Co-locate modules or inline definitions.
- **Ordered side effects need `let*`, not superpose/collapse** — driving `println!` via `collapse`/`superpose` prints in unpredictable order. Use unrolled `let*` with `()` bindings: `(let* ((() (println! "a")) (() (println! "b"))) Done)`.
- **`add-atom &self` at top level for precomputation** — wrap `superpose` + `add-atom &self` in a top-level `!` to precompute and memoize facts at load time (MeTTa's equivalent of compile-time constants).

## Python-MeTTa Interop

Python extensions use `hyperon` library patterns:
- `OperationAtom` wraps Python functions as MeTTa operations
- `GroundedAtom` wraps Python objects for use in MeTTa
- See `recursion-schemes/base.py` and `SICP_book/additional_funcs.py` for substantial examples

## MeTTa Language Documentation

Comprehensive reference docs are in the `docs/` directory:
- **`docs/metta-language-reference.md`** — Core spec: syntax, evaluation algorithm, matching/unification, type system, minimal instruction set, module system
- **`docs/metta-stdlib-reference.md`** — Complete stdlib function reference: all functions with types and descriptions
- **`docs/metta-tutorial-concepts.md`** — Key concepts: atoms, spaces, nondeterminism, pattern matching, recursion, inference, types
- **`docs/metta-patterns-cookbook.md`** — Common idioms: knowledge graphs, control flow, data structures, debugging, anti-patterns
- **`docs/metta-python-interop.md`** — Python integration: running MeTTa from Python, py-atom, grounded operations

Read these files for full language understanding before writing MeTTa code.

## Repository Structure

Examples span several domains:
- **Knowledge graphs & logic**: `aunt-kg/`, `edges-to-edges/`, `deontic_logic/`, `logic/`
- **Planning**: `strips/`, `minecraft_plan/`
- **Games & puzzles**: `noughts-and-crosses/`, `sudoku-n-by-n/`, `sudoku/`, `game_of_clue/`
- **CS theory**: `recursion-schemes/`, `combinator-calculi/`, `red-black-lambda/`, `prob-dep-types/`
- **Classic algorithms**: `fizzbuzz/`, `collatz/`, `perfect-numbers/`, `towers-of-hanoi/`
- **NLP**: `metta_amr/`
- **Tutorials & interop**: `tutorials/`, `python_from_metta/`, `SICP_book/`

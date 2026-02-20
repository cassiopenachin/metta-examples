# MeTTa-Python Interop Guide

How to use MeTTa from Python and embed Python in MeTTa.

Sources: [Python tutorial](https://metta-lang.dev/docs/learn/tutorials/python_use/intro), [Python API](https://trueagi-io.github.io/hyperon-experimental/reference/metta/)

---

## Setup

```bash
pip install hyperon
```

---

## 1. Running MeTTa from Python

### Basic Usage
```python
from hyperon import MeTTa

metta = MeTTa()
result = metta.run('''
    (= (square $x) (* $x $x))
    ! (square 5)
''')
print(result)  # [[25]]
```

`run()` returns a list of results for each `!`-expression. Each result is itself a list (for nondeterministic results).

### Persistent State
The MeTTa instance preserves its space across `run()` calls:
```python
metta = MeTTa()
metta.run('''
    (Parent Tom Bob)
    (Parent Pam Bob)
''')
print(metta.run('!(match &self (Parent $x Bob) $x)'))  # [[Tom, Pam]]
```

---

## 2. Atom Classes in Python

### Creating Atoms Directly

```python
from hyperon import S, V, E, G

# S() = SymbolAtom
sym = S('MyAtom')
sym.get_name()       # 'MyAtom'
sym.get_metatype()   # AtomKind.SYMBOL

# V() = VariableAtom
var = V('x')
str(var)             # '$x'
var.get_name()       # 'x' (no $ prefix internally)

# E() = ExpressionAtom
expr = E(S('Parent'), V('x'), S('Bob'))
str(expr)            # '(Parent $x Bob)'
expr.get_children()  # [Parent, $x, Bob]

# G() = GroundedAtom (wraps any Python object)
g = G({'key': 'value'})
```

### Parsing Instead of Constructing
```python
metta = MeTTa()
atom = metta.parse_single('(Parent $x Bob)')    # parse one atom
atoms = metta.parse_all('(A B) (C D)')          # parse all atoms
# parse_single/parse_all do NOT evaluate
```

---

## 3. Accessing the Space

### Space API
```python
metta = MeTTa()
space = metta.space()

# Add atoms
atom = metta.parse_single('(Parent Tom Bob)')
space.add_atom(atom)

# Query space (returns variable bindings, not output templates)
pattern = metta.parse_single('(Parent $x Bob)')
bindings = space.query(pattern)
print(bindings)  # [{ $x <- Tom }]

# add_atom is equivalent to adding an atom without ! in MeTTa code
```

---

## 4. Grounded Atoms

### ValueAtom and OperationAtom
```python
from hyperon import ValueAtom, OperationAtom

# ValueAtom wraps passive data
val = ValueAtom(42)
val.get_object().value  # 42

# OperationAtom wraps callable functions
op = OperationAtom('my-add', lambda a, b: a + b)
op.get_object().op      # the lambda
```

### Extracting Results
```python
metta = MeTTa()
result = metta.run('! (+ 1 2)')[0][0]  # first !, first result
type(result.get_object())  # ValueObject
result.get_object().value  # 3
```

### Custom Grounded Atom in MeTTa Space
```python
from hyperon import *

metta = MeTTa()
entry = E(S('my-key'), G({'a': 1, 'b': 2}))
metta.space().add_atom(entry)
result = metta.run('!(match &self (my-key $x) $x)')[0][0]
result.get_object()  # {'a': 1, 'b': 2}
```

---

## 5. Using Python from MeTTa

### py-atom — Import Python Objects
```metta
; Import a function from a Python module
! ((py-atom numpy.absolute) -5)  ; → 5

; Bind for convenience
! (bind! abs (py-atom numpy.absolute))
! (abs -5)  ; → 5

; Execute Python expressions
! (py-atom "[1, 2, 3]")  ; → Python list [1, 2, 3]

; With keyword arguments
! (bind! np-arange (py-atom numpy.arange))
! (np-arange (Kwargs (start 2) (stop 10) (step 3)))  ; → array([2, 5, 8])
```

### py-dot — Attribute Access
```metta
; Access submodule methods
! (bind! np (py-atom numpy))
! ((py-dot np abs) -5)           ; → 5
! ((py-dot np random.randint) 0 100)

; Works on any Python object
! ((py-dot "Hello World" swapcase))  ; → "hELLO wORLD"
```

### py-list, py-tuple, py-dict — Data Structure Conversion
```metta
! ((py-atom max) (py-list (-5 5 -3 10 8)))  ; → 10

! (py-dict (("a" "b") ("b" "c")))  ; → {'a': 'b', 'b': 'c'}
! (py-tuple (1 5))                  ; → (1, 5)
! (py-list (1 (2 (3 "3"))))        ; → [1, [2, [3, '3']]]
```

### Import py_ops for Python-Native Operations
```metta
! (import! &self py_ops)
; Now + and other operations are Python-native
! (* "A" 4)  ; → "AAAA" (Python string multiplication)
```

---

## 6. Registering Custom Grounded Operations

### From Python, Adding to MeTTa Runner
```python
from hyperon import MeTTa, OperationAtom, E, S, V

metta = MeTTa()

# Create a grounded operation
def my_multiply(a, b):
    return a * b

op = OperationAtom('my-mul', my_multiply, ['Number', 'Number', 'Number'])
metta.space().add_atom(E(S(':'), S('my-mul'), metta.parse_single('(-> Number Number Number)')))
metta.register_atom('my-mul', lambda: op)

result = metta.run('! (my-mul 3 7)')
print(result)  # [[21]]
```

### Using OperationAtom with unwrap=False
When `unwrap=False`, the operation receives raw `Atom` objects instead of unwrapped Python values:
```python
# unwrap=True (default): receives Python int/float/str
OperationAtom('add', lambda a, b: a + b)

# unwrap=False: receives Atom objects
OperationAtom('inspect', lambda atom: print(atom.get_metatype()), unwrap=False)
```

---

## 7. Patterns for MeTTa Files Using Python

### Common Pattern in This Repository

Python helper files in this repo typically:
1. Import from `hyperon` library
2. Define `OperationAtom`s wrapping Python functions
3. Register them for use from MeTTa

Example from `recursion-schemes/base.py`:
```python
from hyperon import *
from hyperon.ext import register_atoms

@register_atoms
def my_atoms():
    return {
        'my-op': OperationAtom('my-op', my_function,
                               ['Number', 'Number'], unwrap=True)
    }
```

### Loading Python Extensions in MeTTa
```metta
!(import! &self my_module)  ; loads my_module.py or my_module/__init__.py
```

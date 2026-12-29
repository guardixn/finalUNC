# comparefunctions

Compares two functions. Executors use two different rules, so read the docs of yours before you compare copies.

**Extended** | Closures | Also named `comparefunction`

## Syntax

```luau
comparefunctions(First: (...any) -> ...any, Second: (...any) -> ...any): boolean
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `First` | `(...any) -> ...any` | The first function |
| `Second` | `(...any) -> ...any` | The second function |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `IsSame` | `boolean` | `true` if the functions are the same by the rule of the executor, otherwise `false` |

## Behavior

- `true` when both arguments are the same function.
- `false` for functions from different source lines, for different C functions, and for a C function and a Luau function.
- `false` for two closures of the same source line that captured different values. Both rules below give this result.
- For a function and its copy from `clonefunction`, the rule of the executor decides:

| Rule | Executors | Result for a copy |
| --- | --- | --- |
| Same code and same captured values | Athena, Velocity | `true` |
| Same function object, like `rawequal` | Real, Madium | `false` |

finalUNC accepts both rules and notes which one it found.

## Errors

The public docs agree only on functions. Most executors raise an error for other values.

## Example

```luau
local function Greet()
    return "hello"
end

local Copy = clonefunction(Greet)

print(Copy == Greet) --> false
print(comparefunctions(Copy, Greet)) --> true on Athena and Velocity, false on Real and Madium
print(comparefunctions(print, Greet)) --> false
```

## Notes for executor developers

The rule with the code is more useful, because `==` already compares the objects. Build it like this:

1. If the `Closure` pointers are equal, push `true`.
2. If `isC` differs, push `false`. Check this before you read the union, because `l.p` has no meaning in a C closure.
3. Luau: compare `l.p`, then each `uprefs` entry. For a variable that is captured by reference, compare the `UpVal` pointer.
4. C: compare `c.f`, then each entry of `c.upvals`. All `newcclosure` wrappers share one `c.f`, so compare the wrapped functions for them.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| true for one function | Core | true when both arguments are the same Luau function or the same C function | Compare the Closure pointers first, and push true when they are equal. This path must also accept C functions |
| false for different code | Core | false for two Luau functions from different source lines | Compare the proto pointers in l.p. Return false and not nil |
| false for two functions on one line | Strict | false for two different functions that start on the same source line | Compare the proto pointers in l.p. The source name and the line can be equal for different functions |
| false for other captured values | Strict | false for two closures of one source line that hold different values | Both closures have the same proto, so compare each entry of uprefs too, or compare the Closure pointers. All public docs agree on this result |
| false for different C functions | Strict | false for math.abs and math.sqrt, and false for a C function and a Luau function | Check isC of both closures before you read the union. For two C closures compare c.f, because l.p is not a proto there |
| gives one answer for a copy | Strict | true or false for a function and its copy, and the same answer in both orders. The docs of the executors differ here | Athena and Velocity compare the code and the captured values, so a copy is equal. Real and Madium compare the Closure pointers, so it is not. Choose one rule and return a boolean |
<!-- checks:end -->

## See also

- [`clonefunction`](clonefunction.md): makes a separate copy of a function, so a hook on one does not change the other
- [`getfunctionhash`](getfunctionhash.md): returns a SHA-384 hash of the instructions and the constants of a Luau function, as hex text

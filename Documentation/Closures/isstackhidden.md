# isstackhidden

Tells whether `setstackhidden` hides a function from the call stack.

**Optional** | [Closures](../README.md#closures) | Also named `ishiddenstack`

## Syntax

```luau
isstackhidden(Target: ((...any) -> ...any) | number): boolean
```

## Example

```luau
local function Secret()
end

print(isstackhidden(Secret)) --> false
setstackhidden(Secret, true)
print(isstackhidden(Secret)) --> true
setstackhidden(Secret, false)
print(isstackhidden(Secret)) --> false
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Target` | `((...any) -> ...any) \| number` | The function to ask about, or a stack level |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `IsHidden` | `boolean` | `true` if the function is hidden, `false` if it is not |

## Behavior

- `false` for a function that nobody hid.
- `true` after `setstackhidden(Function, true)`, and `false` again after `setstackhidden(Function, false)`.
- Only the function that you hid counts. Other functions stay `false`.

A stack level counts only visible functions, so the result for the level of a hidden function is not defined. finalUNC checks only functions.

## Errors

The public docs do not define errors for other values. A stack level that does not exist raises an error on Real.

## How to build it

Read the mark that `setstackhidden` writes, with the same key. If one function marks the closure and the other reads the proto, the result is always `false`. Push a boolean also when there is no mark. Clear the mark on `false`, or read its value and not only if it exists.

finalUNC first proves that `setstackhidden` hides a function from the `debug.traceback` of a game script, and skips the checks if it does not.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"isstackhidden"}}
```

**Core checks (3)**

<details>
<summary>false for a normal function</summary>

**Expected:** false for a function that nobody hid

**How to fix:** Read the mark that setstackhidden writes, and push a boolean. Do not return nil when there is no mark

</details>
<details>
<summary>true for a hidden function</summary>

**Expected:** true after setstackhidden(Function, true)

**How to fix:** Use the same key in both functions. If setstackhidden marks the closure and isstackhidden reads the proto, the result is always false

</details>
<details>
<summary>false after the function is shown again</summary>

**Expected:** false after setstackhidden(Function, false)

**How to fix:** Clear the mark in setstackhidden when its second argument is false. Read the value of the mark, not only if an entry exists

</details>

**Edge cases (1)**

<details>
<summary>other functions stay visible</summary>

**Expected:** false for a different function while one function is hidden

**How to fix:** Store the mark for each function. One global flag for the thread or for the script gives a wrong result here

</details>
<!-- checks:end -->

## See also

- [`setstackhidden`](setstackhidden.md): hides a function from the call stack, so stack functions skip it
- [`debug.getcallstack`](../Debug/debug.getcallstack.md): returns the functions that run now, from the inner one to the outer one

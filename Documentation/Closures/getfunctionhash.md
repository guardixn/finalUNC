# getfunctionhash

Returns a SHA-384 hash of the code and the constants of a Luau function. The hash stays the same between sessions, so a script can find the same function again after it joins the game again.

**Standard** | [Closures](../README.md#closures) | Also named `get_function_hash`

## Syntax

```luau
getfunctionhash(Target: (...any) -> ...any): string
```

## Example

```luau
local function First()
    return "Hello"
end

local function Second()
    return "Hello"
end

local function Third()
    return "Bye"
end

print(#getfunctionhash(First)) --> 96
print(getfunctionhash(First) == getfunctionhash(Second)) --> true
print(getfunctionhash(First) == getfunctionhash(Third)) --> false
print(pcall(getfunctionhash, string.rep) == false) --> true
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Target` | `(...any) -> ...any` | A Luau function |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Hash` | `string` | 96 hex characters. The case of the letters is not defined. |

## Behavior

- The same function always gives the same hash.
- Two functions with the same code give the same hash, also on different lines and with other names.
- A different instruction, constant or parameter type (`()` and `(...)`) gives a different hash.
- Upvalue values are not a part of the hash.
- The code of nested functions is a part of the hash of the outer function in the algorithm that sUNC suggests.

The hash is not stable between client versions, because the client can change the instruction encoding. Different executors can give different hashes for the same function. Do not compare a hash from before the first run of a function with a hash from after it: Luau writes small caches into the instructions.

## Errors

| When | What happens |
| --- | --- |
| `Target` is a C function or a result of `newcclosure` | An error, as the sUNC docs say. Lynx gives a hash of the native address, and Volcano also gives a hash. Both fail this check. |
| `Target` is not a function | An error |

## How to build it

sUNC suggests [one implementation](https://rubis.app/view?scrap=mwDweOS6zirsPJtc&type=cpp), so that a hash stays the same when a user changes the executor. It reads `Closure.l.p`, adds these parts to one buffer, hashes it with SHA-384 and writes the result as hex:

1. One byte for `is_vararg` and one byte for `numparams`.
2. The value of each constant in `k`, without its type. A string gives `len` bytes from the `TString`, a number 8 bytes, a boolean 1 byte and `nil` a zero byte. A Luau function gives the bytes of its own proto, made with the same steps.
3. Each child proto in `p`, with the same steps.
4. The `code` array, `sizecode * sizeof(Instruction)` bytes.

The linked code shows the bytes for vectors, tables and C functions. finalUNC does not compare your hash with this implementation.

Read the proto and never run the function. In the finalUNC lobby, ten functions of the game differ in only one text and must have ten hashes. Nobody but the game compiled them, so a table with data about your own scripts does not help. finalUNC also copies a module of the game, gives the copy another name and loads it. The same function of both modules must have one hash.

> [!WARNING]
> Common mistakes:
>
> - **Only code or only constants.** `return 1` and `return 2` differ only in the instruction. `return "a"` and `return "b"` differ only in the constant.
> - **Names and lines.** Do not add `debugname`, `source`, `linedefined` or `locvars`. Do not hash the serialized bytecode, because it contains them.
> - **Zero bytes.** `strlen` stops too early in a Luau string.
> - **C functions.** They have no proto. Check `isC` first.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"getfunctionhash"}}
```

**Core checks (9)**

<details>
<summary>returns 96 hex characters</summary>

**Expected:** the hash is a string of 96 characters from 0-9 and a-f

**How to fix:** SHA-384 gives 48 bytes, which is 96 hex characters. 64 characters mean SHA-256, and 48 characters mean that you returned the raw bytes

</details>
<details>
<summary>same code gives the same hash</summary>

**Expected:** two functions with the same code on different lines have the same hash

**How to fix:** Hash the data in Closure.l.p. The address of the closure, the debug name, the source and the lines must not be in it

</details>
<details>
<summary>reads the function without a call</summary>

**Expected:** two functions that store another number and return nothing have different hashes, and neither of them runs

**How to fix:** Hash the arrays code and k of the Proto. Never call the function to find out what it does

</details>
<details>
<summary>tells functions of the game apart</summary>

**Expected:** ten functions of the lobby that differ only in one text have ten different hashes, and each hash is the same in a second call

**How to fix:** Read the Proto of the function that you get. A table with data about the scripts that you compiled has nothing about a function of the game

</details>
<details>
<summary>gives a copy of a game script the same hash</summary>

**Expected:** a function of a game module has the hash of the same function from a copy of the module with another name and no parent, and another function of the game has another hash

**How to fix:** Hash the code and the constants of the Proto. A number for each closure, or a hash of its address or its source name, is different for the copy

</details>
<details>
<summary>sees a different instruction</summary>

**Expected:** functions that return 1 and 2 have different hashes

**How to fix:** Hash the code array with sizecode \* sizeof(Instruction) bytes. Small whole numbers are in the instruction LOADN and not in the constants

</details>
<details>
<summary>sees a different string constant</summary>

**Expected:** functions that return different strings have different hashes

**How to fix:** Add each constant in k to the hash. The code array holds only the index of a constant

</details>
<details>
<summary>sees a variable argument list</summary>

**Expected:** an empty function with () and an empty function with (...) have different hashes

**How to fix:** Add is\_vararg and numparams to the hash, and use every instruction. A (...) function starts with PREPVARARGS

</details>
<details>
<summary>finds the functions with the same code</summary>

**Expected:** for twelve functions of a game script, the hash is the same exactly when the code is the same

**How to fix:** Hash the instructions and the constants of the Proto. The address of the closure and the line must not change the hash

</details>

**Edge cases (7)**

<details>
<summary>refuses C functions</summary>

**Expected:** string.rep and a function from newcclosure raise an error

**How to fix:** Check isC on the closure and call luaL\_argerror. A C closure has no proto, and l.p is in the same union as the native function, so do not read it. Do not look through a newcclosure wrapper

</details>
<details>
<summary>ignores the captured values</summary>

**Expected:** two closures of one function with different upvalues have the same hash

**How to fix:** Do not add uprefs to the hash. Upvalues belong to the closure and change while the script runs

</details>
<details>
<summary>ignores the names</summary>

**Expected:** other names for the function and its locals do not change the hash

**How to fix:** Leave out debugname and locvars. Do not hash the serialized bytecode, because it contains these names

</details>
<details>
<summary>reads a string after its zero byte</summary>

**Expected:** string constants that differ only after a zero byte give different hashes

**How to fix:** Use the len field of the TString. strlen stops at the first zero byte

</details>
<details>
<summary>sees a different number constant</summary>

**Expected:** functions that return 0.5 and 0.25 have different hashes

**How to fix:** Add the 8 bytes of each number constant, not only the strings. Numbers with a fraction are in k

</details>
<details>
<summary>sees a change in a nested function</summary>

**Expected:** outer functions that differ only in a string of their nested function have different hashes

**How to fix:** Go through the p array and add each child proto with the same algorithm, as the implementation does that the sUNC docs suggest

</details>
<details>
<summary>gives a clone the same hash</summary>

**Expected:** the result of clonefunction has the same hash as the original

**How to fix:** A clone shares the proto of the original. Hash the proto and nothing from the closure object

</details>
<!-- checks:end -->

## See also

- [`getfunctionbytecode`](getfunctionbytecode.md): returns the Luau bytecode of a function as a binary string
- [`getscripthash`](../Scripts/getscripthash.md): returns the SHA-384 hash of the bytecode of a script in hexadecimal
- [`filtergc`](../Environment/filtergc.md): searches the live Luau heap for functions or tables that match each given condition

# debug.setconstant

Replaces one constant of a Luau function. It is the smallest possible patch: the code stays the same, but a text or a number in it is different.

**Standard** | [Debug](../README.md#debug) | Also named `setconstant`

## Syntax

```luau
debug.setconstant(Target: (...any) -> ...any | number, Index: number, Value: any): ()
```

## Example

```luau
local function Greet(...)
    return "hello"
end

for Index, Value in debug.getconstants(Greet) do
    if Value == "hello" then
        debug.setconstant(Greet, Index, "goodbye")
    end
end

print(Greet()) --> goodbye
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Target` | function or number | A Luau function, or a level of the call stack. Level 1 is the function that makes the call. Some executors also accept a `ProtoProxy`, the value that `debug.getproto` gives there. |
| `Index` | number | The index of the constant, from `debug.getconstants`. |
| `Value` | number, string, boolean or nil | The new constant. Use the type of the old one. |

## Behavior

- All uses of the constant in the function change, because Luau stores equal constants of one function one time.
- All closures of the same source function change, also those that are made later. Other functions with an equal string do not.
- If the constant is the name of a global, the change often has no effect. Luau saved the value of the global when it loaded the script.
- At optimization level 2, Luau can copy a small local function into its caller. The copy keeps the old constant.

> [!WARNING]
> Do not change the type. Instructions read a constant without a check, so a number in place of a string can crash the game. UNC, Athena and Lynx raise an error for such a call.

## Errors

| When | What happens |
| --- | --- |
| `Target` is a C function | The function raises an error. |
| `Value` is a table or a function | The function raises an error. |
| The index is out of range | An error, and the constants stay the same |

## How to build it

1. Check `isC`, then compare `Index - 1` with `sizek` as unsigned numbers.
2. Compare the type tag of the new value with the old one, and raise an error if they differ.
3. Copy the `TValue` to `k[Index - 1]` of the `Proto`.
4. Call `luaC_barrier(L, Proto, Value)`.

> [!WARNING]
> Without the barrier in step 4, the collector can free the new string while the function still uses it. The crash comes later and looks random.

**Common mistakes**

- Writing into the bytes of the old string. The whole VM shares it, so other functions change too.
- Changing a copy of the constants, or the Proto of one closure only.
- If your version of Luau makes optimized copies of a hot proto, each copy has its own `k` array. Write to all of them.

## What finalUNC checks

In the finalUNC lobby, a script of the game uses its own function after the change and tells the server what it got. In other games, the check changes the constant 0.5 of `CameraUtils.Round`, a default script of Roblox, for one call.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"debug.setconstant"}}
```

**Core checks (4)**

<details>
<summary>function uses the new constant</summary>

**Expected:** after the change, the function returns the new string and not the old one

**How to fix:** Write the new TValue to k\[index - 1\] of the Proto that the closure runs, not to a copy of the list

</details>
<details>
<summary>changes a function of the game</summary>

**Expected:** in the finalUNC lobby, a game script gets the new text when it calls its own function. In other games, a default function of Roblox uses the new number

**How to fix:** Write to the Proto that Roblox loaded. All closures of the function and all threads of the game share it, so a changed copy of the function is not enough

</details>
<details>
<summary>other functions keep the same text</summary>

**Expected:** a second function with an equal string still returns the old string

**How to fix:** Replace the TValue in k. Do not write into the bytes of the TString, because Luau uses one TString for all equal strings

</details>
<details>
<summary>C function raises an error</summary>

**Expected:** debug.setconstant(math.abs, 1, "text") raises an error

**How to fix:** Check isC first and raise an error. A C closure has no Proto, so a write goes to wrong memory

</details>

**Edge cases (11)**

<details>
<summary>changes a function through its inactive proto</summary>

**Expected:** a new constant in the result of debug.getproto changes each inner function that runs later

**How to fix:** The inactive closure must share the Proto with the real function. If you copy the Proto to make it, a script changes only the copy

</details>
<details>
<summary>debug.getconstant gives the new constant</summary>

**Expected:** debug.getconstant reads back the string that was written

**How to fix:** Read and write the same Proto and use the same 1-based index in both functions

</details>
<details>
<summary>changes each use and nothing else</summary>

**Expected:** both uses of the first string change, and the second string stays

**How to fix:** Luau stores equal constants of a function one time. Write one slot of k, and subtract 1 from the index only one time

</details>
<details>
<summary>changes a number</summary>

**Expected:** a function that multiplies by the constant uses the new number

**How to fix:** Copy the value and the type tag of the TValue. Do not convert the value to a string

</details>
<details>
<summary>keeps zero bytes</summary>

**Expected:** a new string with a zero byte in the middle keeps its full length

**How to fix:** Copy the TValue of argument 3. Do not read it as a C string

</details>
<details>
<summary>changes all closures of the function</summary>

**Expected:** a second closure of the same source function also returns the new string

**How to fix:** All closures of one source function share a Proto. Write to that Proto, and do not make a private copy for one closure

</details>
<details>
<summary>accepts a stack level</summary>

**Expected:** level 1 changes a constant of the running function, and its next use has the new value

**How to fix:** If the argument is a number, take the closure of L-\>ci - level. Level 0 is your own C function

</details>
<details>
<summary>type change is clean</summary>

**Expected:** a number in place of a string raises an error and changes nothing (UNC), or getconstant gives the number

**How to fix:** Compare the type tags and raise an error before you write. Instructions such as GETTABLEKS read a constant without a type check

</details>
<details>
<summary>table as value raises an error</summary>

**Expected:** a table raises an error, and the constant does not change

**How to fix:** Accept only a number, string, boolean or nil as argument 3. No other type is a documented constant

</details>
<details>
<summary>index out of range raises an error</summary>

**Expected:** the index after the last constant, 0 and -1 each raise an error, and the constants stay the same

**How to fix:** Compare index - 1 with sizek as unsigned numbers before you write, and call luaL\_argerror. A write after the array damages the heap, and a call that does nothing hides the mistake of the script

</details>
<details>
<summary>new constant survives a garbage collection</summary>

**Expected:** strings that only the constant tables hold are still correct after three collections

**How to fix:** Call luaC\_barrier(L, proto, value) after the write. Without it the collector can free the string while the Proto still points to it

</details>
<!-- checks:end -->

## See also

- [`debug.getconstants`](debug.getconstants.md): finds the index
- [`debug.setupvalue`](debug.setupvalue.md): changes a captured variable
- [`hookfunction`](../Closures/hookfunction.md): replaces the whole function
- sUNC: <https://docs.sunc.io/Debug/setconstant/>

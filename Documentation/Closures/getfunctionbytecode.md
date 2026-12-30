# getfunctionbytecode

Returns the Luau bytecode of one function as a binary string. Disassemblers and decompilers use it when there is no script object for the code.

**Extended** | [Closures](../README.md#closures) | Also named `get_function_bytecode`, `dumpbytecode`, `dumpfunction`

## Syntax

```luau
getfunctionbytecode(Target: (...any) -> ...any): string
```

## Example

```luau
local function Greet()
    return "Hello from bytecode"
end

local Data = getfunctionbytecode(Greet)

print(type(Data)) --> string
print(string.find(Data, "Hello from bytecode", 1, true) ~= nil) --> true
print(pcall(getfunctionbytecode, string.rep) == false) --> true
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Target` | `(...any) -> ...any` | A Luau function |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Bytecode` | `string` | Binary data that can contain zero bytes. The first byte is the version of the bytecode format. |

## Behavior

- The data holds the function and its nested functions. It does not hold other functions of the same script.
- The same function gives the same data. A function with other code gives other data.
- The string constants of the function are readable in the data.
- Upvalue values are not in the data.

It is not defined if the data is equal to a part of `getscriptbytecode`, or if it changes after the first run. Some executors give the opcodes of the client, and some give the standard opcodes.

## Errors

| When | What happens |
| --- | --- |
| `Target` is a C function | An error |
| `Target` is not a function | An error |

## How to build it

Luau does not keep the bytecode after the load. Write the `Proto` back into the format that `luau_load` reads: the version byte, the types version, the string table, the names of the userdata types (types version 3), each proto, and the index of the main proto.

- **Return all bytes.** Use `lua_pushlstring`. `lua_pushstring` stops at the first zero byte.
- **One function only.** Start with `cl->l.p`, add the protos in its `p` array, and make a new string table. Children come before their parent.
- **String lengths.** The table has a varint length before each string. Use `TString.len`.
- **Size of each proto.** Since bytecode version 12, a varint with the size in bytes comes before each proto, and a reader skips data that it does not know. If you write version 12 or newer, write this size too.
- **Inline caches.** The VM writes cache slots into the C operand of `GETGLOBAL`, `GETTABLEKS`, `NAMECALL` and similar instructions. Clear them if you want stable output.
- **Direct userdata access.** `luau_load` can replace `GETTABLEKS`, `SETTABLEKS` and `NAMECALL` with `GETUDATAKS`, `SETUDATAKS` and `NAMECALLUDATA`. These keep their cache slot in the upper 16 bits of the AUX word. Write the first instruction again and clear these bits, or `luau_load` cannot read the constant index.
- **Errors.** Data that starts with byte 0 is an error message of the compiler. Raise it as an error.

In the finalUNC lobby, ten functions of the game each contain one word, and the server picks their order for each player. finalUNC reads the words from your bytecode, and the server says if they are right. In other games, the check looks for the text of a function in the default camera scripts of Roblox.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"getfunctionbytecode"}}
```

**Core checks (5)**

<details>
<summary>returns binary data</summary>

**Expected:** a string of more than 8 bytes for a small function

**How to fix:** Serialize the proto and return it with lua\_pushlstring. lua\_pushstring stops at the first zero byte

</details>
<details>
<summary>depends on the function</summary>

**Expected:** one function gives the same bytes twice, and a function with other code gives other bytes

**How to fix:** Read the proto of the function that you get as the argument. Do not return the bytecode of the calling script or a fixed string

</details>
<details>
<summary>contains the strings of the function</summary>

**Expected:** a text that a function stores is in the data, although the function returns nothing and never runs

**How to fix:** Serialize the arrays code and k of the Proto, and write the string table: a count, then for each string its length as a varint and its bytes. Return the data as it is, without encryption or encoding. Never call the function to find out what it does

</details>
<details>
<summary>reads functions of the game</summary>

**Expected:** the bytecode of ten functions of the lobby has the ten words that the server put into them. In other games, the bytecode of a default function of Roblox has its text

**How to fix:** Serialize the Proto of the function that you get. Saved source or saved bytecode of the scripts that you compiled has nothing about a function of the game

</details>
<details>
<summary>refuses a C function</summary>

**Expected:** string.rep raises an error

**How to fix:** Check isC on the closure and call luaL\_argerror. A C function has no bytecode

</details>

**Edge cases (5)**

<details>
<summary>contains only this function</summary>

**Expected:** the string of another function in the same script is not in the data

**How to fix:** Write only the proto of the target and its children, with a new string table. Do not return the bytecode of the whole script

</details>
<details>
<summary>contains the nested functions</summary>

**Expected:** the string of a nested function is in the data of the outer function

**How to fix:** Write each proto in the p array too, and put the children before their parent

</details>
<details>
<summary>keeps a string with a zero byte</summary>

**Expected:** a string constant with a zero byte in it is complete

**How to fix:** Write the len field of the TString and that many bytes. strlen gives a length that is too small

</details>
<details>
<summary>starts with a Luau version</summary>

**Expected:** the first byte is a bytecode version from 3 to 31. Luau 0.751 reads the versions 3 to 14, and the rest is for later versions

**How to fix:** Write the version byte first. Byte 0 marks the error text of the compiler, which you must raise with luaL\_error. Other values mean that this is not Luau bytecode

</details>
<details>
<summary>refuses a value that is not a function</summary>

**Expected:** a number and a table raise an error

**How to fix:** Check the argument with luaL\_checktype(L, 1, LUA\_TFUNCTION)

</details>
<!-- checks:end -->

## See also

- [`getfunctionhash`](getfunctionhash.md): returns a SHA-384 hash of the instructions and the constants of a Luau function, as hex text
- [`getscriptbytecode`](../Scripts/getscriptbytecode.md): returns the compiled bytecode of a script as a binary string
- [`decompile`](../Scripts/decompile.md): rebuilds readable Luau source from the bytecode of a script

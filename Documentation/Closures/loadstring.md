# loadstring

Compiles Luau source text into a function. Almost every script starts with it, because hubs download their code as text.

**Standard** | [Closures](../README.md#closures) | Also named `load_string`

## Syntax

```luau
loadstring(Source: string, ChunkName: string?): (((...any) -> ...any)?, string?)
```

## Example

```luau
local Add = loadstring("local A, B = ... return A + B")

print(Add(2, 3)) --> 5

local Function, Problem = loadstring("local = 5", "Settings")

print(Function) --> nil
print(string.find(Problem, "Settings", 1, true) ~= nil) --> true
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Source` | `string` | Luau source text |
| `ChunkName` | `string?` | The name of the source in error messages and in `debug.info`. The default is different in each executor. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Function` | `((...any) -> ...any)?` | The compiled function, or `nil` if the source is bad |
| `Problem` | `string?` | The error message if the source is bad |

## Behavior

- `loadstring` does not run the source. The source runs when you call the function.
- The arguments of the call are in `...` in the source.
- The source uses the global environment of the caller. A global that it sets is visible to the caller.
- `setfenv` changes the environment of the function.
- Luau shows the chunk name as `[string "Name"]`. If the name starts with `=` or `@`, Luau shows only the rest of the name.
- The function is a normal Luau function. It runs on the thread of its caller and can yield.
- Bytecode is not accepted.
- The compiler follows a comment such as `--!optimize 2` in the first lines of the source.

## Errors

| When | What happens |
| --- | --- |
| `Source` has a syntax error | No error. The results are `nil` and the message. |
| `Source` is not a string | An error, or `nil` and a message |
| The code itself fails | An error when you call the function |

## How to build it

Call `luau_compile` on the source and `luau_load` on the result. Do both on the thread of the caller.

- **Return the error.** If `luau_load` does not return 0, the message is on the stack. Push `nil`, move it below the message, and return 2.
- **Always compile.** Never give the input to `luau_load` because it looks like bytecode. The VM does not verify bytecode, so crafted data can read and write memory of the client.
- **Handle both kinds of error.** Bad syntax gives `ParseErrors`, and a limit, such as more than 200 locals, gives `CompileError`. `luau_compile` and `Luau::compile` catch both and return data with the version byte 0. `Luau::compileOrThrow` does not catch them.
- **Turn the safe environment off.** Call `lua_setsafeenv(L, LUA_GLOBALSINDEX, false)`. If not, the VM can use a fast builtin or a saved import in place of a function that a script changed.
- **Use the correct length.** Take it from `luaL_checklstring`.
- **Update the compiler.** New syntax needs a new Luau release. Check the opcode encoding of the client after each update.

- **Turn on the released syntax.** `if local` and `while local` work in Roblox since December 2, 2026. In the open source release, the flags `LuauExperimentalIfLocalSyntax` and `LuauExperimentalWhileLocalSyntax` are off. Use release 0.746 or newer and set both to true.

finalUNC skips the checks for explicit type arguments (Luau 0.714, March 2026) and for `if local` if the compiler does not know this syntax. An older compiler does not lower the score there.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"loadstring"}}
```

**Core checks (6)**

<details>
<summary>makes a function that runs the source</summary>

**Expected:** the function runs the source, takes its arguments from ... and returns all values

**How to fix:** Compile the source with luau\_compile, load it with luau\_load, and return the closure without calling it

</details>
<details>
<summary>returns nil and a message for bad source</summary>

**Expected:** bad source raises no error. The results are nil and a message with the chunk name

**How to fix:** Check the status of luau\_load. If it is not 0, push nil, put it below the message and return 2 values. Do not call lua\_error

</details>
<details>
<summary>uses the globals of the caller</summary>

**Expected:** the source sees game, and the caller sees a global that the source sets

**How to fix:** Give the new closure the globals of the calling thread (L-\>gt). Do not make a private environment for it

</details>
<details>
<summary>refuses bytecode</summary>

**Expected:** compiled bytecode gives nil and a message, or an error, but never a function

**How to fix:** Send every input through the compiler. Do not look at the first byte to find bytecode, because crafted bytecode can take control of the client

</details>
<details>
<summary>knows the common Luau syntax</summary>

**Expected:** +=, //, continue, if expressions, string interpolation and loops over tables compile and give the correct value

**How to fix:** Update the Luau compiler library in the executor. A Lua 5.1 compiler does not know this syntax

</details>
<details>
<summary>new code gives the right number</summary>

**Expected:** a chunk with a loop, a function and random numbers returns the number that the same steps give anywhere else

**How to fix:** Compile the text of this call and run it. A result that you keep from an earlier call is wrong for new numbers

</details>

**Edge cases (13)**

<details>
<summary>knows types, attributes and new literals</summary>

**Expected:** type annotations, type functions, @native, binary numbers and all escapes compile and give the correct value

**How to fix:** Update the Luau compiler library in the executor. All of this syntax is in Luau since release 0.655 of December 2024

</details>
<details>
<summary>knows const</summary>

**Expected:** const A = 2 and const function compile, and a new value for a const is a compile error

**How to fix:** Update the Luau compiler library in the executor to release 0.727 of June 2026 or newer. Roblox uses this syntax too

</details>
<details>
<summary>knows if local and while local</summary>

**Expected:** a variable in the condition of if and while compiles, has the correct scope and is new in each round. A write to an if const variable is a compile error

**How to fix:** Update the Luau compiler library in the executor to release 0.746 or newer, and turn on the flags LuauExperimentalIfLocalSyntax and LuauExperimentalWhileLocalSyntax. The open source release has both off. An executor without this syntax skips the check

</details>
<details>
<summary>knows attributes with parameters</summary>

**Expected:** @\[deprecated {...}\] before a function compiles

**How to fix:** Update the Luau compiler library in the executor. Luau has this syntax since release 0.698 of October 2025

</details>
<details>
<summary>knows explicit type arguments</summary>

**Expected:** a call such as F\<\<number\>\>(8) compiles

**How to fix:** Update the Luau compiler library in the executor to release 0.714 or newer. An executor with an older compiler skips this check

</details>
<details>
<summary>uses the chunk name and the lines</summary>

**Expected:** compile errors, runtime errors and debug.info give the chunk name, and errors give the correct line

**How to fix:** Give the second argument to luau\_load as the chunk name. Luau writes \[string "Name"\], or only Name if the chunk name starts with = or @

</details>
<details>
<summary>reports the limits of the compiler</summary>

**Expected:** too many locals, too many arguments and too many brackets give nil and a message

**How to fix:** Call luau\_compile or Luau::compile. Both return each error as data with version byte 0, and luau\_load turns it into a message. If you call Luau::compileOrThrow, catch CompileError and not only ParseErrors

</details>
<details>
<summary>follows setfenv</summary>

**Expected:** after setfenv, globals and library functions come from the new environment

**How to fix:** Return the closure from luau\_load itself. setfenv changes the env field of the closure that it gets, so a wrapper around the real function keeps the old globals. setfenv also turns safeenv off for the new table, so do not turn it on again

</details>
<details>
<summary>makes a new Luau function that can yield</summary>

**Expected:** each call gives a new Luau function, which runs on the thread of its caller and can yield

**How to fix:** Return the closure from luau\_load itself. A C function around it, or a new thread for each call, breaks yields and coroutine.running

</details>
<details>
<summary>the new function has the rights of your script</summary>

**Expected:** a loaded function can read the name of a child of CoreGui, when your script can do it

**How to fix:** Roblox checks the capabilities of the running function and not only the identity of the thread. Give each Proto of the new function, also the nested ones, the same capabilities as your main script

</details>
<details>
<summary>follows --!optimize</summary>

**Expected:** with --!optimize 0 an inner function without upvalues is a new one each time, with 1 it is the same one, and with 2 a small local function is also built into its caller

**How to fix:** Give the source to the compiler without a change. Luau reads the comment itself, and it comes before the optimizationLevel of your CompileOptions. Do not remove comments, and do not put code in front of the first line

</details>
<details>
<summary>accepts unusual but valid source</summary>

**Expected:** an empty string, a comment, Windows line ends, UTF-8 characters and a string of one megabyte all compile

**How to fix:** Give the full length from luaL\_checklstring to the compiler. Do not refuse an empty string, do not change the bytes, and do not copy into a buffer of fixed size

</details>
<details>
<summary>makes no function from another type</summary>

**Expected:** nil, a table and a function give an error, or nil and a message

**How to fix:** Check the first argument with luaL\_checklstring before you compile

</details>
<!-- checks:end -->

## See also

- [`loadfile`](../Filesystem/loadfile.md): compiles a Luau file and returns it as a function, without running it
- [`getgenv`](../Environment/getgenv.md): returns the global table that all scripts and threads of the executor share
- [`getfunctionbytecode`](getfunctionbytecode.md): returns the Luau bytecode of a function as a binary string

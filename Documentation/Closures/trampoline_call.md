# trampoline_call

Calls a function with a call stack and a thread context that you choose. Use it for functions of the game that check who calls them.

**Standard** | [Closures](../README.md#closures) | Also named `trampolinecall`

## Syntax

```luau
trampoline_call(Target: (...any) -> ...any, CallStack: {{func: (...any) -> ...any, currentline: number}}, ThreadOptions: {script: Instance?, identity: number?, env: {[any]: any}?, thread: thread?}, ...: any): (boolean, ...any)
```

## Example

```luau
local function FakeCaller()
end

local Success, Name, Line = trampoline_call(function()
    return debug.info(2, "nl")
end, {
    {
        func = FakeCaller,
        currentline = 100
    }
}, {})

print(Success, Name, Line) --> true FakeCaller 100
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Target` | `(...any) -> ...any` | The function to call. Luau functions and C functions work. |
| `CallStack` | `{{func: (...any) -> ...any, currentline: number}}` | The callers that `Target` sees. The first entry is the direct caller. Use `{}` for none. |
| `ThreadOptions` | table | The context of the call. Use `{}` for the normal context. |
| `...` | `any` | The arguments for `Target` |

Fields of `ThreadOptions`, all optional:

| Field | Type | Meaning |
| --- | --- | --- |
| `script` | `Instance?` | The script that `getcallingscript` gives in `Target` |
| `identity` | `number?` | The thread identity in `Target` |
| `env` | `{[any]: any}?` | The global table of the thread, which `getfenv(0)` gives |
| `thread` | `thread?` | The thread that `coroutine.running` gives. Do not combine it with the other fields, because some executors then ignore them. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Success` | `boolean` | `true` if `Target` ended without an error |
| `...` | `...any` | All results of `Target`, or the error value |

## Behavior

- In `Target`, level 1 is `Target`, level 2 is the first entry and level 3 is the second entry.
- The functions in `CallStack` are only shown. They do not run.
- The identity and the other options apply only to this call. The caller keeps its own context, also after an error.
- With `thread`, `Target` runs as if that thread called it. The body of the thread does not run, and the thread stays suspended.
- `env` changes the thread, not the function. A Luau function reads its globals from its own environment, so `env` does not change the globals of `Target`.

Wave does not need any field of an entry and makes up a function for an entry without `func`. Volt and Lynx raise an error, and finalUNC accepts both.

Executors differ on yields in `Target`, on the line that is shown for a C function in `CallStack`, and on whether the real callers follow after the fake ones.

## Errors

| When | What happens |
| --- | --- |
| `Target` is not a function | An error, not `false` |
| `CallStack` or `ThreadOptions` is missing | An error, not `false` |
| A field of an entry has a wrong type | An error, not `false` |
| An entry in `CallStack` is empty | An error on Volt and Lynx |
| `Target` raises an error | No error. The results are `false` and the error value. |

## How to build it

Run the call on a separate `lua_State`, so the real stack stays safe. Give that thread the identity, the script and `gt` from the options.

1. Check all arguments and all entries first. An error in the middle must not leave frames behind.
2. For each entry, from the last to the first, push the closure and a `CallInfo`. Set `ci->func` to the closure, `ci->p` to its proto, and `ci->savedpc` to an instruction that gives the wanted line. The line often does not exist in the proto, so filter the result of `luaG_getline` for these frames.
3. Call `Target` with `lua_pcall` and `LUA_MULTRET`. Move the results to the caller with `lua_xmove`.
4. Remove the frames and restore the old context for both results.

`Target` asks the `debug.info` of a game script who called it, because that is what a function of the game does. The name, the line and the function itself must be those of the entry. A new Luau function with the same name is another function.

> [!WARNING]
> Common mistakes:
>
> - The function is only `pcall(Target, ...)`.
> - The entries are in the wrong order.
> - The identity stays changed after an error.
> - The error value becomes a string.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"trampoline_call"}}
```

**Core checks (3)**

<details>
<summary>returns true and all results</summary>

**Expected:** true and then each result, with nil in the middle and at the end

**How to fix:** Pass the extra arguments with their real count, call with LUA\_MULTRET, and put true in front of the results

</details>
<details>
<summary>shows the fake caller</summary>

**Expected:** in the function, debug.info(2, "nlf") of a game script gives the name, the line and the function of the first entry

**How to fix:** Push a CallInfo for the entry before you call the function, set its func to the closure of the entry, and make its savedpc give the line in currentline. A plain pcall shows the real caller, and a new function with the same name is not the function of the entry

</details>
<details>
<summary>returns false and the error</summary>

**Expected:** an error in the function gives false and the same error value, a table or a string

**How to fix:** Run the function with lua\_pcall and return the error object from the stack. Do not raise it again and do not turn it into a string

</details>

**Edge cases (9)**

<details>
<summary>keeps the order of the callers</summary>

**Expected:** the first entry is at level 2 and the second entry is at level 3

**How to fix:** The first entry is the direct caller. Push the CallInfo entries from the last entry to the first

</details>
<details>
<summary>the fake caller is only shown</summary>

**Expected:** the function of the entry never runs

**How to fix:** Set ci-\>func to the closure of the entry. Do not call it to get it on the stack

</details>
<details>
<summary>calls C functions</summary>

**Expected:** math.abs with -5 gives true and 5

**How to fix:** Use the normal call path of the VM for the function. Code that reads l.p breaks with a C closure

</details>
<details>
<summary>uses the identity only for the call</summary>

**Expected:** the function sees the identity from the options, and the caller keeps its own, also after an error

**How to fix:** Set the identity on the thread of the call. If you use the current thread, save the old identity and write it back after lua\_pcall, for both results

</details>
<details>
<summary>sets the thread environment</summary>

**Expected:** getfenv(0) in the function gives the table from the env option

**How to fix:** Write the table to L-\>gt of the thread that runs the function. Do not change env of the function itself, because other callers use it too

</details>
<details>
<summary>sets the calling script</summary>

**Expected:** getcallingscript in the function gives the script from the options

**How to fix:** Write the script to the extra space of the thread that runs the function, where getcallingscript reads it

</details>
<details>
<summary>uses the given thread</summary>

**Expected:** coroutine.running() in the function gives the thread from the options, and the body of that thread does not run

**How to fix:** Call the function on the lua\_State of the thread and put its stack and status back after the call. Do not resume it

</details>
<details>
<summary>rejects bad arguments</summary>

**Expected:** a missing function, a missing call stack, a number as an entry and an identity that is a string raise an error

**How to fix:** Check the function, both tables and each field before you change the stack, and use luaL\_error. Do not return false, because false means that the function itself failed

</details>
<details>
<summary>works after 50 bad calls</summary>

**Expected:** a normal call still gives its results after 50 calls with a number as an entry

**How to fix:** Check all entries before you push the first fake CallInfo. An error in the middle leaves frames on the stack

</details>
<!-- checks:end -->

## See also

- [`setstackhidden`](setstackhidden.md): hides a function from the call stack, so stack functions skip it
- [`debug.getcallstack`](../Debug/debug.getcallstack.md): returns the functions that run now, from the inner one to the outer one
- [`setthreadidentity`](../Reflection/setthreadidentity.md): sets the identity of the running thread and the capabilities that belong to it

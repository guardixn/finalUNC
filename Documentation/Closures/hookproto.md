# hookproto

Replaces the code of a nested Luau function. The change reaches every closure that comes from this function, also when the game makes a new closure for each call.

**Optional** | [Closures](../README.md#closures) | Also named `hook_proto`

## Syntax

```luau
hookproto(Proto: ProtoProxy | (...any) -> ...any, Hook: (...any) -> ...any): ()
```

## Example

```luau
local function MakeCounter(Start)
    return function(Step)
        return Start + Step
    end
end

local Counter = MakeCounter(10)
local Proto = debug.getproto(MakeCounter, 1)

hookproto(Proto, function(Step)
    return `hooked with {Step}`
end)

print(Counter(1)) --> hooked with 1
print(MakeCounter(20)(2)) --> hooked with 2

restoreproto(Proto)
print(Counter(1)) --> 11
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Proto` | `ProtoProxy` or `(...any) -> ...any` | The handle from `debug.getproto` or `debug.getprotos` |
| `Hook` | `(...any) -> ...any` | A Luau function without upvalues |

## Returns

Nothing. There is no original to call. Use [`restoreproto`](restoreproto.md) to go back.

## Behavior

- A closure that is made after the call runs the code of the hook.
- A closure from before the call also runs the code of the hook. Volt and Saiko document this. Madium shows only new closures.
- The hook gets the arguments of the call. It can have a different number of parameters than the original.
- Other nested functions of the same outer function do not change.
- The hook must have no upvalues. It can use globals and its own locals.
- A second hook on the same function replaces the first one in Volt and Saiko. Synapse V3 permits only one hook. finalUNC accepts both.

## Errors

| When | What happens |
| --- | --- |
| `Proto` is not a proto | An error |
| `Hook` is a C function | An error |
| `Hook` has upvalues | An error on Volt, Saiko and Athena |
| `Proto` already has a hook | An error on Athena. Other executors replace the hook. |

## How to build it

Each Luau closure points to a `Proto`. All closures of one function share it, so you must patch the `Proto` object itself.

- **Fields to replace together:** `code`, `codeentry`, `k`, `p`, `sizecode`, `sizek`, `sizep`, `numparams`, `is_vararg`, `maxstacksize` and the line data. In new Luau versions also `feedbackvec` and `feedbackvecsize`, which the instruction `CALLFB` uses. Save the old values first.
- **Keep `nups`.** The upvalue references are in the closures. That is why the hook must have no upvalues.
- **Do not replace the child pointer in the outer proto.** That change misses all closures that exist. It also misses functions that Luau shares through `DUPCLOSURE`.
- **Update `stacksize`.** Each `Closure` has its own copy of `maxstacksize`. If the hook needs more registers, an old closure writes outside its frame. Walk the heap and update this byte.
- **Keep the hook alive.** The target now uses arrays that the proto of the hook owns. Hold a reference in the registry, and swap the arrays back before one of the protos is freed. Without this, the client crashes in a later garbage collection.
- **Inlined calls.** A caller that already inlined the proto does not see your change, because `CMPPROTO` compares only `Proto::funid`. Give the changed proto a new `funid` from `global_State.lastprotoid`. Roblox has not turned on the inliner at run time yet (the flag `LuauRuntimeFeedback`), so this is for later.
- **Other versions of the code.** For a function with `@native`, clear `execdata` and `exectarget`, and set `codeentry` to `code`. If the field `optimized` is set, the VM switches the closures to that second proto, so patch it too.

> [!NOTE]
> The two checks for a larger hook and for garbage collection can crash the client if this is wrong. They run only with `Crash = true`. The second one also needs `loadstring`, because the proto of a function in the script itself is never collected.

In the finalUNC lobby, the hook goes into a function of the game. A script of the game calls it, and the server says if the script got the text of the hook. In other games, the hook goes into the inner function of `FlagUtil.getUserFlag`, a default script of Roblox.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"hookproto"}}
```

**Core checks (3)**

<details>
<summary>new closures run the hook</summary>

**Expected:** a closure that is made after the hook runs the code of the hook with the arguments of the call

**How to fix:** Copy code, codeentry, k, p, sizecode, sizek, sizep, numparams, is\_vararg, maxstacksize and the line data from the proto of the hook into the target proto. New Luau versions also need feedbackvec and feedbackvecsize, because the instruction CALLFB uses them

</details>
<details>
<summary>changes a function of the game</summary>

**Expected:** a script of the lobby calls its own nested function and tells the server which text it got: the text of the hook, and the old text after restoreproto. In other games, a default function of Roblox gives the text of the hook

**How to fix:** Read and write the Proto object that all closures share. A copy of the proto, or code that you add when a script is compiled, does not reach the scripts of the game

</details>
<details>
<summary>leaves the other nested functions alone</summary>

**Expected:** a second nested function of the same outer function still runs its own code

**How to fix:** Change only the proto that the handle stands for. Do not change the child list or the code of the outer proto

</details>

**Edge cases (8)**

<details>
<summary>existing closures run the hook</summary>

**Expected:** a closure from before the hook also runs the code of the hook

**How to fix:** Patch the fields inside the Proto object. A new pointer in the p array of the outer proto changes only the closures that are made later

</details>
<details>
<summary>the hook can have other parameters</summary>

**Expected:** a hook with ... gets every argument of the call, also when the original has two parameters

**How to fix:** Move numparams and is\_vararg together with the code. The VM reads them from the proto when it makes the call frame

</details>
<details>
<summary>the hook keeps its constants and nested functions</summary>

**Expected:** a hook that makes its own nested function and uses text works in the target

**How to fix:** Replace k and p together with code. Instructions such as LOADK and NEWCLOSURE hold indexes into these arrays

</details>
<details>
<summary>a second hook is active or refused</summary>

**Expected:** the second hook replaces the first, or the call raises an error and the first hook stays

**How to fix:** Save the original fields only on the first hook. For a second hook, write the new fields or raise an error, but do not change half of them

</details>
<details>
<summary>refuses a C function as the hook</summary>

**Expected:** string.rep as the hook raises an error, and the nested function still works

**How to fix:** A C closure has no proto to copy from. Check isC on the hook and raise an error before you read l.p

</details>
<details>
<summary>refuses a value that is not a proto</summary>

**Expected:** a number in place of the proto raises an error

**How to fix:** Check the type of the first argument before you read a proto pointer from it

</details>
<details>
<summary>an existing closure can run a larger hook</summary>

**Expected:** a closure from before the hook gives all 60 results of a hook that needs more registers

**How to fix:** Each Closure has its own copy of maxstacksize in stacksize. Set it on every living closure of the proto, or the hook writes outside its stack frame

</details>
<details>
<summary>the hook stays alive</summary>

**Expected:** a hook from loadstring still works after a garbage collection, although no script holds it

**How to fix:** The target proto now uses arrays that belong to the proto of the hook. Keep the hook in the registry until restoreproto swaps the arrays back

</details>
<!-- checks:end -->

## See also

- [`restoreproto`](restoreproto.md): puts back the original code of a nested function that hookproto changed
- [`isprotohooked`](isprotohooked.md): tells if the code of a nested function is replaced by hookproto
- [`hookfunction`](hookfunction.md): replaces the behavior of a function for every caller, and returns a function that still runs the old behavior
- [`debug.getproto`](../Debug/debug.getproto.md): returns a function that is defined inside another function

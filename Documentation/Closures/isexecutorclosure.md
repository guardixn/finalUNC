# isexecutorclosure

Tells whether a function belongs to the executor or to one of its scripts. Scripts use it to skip their own functions when they search the memory for functions of the game.

**Standard** | Closures | Also named `checkclosure`, `isourclosure`, `isexploitfunction`

## Syntax

```luau
isexecutorclosure(Target: (...any) -> ...any): boolean
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Target` | `(...any) -> ...any` | The function to check |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `IsYours` | `boolean` | `true` if the function belongs to the executor, `false` if it belongs to Roblox or to the game |

## Behavior

- `true` for functions of your script, for results of `newcclosure`, `loadstring` and `getscriptclosure`, and for functions that the executor adds.
- `false` for Roblox functions such as `math.abs` or `game.GetService`, and for functions of the scripts of the game.
- The chunk name and the environment of the function do not change the result.

Wave gives `false` for results of `getscriptclosure`. The sUNC docs name them as closures of the executor, so finalUNC expects `true`.

Executors differ for results of `coroutine.wrap`, for copies of native functions, for hooked native functions and for Roblox globals that the executor replaced.

## Errors

| When | What happens |
| --- | --- |
| `Target` is not a function | An error, or `false` on Athena |

## Example

```luau
print(isexecutorclosure(isexecutorclosure)) --> true
print(isexecutorclosure(function() end)) --> true
print(isexecutorclosure(math.abs)) --> false
```

## Notes for executor developers

- Luau functions: put each proto in a set when you load bytecode. Walk through `p->p` and add all child protos too, because each inner function has its own proto. The closure check then looks for `l.p` in the set. Remove a proto from the set when the collector frees it, because a new proto can get the same address.
- C functions: keep a set of the closures that you register and of the wrappers from `newcclosure`. You can also check that `c.f` points into your own module.
- An unknown C closure belongs to the engine. Return `false` for it.

> [!WARNING]
> Common mistakes:
>
> - Each Luau function counts as yours.
> - The function compares `getfenv(Target)` with `getgenv()`, which breaks after `setfenv`. finalUNC asks about a function of your script with an empty environment, and in the lobby also about one of the game.
> - The function compares chunk names, although a script can give `loadstring` any name. finalUNC loads a chunk with the name of a real game script and asks about both functions.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| true for a function of the script | Core | true for a Luau function that this script made | Mark each proto when you load a script of the executor, and read the mark from l.p |
| true for newcclosure functions | Core | true for a function that newcclosure returned | A wrapper is a C closure without a proto. Look for it in the wrapper map, or compare c.f with your handler |
| true for executor functions | Core | true for isexecutorclosure itself | Put each native function that you register in the set of executor closures, or check that c.f points into your own module |
| false for native functions | Core | false for math.abs, string.len and the engine method game.GetService | Return true only for closures that you know. If each unknown C closure counts as yours, engine methods give a wrong result |
| false for functions of the game | Core | false for a Luau function that a script of the game made | Do not return true for each Luau function. Read the mark of the proto that you set at load time |
| ignores the chunk name | Strict | true for a loadstring function and for the functions inside it, although the chunk has the name of a game script. The function of that game script still gives false | Mark the main proto and all child protos when you load the chunk. Do not compare source names, because a script can choose them |
| true for getscriptclosure functions | Strict | true for the function that getscriptclosure makes from a script of the game | getscriptclosure loads the bytecode again, so the new protos belong to the executor. Mark them like the protos of loadstring |
| ignores the environment | Strict | true for a function of the script after setfenv gave it an empty environment. In the finalUNC lobby, false for a function of the game with an empty environment | Do not compare getfenv(Target) with getgenv(). A script can change the environment of its functions |
| never true for other values | Strict | false or an error for nil, a number, a string and a table | Check the type before you read the closure. sUNC does not define the result, so luaL_checktype and a plain false are both correct |
<!-- checks:end -->

## See also

- [`checkcaller`](checkcaller.md): tells whether the current code runs on an executor thread, so a hook can separate your calls from game calls
- [`isnewcclosure`](isnewcclosure.md): tells whether newcclosure made the function
- [`getgc`](../Environment/getgc.md): returns a list of the live objects that the Luau garbage collector tracks
- [`isexecutorthread`](../Threads/isexecutorthread.md): tells if a thread belongs to the executor and not to a script of the game

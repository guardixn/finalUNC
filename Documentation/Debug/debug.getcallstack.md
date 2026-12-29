# debug.getcallstack

Returns the functions that run now, from the inner one to the outer one. A hook uses it to see who called the hooked function.

**Extended** | Debug | Also: `getcallstack`

## Syntax

```luau
debug.getcallstack(Thread: thread?): {{func: (...any) -> ...any, currentline: number?}}
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Thread` | thread? | Reads the stack of this thread. Without it, the current thread. Madium documents a start level here. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Stack` | {{[string]: any}} | A list. Entry 1 is the function that called `debug.getcallstack`, entry 2 is its caller, and so on. |

| Field of an entry | Type | Description |
| --- | --- | --- |
| `func` | function | The function at this level |
| `currentline` | number? | The line that runs now. `nil` or -1 for a C function. Madium uses the name `line`. |

## Behavior

- C functions such as `pcall` are in the list.
- A coroutine shows only its own functions.
- In a hook from `oth.hook`, which runs on its own thread, the list goes on with the thread that called the target.
- Lynx adds `name` and `source` to each entry.
- Hidden functions, from `setstackhidden`, are not in the list. Athena stops after 200 entries.

## Errors

Errors are not documented. Some executors refuse a thread as the argument.

## Example

```luau
local function Inner(...)
    local Stack = debug.getcallstack()

    print(debug.info(Stack[1].func, "n")) --> Inner
    print(debug.info(Stack[2].func, "n")) --> Outer

    return Stack
end

local function Outer(...)
    local Stack = Inner()

    return Stack
end

Outer()
```

## Notes for executor developers

1. For the current thread, start at level 1, because level 0 is your own C function. For another thread, start at level 0.
2. Go from `L->ci` down to `L->base_ci`. Read the function and the line with `lua_getinfo` and the options `lf`.
3. At the end of a hook thread, go on with the original thread of the hook.

**Common mistakes**

- Skipping C functions. The numbers then do not agree with `debug.info`.
- Making all entries first and storing them later. A deep recursion fills the C stack space.
- `linedefined` as the line of an entry.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| starts at the caller | Core | entry 1 is the function that calls debug.getcallstack, and entry 2 is the function that called it | Start at level 1, because level 0 is your own C function. Go from L->ci down to L->base_ci |
| entries have the running line | Strict | currentline of entry 1 is the line of the call | Call lua_getinfo with "l" and the level, and copy ar.currentline. Do not return linedefined |
| contains C functions | Strict | below pcall, entry 1 is the function, entry 2 is pcall without a line, and entry 3 is the function that called pcall | Add C frames too, but leave currentline empty for them, because they have no savedpc |
| coroutine has its own stack | Strict | in a new coroutine, the list has one entry, its body | Walk the CallInfo list of the thread that calls (L). Do not add the frames of the thread that resumed it |
| handles a deep recursion | Strict | 50 calls deep, entries 1 to 51 are all the recursive function | Do not stop after a fixed number of levels, and set each entry in the table before you make the next one |
| goes on through a hook of oth.hook | Strict | in a hook from oth.hook, the list has the hook and also the function that called the hooked target | The hook runs on its own thread, so L->ci ends at the hook. When you reach the end, continue with the thread that oth.get_original_thread gives |
| reads a suspended thread | Strict | if the executor accepts a thread, the list has the body of that thread and not the function that makes the call | Walk the CallInfo list of the given thread. Its level 0 can be the C function that yielded |
<!-- checks:end -->

## See also

- [`debug.info`](debug.info.md): one level
- [`oth.get_original_thread`](../Threads/oth.get_original_thread.md): the thread that called a hooked function
- [`setstackhidden`](../Closures/setstackhidden.md): removes a function from the list
- Volt docs: <https://volt.rs/docs/debug/getcallstack>
- Lynx docs: <https://getlynx.gg/docs/api/debug>

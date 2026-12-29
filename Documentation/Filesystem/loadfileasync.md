# loadfileasync

Does the work of `loadfile`, but only the calling thread waits while the file is read.

**Extended** | Filesystem

## Syntax

```luau
loadfileasync(Path: string): (((...any) -> ...any)?, string?)
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Path` | `string` | The Luau file to load. The path starts at the workspace folder |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Chunk` | `((...any) -> ...any)?` | The compiled function |
| `Problem` | `string?` | The message, if the file does not compile |

## Behavior

- The next line runs after the file is loaded.
- The file does not run until you call the function.
- The function receives its arguments in `...` and uses the global table of the executor.
- Errors arrive in the calling thread, so `pcall` catches them.

## Errors

| When | What happens |
| --- | --- |
| The file does not exist | An error. finalUNC also accepts `nil` |
| The file has a syntax error | `nil` and a message, or an error |
| The path leaves the workspace | An error |

## Example

```luau
writefile("example-add.lua", "local A, B = ... return A + B")

local Add = loadfileasync("example-add.lua")

print(Add(2, 3)) -- 5
delfile("example-add.lua")
```

## Notes for executor developers

Read the file on a worker, as in `readfileasync`. `luau_compile` needs no `lua_State`, so it can run there too. `luau_load` must run on the Luau thread.

> [!WARNING]
> Load the function into the thread that called `loadfileasync`. A thread of the scheduler has the globals of the game, and the file then sees no executor functions.

- For a syntax error, resume the caller with `nil` and the message.
- For a missing file, resume it with an error. If the worker only stops, the script waits forever.

## What finalUNC checks

These checks count only after Roblox has loaded a file that `writefile` made. See [how finalUNC proves that a file is real](getcustomasset.md#what-finalunc-checks).

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| function gets its arguments and returns the result | Core | a file with return 10 + ... gives 11 for the argument 1 and 15 for the argument 5 | Read the file on the worker thread, then compile and load it on the Luau thread, and resume the caller with the closure |
| does not run the file | Core | no line of the file runs before the script calls the returned function | Give the closure to the caller. Do not resume a new thread that runs it |
| file sees the executor globals | Core | the file can read a value from getgenv() by its global name | Load the closure in the thread that called loadfileasync. A scheduler thread has the globals of the game |
| missing file gives no function | Core | an error in the calling thread, or nil, if the file does not exist | Resume the waiting thread with the error (lua_resumeerror). If the worker only stops, the script waits forever |
| syntax error gives no function | Strict | nil and a message that is not empty, or an error, for a file that does not compile | luau_load returns 1 and leaves the message on the stack. Resume the caller with nil and this message |
<!-- checks:end -->

## See also

- [`loadfile`](loadfile.md): the same without a yield
- [`readfileasync`](readfileasync.md): reads a file in the same way
- [`dofile`](dofile.md): loads the file and runs it

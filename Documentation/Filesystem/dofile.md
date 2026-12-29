# dofile

Loads a Luau file from the workspace folder and runs it. Use it to start a script that you keep as a file.

**Standard** | Filesystem | Aliases: `runfile`, `dofileasync`

## Syntax

```luau
dofile(Path: string): ()
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Path` | `string` | The Luau file to run. The path starts at the workspace folder |

## Returns

Nothing that you can depend on. If you need the values of the file, use `loadfile(Path)()`.

## Behavior

- Each call reads the file and runs it again.
- The file uses the global table of the executor, and it can call `task.wait`.
- If the file has a syntax error, no line of it runs.
- UNC runs the file in a new thread, so it can still run after `dofile` returns. Other executors wait for it.
- Real documents `dofile` as another name of `loadfile`, which does not run the file. finalUNC follows UNC and counts this as wrong one time. The other checks are skipped then.

## Errors

| When | What happens |
| --- | --- |
| The file does not exist or has a syntax error | An error on most executors |
| The file raises an error while it runs | The error goes to the caller, or it shows only in the console |
| The path leaves the workspace | An error |

## Example

```luau
writefile("example-hello.lua", "getgenv().Greeting = 'hello'")
dofile("example-hello.lua")
task.wait()
print(getgenv().Greeting) -- hello
delfile("example-hello.lua")
```

## Notes for executor developers

Use the code of `loadfile`, then run the function one time. Two designs are correct:

- Run it in the thread of the caller, with a continuation so that the file can yield.
- Make a new thread with `lua_newthread` from the thread of the caller, move the function to it, and give it to the scheduler. It then has the same globals and the same identity.

> [!WARNING]
> A plain `lua_pcall` cannot yield. The file stops with `attempt to yield across metamethod/C-call boundary` as soon as it calls `task.wait`.

- Do not run the file once to look for errors and once more to run it.
- Do not keep compiled files in a table. After a change, the old code runs again.

## What finalUNC checks

These checks count only after Roblox has loaded a file that `writefile` made. See [how finalUNC proves that a file is real](getcustomasset.md#what-finalunc-checks).

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| runs the file one time | Core | one call runs the file exactly one time | After the load, call the closure or resume a thread with it. If the count is 2, the function runs the file once to look for errors and once more to run it |
| file sees the executor globals | Core | the file can read a value from getgenv() by its global name | Run the file in a thread with the global table of the executor. A new thread from the main state of the game has the globals of the game |
| runs again on each call | Strict | three calls run the file three times | Do not keep a list of files that already ran. That is the behavior of require |
| file with a syntax error does not run | Strict | if line 2 does not compile, line 1 does not run | Compile the complete file before you run it. Do not run it line by line, and do not run the part before the error |
| file can wait | Strict | a file that calls task.wait continues after it | Run the file in a thread that the task scheduler of Roblox can resume. lua_pcall from a C function without a continuation cannot yield |
| reads the file again on each call | Strict | after the file changes, the next call runs the new code | Do not keep the compiled file in a table with the path as the key |
<!-- checks:end -->

## See also

- [`loadfile`](loadfile.md): gives you the function, so you can pass arguments and read results
- [`loadstring`](../Closures/loadstring.md): runs source text that is not in a file
- [`writefile`](writefile.md): makes the file

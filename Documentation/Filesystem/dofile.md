# dofile

Loads a Luau file from the workspace folder and runs it. Use it to start a script that you keep as a file.

**Standard** | [Filesystem](../README.md#filesystem) | Also named `runfile`, `dofileasync`

## Syntax

```luau
dofile(Path: string): ()
```

## Example

```luau
writefile("example-hello.lua", "getgenv().Greeting = 'hello'")
dofile("example-hello.lua")
task.wait()
print(getgenv().Greeting) -- hello
delfile("example-hello.lua")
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

## How to build it

Use the code of `loadfile`, then run the function one time. Two designs are correct:

- Run it in the thread of the caller, with a continuation so that the file can yield.
- Make a new thread with `lua_newthread` from the thread of the caller, move the function to it, and give it to the scheduler. It then has the same globals and the same identity.

> [!WARNING]
> A plain `lua_pcall` cannot yield. The file stops with `attempt to yield across metamethod/C-call boundary` as soon as it calls `task.wait`.

- Do not run the file once to look for errors and once more to run it.
- Do not keep compiled files in a table. After a change, the old code runs again.

## What finalUNC checks

These checks count only after finalUNC has proven that the files are on the disk. See [how it proves this](getcustomasset.md#what-finalunc-checks).

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"dofile"}}
```

**Core checks (2)**

<details>
<summary>runs the file one time</summary>

**Expected:** one call runs the file exactly one time

**How to fix:** After the load, call the closure or resume a thread with it. If the count is 2, the function runs the file once to look for errors and once more to run it

</details>
<details>
<summary>file sees the executor globals</summary>

**Expected:** the file can read a value from getgenv() by its global name

**How to fix:** Run the file in a thread with the global table of the executor. A new thread from the main state of the game has the globals of the game

</details>

**Edge cases (6)**

<details>
<summary>runs again on each call</summary>

**Expected:** three calls run the file three times

**How to fix:** Do not keep a list of files that already ran. That is the behavior of require

</details>
<details>
<summary>file with a syntax error does not run</summary>

**Expected:** if line 2 does not compile, line 1 does not run

**How to fix:** Compile the complete file before you run it. Do not run it line by line, and do not run the part before the error

</details>
<details>
<summary>file can wait</summary>

**Expected:** a file that calls task.wait continues after it

**How to fix:** Run the file in a thread that the task scheduler of Roblox can resume. lua\_pcall from a C function without a continuation cannot yield

</details>
<details>
<summary>an error in the file reaches the caller</summary>

**Expected:** pcall around dofile gets the error of the file

**How to fix:** Call the loaded function on the thread of the caller with lua\_call. If you start it on a new thread, the error goes to the console and the script goes on as if the file worked

</details>
<details>
<summary>a missing file raises an error</summary>

**Expected:** dofile on a path that does not exist raises an error

**How to fix:** Check that the file opened before you compile. An empty text compiles without a problem, so the script never sees that its file is gone

</details>
<details>
<summary>reads the file again on each call</summary>

**Expected:** after the file changes, the next call runs the new code

**How to fix:** Do not keep the compiled file in a table with the path as the key

</details>
<!-- checks:end -->

## See also

- [`loadfile`](loadfile.md): gives you the function, so you can pass arguments and read results
- [`loadstring`](../Closures/loadstring.md): runs source text that is not in a file
- [`writefile`](writefile.md): makes the file

# getscriptthread

Returns the live thread that a running script uses. Use it to read the stack or the environment of the script.

**Extended** | [Scripts](../README.md#scripts)

## Syntax

```luau
getscriptthread(Script: BaseScript | ModuleScript): thread?
```

## Example

```luau
local Animate = game:GetService("Players").LocalPlayer.Character.Animate
local Thread = getscriptthread(Animate)

print(type(Thread), coroutine.status(Thread)) -- thread suspended
print(getscriptfromthread(Thread) == Animate) -- true
print(getscriptthread(Instance.new("LocalScript"))) -- nil
```

Do not resume, close or cancel this thread. The script then stops, or it continues at the wrong moment.

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Script` | `BaseScript \| ModuleScript` | The script whose thread you want |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Thread` | `thread?` | A thread of the script, or `nil` if it has none |

## Behavior

- `getscriptfromthread` on the result gives the script again.
- Repeated calls give the same thread, as long as the script runs in it.
- The global `script` of the script does not matter.
- Executors differ for a script with more than one thread. Most return the main thread. They also differ for a script that ended: `nil` or a dead thread.

## Errors

| When | What happens |
| --- | --- |
| The argument is an instance that is not a script | `nil` or an error |
| The argument is not an instance | An error |

## How to build it

Walk the threads of the global state and compare the script reference behind `lua_State.userdata` with argument 1. Prefer the main thread of the script.

> [!WARNING]
> Push the existing `lua_State`. A new thread from `lua_newthread` has the right type and the status `suspended`, but it runs nothing and belongs to no script.

- Do not search for an environment whose `script` field matches. Game code can change that field.
- Return `nil` if you find nothing. The thread of the caller is never a correct result.

## What finalUNC checks

The check looks at the functions on the stack of the thread. In the finalUNC lobby, one of them must have a global with a random text that only this script and the server know. In other games, a new thread with a false `script` global looks the same, so a passed check does not count there.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"getscriptthread"}}
```

**Core checks (3)**

<details>
<summary>returns the thread of a script that waits</summary>

**Expected:** a LocalScript that waits gives a thread with the status suspended

**How to fix:** Walk the threads of the global state and compare the script reference of each one with argument 1. Do not return the thread of the caller, which has the status running

</details>
<details>
<summary>the thread runs the code of the script</summary>

**Expected:** a function on the stack of the thread has the script as its script global. In the finalUNC lobby it also has a global that only this script and the server know

**How to fix:** Push the lua\_State that the engine made for the script. A new thread that you make has the right type and status, but it runs other code

</details>
<details>
<summary>the thread belongs to the script</summary>

**Expected:** getscriptfromthread on the result gives the same script

**How to fix:** Push the lua\_State of the script itself. A new thread that you make for the script has no script reference

</details>

**Edge cases (5)**

<details>
<summary>gives the same thread again</summary>

**Expected:** two calls on one script give the same thread

**How to fix:** Push the existing thread. Do not call lua\_newthread, because the caller then gets a thread that runs nothing

</details>
<details>
<summary>keeps two scripts apart</summary>

**Expected:** two running scripts give two different threads

**How to fix:** Compare the script pointer of each thread. Two scripts can have the same name and the same code

</details>
<details>
<summary>does not read the script global</summary>

**Expected:** the result does not change after the script sets its script global to nil

**How to fix:** Read the script reference in the data behind lua\_State.userdata. Do not search for an environment whose script field matches

</details>
<details>
<summary>a script that never ran has no thread</summary>

**Expected:** a LocalScript without code gives nil

**How to fix:** If no thread belongs to the script, return nil. Do not make a new thread and do not return the thread of the caller

</details>
<details>
<summary>rejects values that are not scripts</summary>

**Expected:** nil raises an error, and a Folder gives an error or nil

**How to fix:** Check that argument 1 is an Instance of a script class before you compare its pointer

</details>
<!-- checks:end -->

## See also

- [`getscriptfromthread`](getscriptfromthread.md): the other direction
- [`getrunningscripts`](getrunningscripts.md): finds the scripts that have a thread
- [`getallthreads`](../Threads/getallthreads.md): lists every thread
- [`runonthread`](../Threads/runonthread.md): runs code in the context of the thread
- [`gettenv`](../Environment/gettenv.md): reads the globals of the thread

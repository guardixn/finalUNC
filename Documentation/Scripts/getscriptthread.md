# getscriptthread

Returns the live thread that a running script uses. Use it to read the stack or the environment of the script.

**Extended** | Scripts

## Syntax

```luau
getscriptthread(Script: BaseScript | ModuleScript): thread?
```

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

## Example

```luau
local Animate = game:GetService("Players").LocalPlayer.Character.Animate
local Thread = getscriptthread(Animate)

print(type(Thread), coroutine.status(Thread)) -- thread suspended
print(getscriptfromthread(Thread) == Animate) -- true
print(getscriptthread(Instance.new("LocalScript"))) -- nil
```

Do not resume, close or cancel this thread. The script then stops, or it continues at the wrong moment.

## Notes for executor developers

Walk the threads of the global state and compare the script reference behind `lua_State.userdata` with argument 1. Prefer the main thread of the script.

> [!WARNING]
> Push the existing `lua_State`. A new thread from `lua_newthread` has the right type and the status `suspended`, but it runs nothing and belongs to no script.

- Do not search for an environment whose `script` field matches. Game code can change that field.
- Return `nil` if you find nothing. The thread of the caller is never a correct result.

## What finalUNC checks

The check looks at the functions on the stack of the thread. In the finalUNC lobby, one of them must have a global with a random text that only this script and the server know. In other games, a new thread with a false `script` global looks the same, so a passed check does not count there.

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| returns the thread of a script that waits | Core | a LocalScript that waits gives a thread with the status suspended | Walk the threads of the global state and compare the script reference of each one with argument 1. Do not return the thread of the caller, which has the status running |
| the thread runs the code of the script | Core | a function on the stack of the thread has the script as its script global. In the finalUNC lobby it also has a global that only this script and the server know | Push the lua_State that the engine made for the script. A new thread that you make has the right type and status, but it runs other code |
| the thread belongs to the script | Core | getscriptfromthread on the result gives the same script | Push the lua_State of the script itself. A new thread that you make for the script has no script reference |
| gives the same thread again | Strict | two calls on one script give the same thread | Push the existing thread. Do not call lua_newthread, because the caller then gets a thread that runs nothing |
| keeps two scripts apart | Strict | two running scripts give two different threads | Compare the script pointer of each thread. Two scripts can have the same name and the same code |
| does not read the script global | Strict | the result does not change after the script sets its script global to nil | Read the script reference in the data behind lua_State.userdata. Do not search for an environment whose script field matches |
| a script that never ran has no thread | Strict | a LocalScript without code gives nil | If no thread belongs to the script, return nil. Do not make a new thread and do not return the thread of the caller |
| rejects values that are not scripts | Strict | nil raises an error, and a Folder gives an error or nil | Check that argument 1 is an Instance of a script class before you compare its pointer |
<!-- checks:end -->

## See also

- [`getscriptfromthread`](getscriptfromthread.md): the other direction
- [`getrunningscripts`](getrunningscripts.md): finds the scripts that have a thread
- [`getallthreads`](../Threads/getallthreads.md): lists every thread
- [`runonthread`](../Threads/runonthread.md): runs code in the context of the thread
- [`gettenv`](../Environment/gettenv.md): reads the globals of the thread

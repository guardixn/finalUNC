# Hub start code works

A script hub starts in the same way almost every time: it loads a library, finds the executor functions, opens a window and reads its settings. This page tests these steps together, in code that `loadstring` loaded.

**Extended** | Compatibility | no global function

## Syntax

```luau
loadstring(game:HttpGet(Url))()
```

## Parameters

This entry tests how functions work together, so it has no parameters of its own.

## Returns

A hub library returns its functions. What finalUNC reads back in each step is in the table of checks.

## Behavior

| Step | What must be true |
| --- | --- |
| Find the game | `workspace.Parent == game`, and `game` is an Instance |
| Load a library | A chunk that a loaded chunk loads still finds each executor function as a plain global |
| Open a window | A ScreenGui goes into `gethui()` or CoreGui from a loaded chunk |
| Save the settings | One loaded chunk writes JSON, and the next one reads the same table |
| Find a running hub | A value in `shared` or `_G` is there for the next script |
| Start a thread | `task.spawn` and `coroutine.wrap` accept an executor function directly |

- finalUNC wrote the code for these steps. It downloads nothing here and only uses new objects and new files, which it removes.
- If a step needs a function that is missing or broken, its check is skipped. The page of that function reports it.

## Errors

The start code must run without an error. finalUNC shows the first error that it gets.

## Example

```luau
local Players = cloneref(game:GetService("Players"))
local HttpService = cloneref(game:GetService("HttpService"))
local Folder = "MyHub"
local File = `{Folder}/settings.json`

if not isfolder(Folder) then
    makefolder(Folder)
end

if not isfile(File) then
    writefile(File, HttpService:JSONEncode({Speed = 16}))
end

local Window = Instance.new("ScreenGui")

Window.Parent = gethui()

print(Players.LocalPlayer == game:GetService("Players").LocalPlayer) --> true
print(HttpService:JSONDecode(readfile(File)).Speed) --> 16
```

## Notes for executor developers

1. Give a chunk from `loadstring` the globals of the thread that calls it (`L->gt`), at each depth.
2. Give it the identity of that thread too. The window code needs it for CoreGui.
3. Finish the write before `writefile` returns.
4. Make `shared` and `_G` once for all scripts of the executor.
5. Take the arguments of an executor function from the calling `lua_State`. There is not always a Luau function below it on the stack.

> [!WARNING]
> Do not replace `game` with your own object to add `HttpGet`. Explorer scripts compare `game` with `workspace.Parent`, and Roblox methods do not accept a copy.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| game is the parent of workspace | Core | workspace.Parent is equal to game, and both are the Instance that game:GetService uses | Give scripts the real DataModel as the global game. If you must wrap it, for example to add HttpGet, add the method in __index and __namecall of the Instance metatable instead |
| a loaded library finds the executor functions | Core | a script that a loaded script loads with loadstring finds each executor function as a plain global | Let loadstring give the new closure the globals of the calling thread (L->gt). Do not start it with the globals of the game, and do not register functions only in the environment of the first chunk |
| a loaded library opens its window | Core | the usual code for a window runs in a loaded library, and the ScreenGui with its Frame has a parent after it | Run each loaded chunk with the identity of the script that loads it. The window code reads CoreGui or gethui, and both need the rights of the executor |
| settings are there at the next start | Core | one loaded script saves a table as JSON in its own folder, and the next one reads the same table from it | Write the file before writefile returns, and give each script the same workspace folder. A folder for each script or a write that ends later loses the settings of the user |
| two scripts meet in shared and _G | Strict | a function that one loaded script puts in shared and in _G is there for the next loaded script | Make one _G table and one shared table for all scripts of the executor, and keep them until the game closes. A new table for each script hides a running hub from its second start |
| a new thread can start with an executor function | Strict | coroutine.wrap(readfile) and task.spawn(writefile) work without a Luau function around them | Read the arguments and the globals from the lua_State that calls you, and do not need a Luau function below you on the call stack. Hubs pass executor functions directly to pcall, task.spawn and coroutine.wrap |
<!-- checks:end -->

## See also

- [loadstring](../Closures/loadstring.md): compiles source code
- [getgenv](../Environment/getgenv.md): the globals of all scripts
- [gethui](../Instances/gethui.md): the container for windows
- [Threads and signals keep their rights](Threads-and-signals-keep-their-rights.md): the rights of code that starts later

# getscriptclosure

Makes a new Luau function from the bytecode of a script. Tools use it to read the constants and inner functions of a script without a decompiler.

**Standard** | Scripts | Alias: `getscriptfunction`

## Syntax

```luau
getscriptclosure(Script: BaseScript | ModuleScript): ((...any) -> ...any)?
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Script` | `BaseScript \| ModuleScript` | The script to load |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Main` | `((...any) -> ...any)?` | The main function of the script as a new Luau closure, or `nil` if the script has no code |

## Behavior

- The script does not run until you call the function.
- It is not the function that the game runs. A hook on it changes nothing in the game.
- For a `ModuleScript`, each call of the function runs the code again and gives a new value. `require` gives the shared one.
- In the environment of the function, `script` is the script from argument 1. The globals of the game are available, and new globals stay in this function.
- A call repeats everything that the script does, such as connections and new instances. Be careful with it.

## Errors

| When | What happens |
| --- | --- |
| The script has no code | sUNC: the result is `nil`. Some executors raise an error |
| The argument is an instance that is not a script | `nil` or an error |
| The argument is not an instance | An error |

## Example

```luau
local Animate = game:GetService("Players").LocalPlayer.Character.Animate
local Main = getscriptclosure(Animate)

print(debug.info(Main, "s") ~= "[C]") -- true
print(Main == getscriptclosure(Animate)) -- false
print(getfenv(Main).script == Animate) -- true
```

## Notes for executor developers

1. Take the plain bytecode of the script.
2. Make a new table for the environment. Set `script` in it, and give it a metatable whose `__index` is the global table of the game.
3. Load the bytecode with `luau_load` and this table, and return the closure.

> [!WARNING]
> Do not use the global table of the executor. The game script would then see executor functions, and two scripts would share their globals.

- Do not use the environment that `getsenv` gives. A call of the function then changes the globals of the script that runs.
- A function that calls `require` is not a replacement. It has none of the constants of the script and gives the shared value.
- A search for the live closure in the garbage collector finds nothing for a script that never ran.
- `luau_load` does not verify the bytecode, so load only bytes that came from the engine.

## What finalUNC checks

In the finalUNC lobby, ten modules differ only in one word of an inner function, and only the server knows their order. `debug.getconstants` must show the words in the functions that come from `getscriptclosure`. In other games, finalUNC clones the default scripts `PlayerScriptsLoader` and `RbxCharacterSounds`, gives the clones random names, and looks for the text that only the code of each one has.

Another check needs no second function. It gives the closure a new environment with `setfenv` and calls it. The functions that the code makes must then have this environment.

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| returns a Luau function | Core | a module gives a function that is a Luau closure, not a C closure | Give the bytecode of the engine to luau_load and return the closure that it pushes. Do not wrap it in newcclosure |
| the function returns what the module returns | Core | a call of the function gives a table with the same content as require gives | Load the bytecode with the opcode encoding and the version of the client VM, and set an environment that reaches the game globals |
| the function does not use require | Core | a call of the function runs the code again, so its table is not the table that require gives | Do not return a function that calls require. Load the bytecode of the script into a new closure |
| the function has the constants of the script | Core | for copies of the default LocalScripts, all without a parent and with random names, debug.getconstants shows the text that only their own code has. In the finalUNC lobby these are ten modules, whose words are in an order that only the server knows | Return the main closure of the bytecode, not a wrapper around it. Tools read the constants of scripts through this function |
| the code runs in the environment of the function | Core | after setfenv with a new table, a call of the function makes all functions of the module in this table. In the finalUNC lobby the code also writes its global into it | Return the main closure itself. A Luau function around it, or around require, runs the code in another environment |
| accepts a LocalScript | Core | a LocalScript with code gives a function | The bytecode field has another offset in LocalScript than in ModuleScript. Select the offset by the class of the script |
| makes a new function for each call | Strict | two calls on one script give two different functions | Call luau_load each time. Do not cache the closure, and do not search the live closure in the garbage collector |
| sets the script global | Strict | in the environment of the function, script is the script from argument 1 | Make a new environment table for the closure and set its script field. A module that uses script.Parent fails without it |
| gives each function its own globals | Strict | a global that one function sets is not visible in the function of another script | Do not use the global table of the executor or of the game as the environment. Make a new table whose __index is the global table of the game |
| leaves the globals of the running script alone | Strict | the environment of the function is not the environment of the module that the game loaded | Do not reuse the environment that getsenv gives for the script. The new function runs the code again, and each global that it sets would change the running script |
| does not run the script | Strict | a module is not loaded after the call | Load the bytecode, but do not call the closure and do not call require |
| a script without code gives no function | Strict | a new LocalScript and a new ModuleScript give nil. An error is also accepted | If the script has no bytecode, return nil. Do not return an empty function, because the caller thinks that it is the script |
| rejects values that are not scripts | Strict | nil raises an error, and a Folder gives an error or nil | Check that argument 1 is an Instance of a script class before you read its bytecode field |
<!-- checks:end -->

## See also

- [`getscriptbytecode`](getscriptbytecode.md): gives the bytes
- [`debug.getconstants`](../Debug/debug.getconstants.md): reads the constants of the function
- [`debug.getprotos`](../Debug/debug.getprotos.md): reads its inner functions
- [`getsenv`](../Environment/getsenv.md): the globals of the script that runs
- [`require`](require.md): the shared value of a module

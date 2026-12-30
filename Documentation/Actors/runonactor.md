# runonactor

Runs Luau source in the Luau state of an Actor. An Actor has its own VM, so hooks, modules and upvalues from your script do not exist there. Use this function to put code where the scripts of the Actor run.

**Extended** | [Actors](../README.md#actors) | Also named `run_on_actor`, `actor.runonactor`, `syn.run_on_actor`

## Syntax

```luau
runonactor(Target: Actor, Source: string, ...: any): ()
```

## Example

```luau
local Id, Channel = createcommchannel()

Channel.Event:Connect(function(Text, Total)
    print(Text, Total) --> sum 6
end)

runonactor(getactors()[1], [[
    local Id, Numbers = ...
    local Total = 0

    for _, Value in Numbers do
        Total += Value
    end

    getcommchannel(Id):Fire("sum", Total)
]], Id, {1, 2, 3})
```

The game must have an Actor with a script in it.

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Target` | `Actor` | The Actor that runs the source |
| `Source` | `string` | Luau source. It must not be empty |
| `...` | `any` | Values that the source gets as its own `...` |

## Returns

Nothing. The results of the source are lost. Send a value back with [createcommchannel](createcommchannel.md) or an attribute.

## Behavior

- The source runs in the VM of the Actor. It does not see `shared`, `_G` or modules of the main state.
- The thread belongs to the Actor, so `task.desynchronize` works in it.
- Strings, numbers, booleans and `nil` keep their value and their position.
- An Instance arrives as the same Instance. A table arrives as a copy.
- Functions, threads and metatables cannot cross to another VM.
- The functions of the executor exist in the source, and `checkcaller()` is true there.
- An error in one source does not stop the next call.

Executors differ in these points, and none of them is a failure:

| Point | What differs |
| --- | --- |
| Start | The source runs at once or on a later step |
| Phase | The source starts in the serial or in the parallel phase. Call `task.synchronize` first if you need the serial phase |
| Extra values | Volcano passes only one, for a channel id. The checks with more values are skipped there |
| Inactive Actors | Volt needs an Actor in which a script already ran. Others make the state on demand |

## Errors

| When | What happens |
| --- | --- |
| `Target` is not an Actor | An error |
| `Source` is not a string | An error |
| `Source` has a syntax error | An error in the caller, or a message in the console |

## How to build it

1. Get the `lua_State` of the Actor from `ScriptContext`. The engine makes it when it first needs it, for example when you ask for the state of a script in the Actor.
2. Make a thread there with `lua_newthread`. Copy the script and Actor references into its extra space, or make it from a thread that has them. `task.desynchronize` needs the Actor, and `Actor:BindToMessage` looks at the script.
3. Give the thread your identity, your caller flag and an environment with your functions. A C closure belongs to one VM, so register the library again in each `global_State`.
4. Load the bytecode and call `lua_checkstack`, because a new thread has room for 20 values. Then push the arguments.
5. Resume the thread through the scheduler of that VM, and hold it with `lua_ref` until it ends.

Push each argument again on the target state:

- Strings: `lua_tolstring` with the length, then `lua_pushlstring`.
- Tables: `lua_newtable`, then a recursive copy.
- Instances: the `pushInstance` function of the engine. Its cache keeps `==` correct.
- Count: `lua_gettop`, not the first `nil`.

> [!WARNING]
> Never copy a `TValue` between two VMs and never use `lua_xmove` for it. A copied string prints correctly, but it is not equal to the same literal in the Actor, and the collector can crash on it later.

> [!NOTE]
> Another OS thread can run the target VM in the parallel phase. Touch that VM only when the scheduler lets you.

## What finalUNC checks

In the finalUNC lobby, the checks use an active Actor of the lobby. In other games they try a new Actor, then a new Actor with an empty LocalScript, then an active Actor of the game. The report says which one worked. If the executor accepts only an active Actor and the game has none, the checks are skipped.

The checks of this page and of all other Actor functions count only with a proof that the source runs in the Actor. finalUNC accepts one of two:

- The source binds a new topic with `Actor:BindToMessage`, and finalUNC sends a random text there with `Actor:SendMessage`. Roblox lets only a script of this Actor bind a topic, and gives the text to nobody else. The source must return it.
- In the finalUNC lobby, the source reads a random value that a script of the game stored in `shared` in this Actor. The server says if it is right.

Without a proof, the checks are skipped.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"runonactor"}}
```

**Core checks (7)**

<details>
<summary>runs the source</summary>

**Expected:** the source starts in a few seconds and can write an attribute to an Instance

**How to fix:** Compile the source for the VM of the Actor, load it on a thread of that VM, and resume it through the scheduler of that VM. If only an active Actor works, get its state from ScriptContext first, because the engine makes that state on demand

</details>
<details>
<summary>runs in a VM that is not the main VM</summary>

**Expected:** the source does not see a key that the main state put in shared and in \_G

**How to fix:** Do not call loadstring on the current state. Each Actor VM has its own global\_State, so get the lua\_State of the Actor from ScriptContext and make the new thread there with lua\_newthread

</details>
<details>
<summary>the thread belongs to the Actor</summary>

**Expected:** task.desynchronize works in the source, and then Roblox refuses to write a property, because that is not safe in parallel

**How to fix:** Copy the script and Actor references of a thread of the Actor into the extra space of your new thread. The engine reads them there, and task.desynchronize raises an error when the Actor reference is empty

</details>
<details>
<summary>reaches the scripts of the game</summary>

**Expected:** in the finalUNC lobby, the source reads the value that a script of the same Actor put in shared, and the server confirms it

**How to fix:** Run the source in the global\_State where the scripts of this Actor run. A new state of your own has none of their values, so a script cannot hook or read anything there

</details>
<details>
<summary>passes a string, a number and a boolean</summary>

**Expected:** the extra arguments arrive in ... in the same order and are equal to the same literals in the Actor

**How to fix:** Push each value again on the target state, with lua\_pushlstring, lua\_pushnumber and lua\_pushboolean. A TString pointer that you copy from the main VM prints correctly but is never equal to a string of the Actor VM, and the collector can crash on it later

</details>
<details>
<summary>passes the same Instance</summary>

**Expected:** the Actor gets the exact Instance, even when another one has the same name, and a change that it makes is visible outside

**How to fix:** Push the engine object with the pushInstance function of the engine on the target state. Do not search it again by GetFullName, and do not make a new userdata by hand, because the VM has a cache that gives one userdata for each Instance

</details>
<details>
<summary>executor functions exist in the Actor</summary>

**Expected:** the source can use at least one function of the executor, such as getcommchannel, getgenv or hookfunction

**How to fix:** Register your library in each Actor global\_State the first time you use it, or give your thread an environment that has it. A C function of the main VM cannot be pushed into another VM, so make a new closure there

</details>

**Edge cases (12)**

<details>
<summary>passes a copy of a table</summary>

**Expected:** the Actor gets all fields, also in nested tables, and a change to its copy does not change the original

**How to fix:** Make a new table on the target state with lua\_newtable and copy each key and value with the same function that copies arguments, so nested tables work. A shared table pointer belongs to the collector of one VM and crashes the other one

</details>
<details>
<summary>keeps every byte of a string</summary>

**Expected:** an empty string, a string with a zero byte and a string of 1 MB arrive with the same length and bytes

**How to fix:** Read the length with lua\_tolstring and give it to lua\_pushlstring. strlen and lua\_pushstring stop at the first zero byte

</details>
<details>
<summary>keeps the exact number</summary>

**Expected:** NaN, infinity, negative zero, 2^53 and 0.1 do not change

**How to fix:** Push the double with lua\_pushnumber. Do not write arguments into the source with tostring or JSON, and do not convert them to an integer or a float

</details>
<details>
<summary>keeps a nil between two arguments</summary>

**Expected:** with ("first", nil, "third"), argument 2 is nil and argument 3 is "third"

**How to fix:** Take the number of arguments from lua\_gettop and push a nil for each nil. A loop that stops at the first nil, or a table with the # operator, loses the values after it

</details>
<details>
<summary>the source can yield</summary>

**Expected:** the code after two calls of task.wait still runs

**How to fix:** Keep a reference to the new thread with lua\_ref until it ends, and resume it only through the scheduler of the Actor VM. A thread without a reference is collected while it waits

</details>
<details>
<summary>checkcaller is true in the source</summary>

**Expected:** checkcaller is true at the start of the source and after task.wait

**How to fix:** Set the same executor flag and identity on the new thread as on a thread that your main loader makes. Store the flag on the thread, because the scheduler of the Actor resumes it after a wait

</details>
<details>
<summary>checkcaller is false for the game in the Actor</summary>

**Expected:** in the finalUNC lobby, a hook in the Actor sees false when the script of the Actor sets an attribute

**How to fix:** Decide by the thread that calls. If you treat each thread of an Actor VM as your own, a hook in the Actor ignores the calls of the game

</details>
<details>
<summary>a failed source does not stop the next call</summary>

**Expected:** after a source with a syntax error and a source that raises an error, a new call on the same Actor works

**How to fix:** Load and resume each source on its own thread, and drop that thread when it ends with an error. An error that you leave on the main thread of the Actor VM makes each later resume fail

</details>
<details>
<summary>hookfunction works in the source</summary>

**Expected:** in the Actor, a function runs the hook, and its original still gives the old result

**How to fix:** Keep one hook table for each Luau state, or use the lua\_State of the call to find it. A table that belongs to the main state has no entry for a function of the Actor

</details>
<details>
<summary>hookmetamethod works in the source</summary>

**Expected:** in the Actor, a \_\_namecall hook on game sees a method call, and after the original is back it does not

**How to fix:** Each Luau state has its own metatable for Instances. Read it from the state of the caller, and not from the main state

</details>
<details>
<summary>refuses a wrong target or source</summary>

**Expected:** an error for nil or a Folder as the Actor, and for nil or a table as the source

**How to fix:** Check that argument 1 is an Instance whose class is Actor before you read its state, and check argument 2 with luaL\_checklstring. An object of another class has different data at the offsets that you read

</details>
<details>
<summary>passes 60 arguments</summary>

**Expected:** all 60 numbers arrive in the same order

**How to fix:** Call lua\_checkstack on the target thread before you push the arguments. A new thread has room for only 20 values (LUA\_MINSTACK), and more pushes write outside the stack

</details>
<!-- checks:end -->

## See also

- [getactors](getactors.md): finds the Actors to run code in
- [createcommchannel](createcommchannel.md): sends values back
- [getluastate](getluastate.md): the state object, with its own `Execute`

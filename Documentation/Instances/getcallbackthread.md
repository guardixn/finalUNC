# getcallbackthread

Returns the thread that owns the function of a callback property, such as `OnInvoke`. With it you can find the script behind a callback.

**Optional** | [Instances](../README.md#instances) | Also named `get_callback_thread`

## Syntax

```luau
getcallbackthread(Object: Instance, Property: string): thread?
```

## Example

```luau
local Bindable = Instance.new("BindableFunction")

print(getcallbackthread(Bindable, "OnInvoke")) --> nil

Bindable.OnInvoke = function()
end

print(typeof(getcallbackthread(Bindable, "OnInvoke"))) --> thread
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Object` | `Instance` | The object that has the callback property |
| `Property` | `string` | The name of the callback property |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Owner` | `thread?` | The thread of the callback, or nil if there is no callback |

## Behavior

- It works for each property that [getcallbackvalue](getcallbackvalue.md) can read.
- After an assignment of nil, the result is nil.
- Lynx calls the result the owning coroutine. No document promises that it is the exact thread that assigned the function. It is never the thread that only asks.

## Errors

| When | What happens |
| --- | --- |
| `Object` is not an Instance | An error |
| `Property` does not exist | Lynx raises an error |

## How to build it

1. Find the callback slot of the object, as in [getcallbackvalue](getcallbackvalue.md).
2. If the slot is empty, push nil.
3. The slot has two references: the function and its thread. Push the thread with `lua_getref`.

Common mistakes:

- The calling thread or the newest thread comes back for each object.
- The first result is kept, so a new assignment has no effect.
- A thread of another Luau state is pushed. Compare the `global_State` first.

## What finalUNC checks

finalUNC makes eight objects and gives a callback to four of them, picked at random. Each callback comes from its own thread, and another thread asks. The function must give a thread for these four and nil for the others, and no callback may run.

In the finalUNC lobby, the thread must also run the script of the game that assigned the callback.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"getcallbackthread"}}
```

**Core checks (2)**

<details>
<summary>returns the thread of a callback</summary>

**Expected:** four of eight BindableFunctions, picked at random, have a function in OnInvoke. Each of them gives a thread that is not the thread that asks, each other one gives nil, and no function runs

**How to fix:** The callback slot of the object holds a reference to the function and one to its thread. Push the second one with lua\_getref. If the slot is empty, call lua\_pushnil and return 1. Do not return the calling thread or the newest thread as a default

</details>
<details>
<summary>returns the thread of a game script</summary>

**Expected:** in the lobby, a thread that runs a script of the game for the BindableFunction Caller, and nil for Unset

**How to fix:** Push the thread that assigned the callback, also when a script of the game did it. A new thread from lua\_newthread has no stack, so it tells a script nothing

</details>

**Edge cases (2)**

<details>
<summary>follows a new assignment</summary>

**Expected:** a thread for RemoteFunction.OnClientInvoke, and nil after the RemoteFunction lost its callback

**How to fix:** Read the slot on each call, at the offset in the callback descriptor of the class. Do not keep the first result

</details>
<details>
<summary>rejects a value that is not an Instance</summary>

**Expected:** nil, a table and a string as the object each raise an error

**How to fix:** Check the Instance tag of argument 1 before you read its pointer, and call luaL\_argerror

</details>
<!-- checks:end -->

## See also

- [getcallbackvalue](getcallbackvalue.md): the function itself
- [getconnectionthread](../Signals/getconnectionthread.md): the same for a connection

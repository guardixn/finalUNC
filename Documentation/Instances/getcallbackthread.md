# getcallbackthread

Returns the thread that owns the function of a callback property, such as `OnInvoke`. With it you can find the script behind a callback.

**Extended** | Instances | Alias: `get_callback_thread`

## Syntax

```luau
getcallbackthread(Object: Instance, Property: string): thread?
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

## Example

```luau
local Bindable = Instance.new("BindableFunction")

print(getcallbackthread(Bindable, "OnInvoke")) --> nil

Bindable.OnInvoke = function()
end

print(typeof(getcallbackthread(Bindable, "OnInvoke"))) --> thread
```

## Notes for executor developers

1. Find the callback slot of the object, as in [getcallbackvalue](getcallbackvalue.md).
2. If the slot is empty, push nil.
3. The slot has two references: the function and its thread. Push the thread with `lua_getref`.

Common mistakes:

- The calling thread comes back for each object.
- The first result is kept, so a new assignment has no effect.
- A thread of another Luau state is pushed. Compare the `global_State` first.

## What finalUNC checks

One thread assigns the callback and another one asks for it, so a function that returns its own thread fails. The callback must not run.

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| returns the thread of a callback | Core | a thread for a BindableFunction whose OnInvoke has a function. It is not the thread that asks, and the function does not run | The callback slot of the object holds a reference to the function and one to its thread. Push the second one with lua_getref |
| returns nil without a callback | Core | nil for a new BindableFunction, although another one has a callback | If the slot is empty, call lua_pushnil and return 1. Do not return the calling thread as a default |
| follows a new assignment | Strict | a thread for RemoteFunction.OnClientInvoke, and nil after OnClientInvoke = nil | Read the slot on each call, at the offset in the callback descriptor of the class. Do not keep the first result |
| returns the thread of a game script | Strict | in the lobby, a thread for the BindableFunction Caller that runs no code of another script, and nil for Unset | Push the thread that assigned the callback, also when a script of the game did it |
| rejects a value that is not an Instance | Strict | nil, a table and a string as the object each raise an error | Check the Instance tag of argument 1 before you read its pointer, and call luaL_argerror |
<!-- checks:end -->

## See also

- [getcallbackvalue](getcallbackvalue.md): the function itself
- [getconnectionthread](../Signals/getconnectionthread.md): the same for a connection

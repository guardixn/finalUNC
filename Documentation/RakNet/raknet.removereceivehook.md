# raknet.removereceivehook

Stops a callback that [raknet.addreceivehook](raknet.addreceivehook.md) added.

**Optional** | [RakNet](../README.md#raknet) | Also named `raknet.remove_receive_hook`, `raknet.remove_recv_hook`, `RakNet.remove_receive_hook`

## Syntax

```luau
raknet.removereceivehook(Callback: (Packet: RakNetPacket) -> ()): ()
```

## Example

```luau
local Count = 0

local function Listen(Packet)
    Count += 1
end

raknet.addreceivehook(Listen)
task.wait(1)
raknet.removereceivehook(Listen)
task.wait(0.1)

local Before = Count

task.wait(1)
print(Count == Before) --> true
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Callback` | `(Packet: RakNetPacket) -> ()` | The same function that you gave to `raknet.addreceivehook` |

## Behavior

- The callback gets no more packets. A packet that already waits can still arrive just after the call.
- A function that was never added has no effect.
- You can add the same function again later.

## Errors

On Saiko, the call raises an error while the library is off.

## How to build it

1. Compare closures, for example with `lua_topointer`, and erase only that entry.
2. Lock the list. The thread that receives packets walks it all the time.
3. Release the callback after the last thread that runs it has returned.

Common mistake: the removal of the last callback also removes the native hook, and the next add does not put it back.

## What finalUNC checks

If the library is off or the receive hook is silent, the checks of the traffic are skipped. Velocity seems to have room for only one receive hook. That is no failure, if the removal of an older function keeps the newer one.

These checks count only in the finalUNC lobby, where the hook must see [the data of a remote](raknet.addsendhook.md#what-finalunc-checks). In other games they are skipped, and only a wrong result shows.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"raknet.removereceivehook"}}
```

**Core checks (1)**

<details>
<summary>stops the callback</summary>

**Expected:** the callback gets no packet after its removal, while a new hook still gets packets

**How to fix:** Find the entry by the closure, for example with lua\_topointer. A new lua\_ref for the argument gives another number each time, so a comparison of refs finds nothing

</details>

**Edge cases (3)**

<details>
<summary>keeps the other hooks</summary>

**Expected:** a second callback still gets packets after the removal of the first one

**How to fix:** Erase only the entry of the given callback. Do not clear the list and do not remove the native hook while the list has entries

</details>
<details>
<summary>ignores a function that is not a hook</summary>

**Expected:** no error for a function that was never added

**How to fix:** Return with no work when the search finds no entry. Do not erase at the end iterator, because that crashes the client

</details>
<details>
<summary>the callback can be added again</summary>

**Expected:** after a removal and a new add, the same callback gets packets again

**How to fix:** Delete the entry fully on removal. If you only mark it as removed, the next add sees the old mark or thinks that the callback is already in the list

</details>
<!-- checks:end -->

## See also

- [raknet.addreceivehook](raknet.addreceivehook.md): adds the callback
- [raknet.removesendhook](raknet.removesendhook.md): the other direction

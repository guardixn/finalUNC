# raknet.removesendhook

Stops one callback that [raknet.addsendhook](raknet.addsendhook.md) added. Call it when your script ends, because a hook costs time for each packet.

**Extended** | RakNet | Aliases: `raknet.remove_send_hook`, `RakNet.remove_send_hook`

## Syntax

```luau
raknet.removesendhook(Callback: (Packet: RakNetPacket) -> ()): ()
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Callback` | `(Packet: RakNetPacket) -> ()` | The same function that you gave to `raknet.addsendhook` |

## Returns

Nothing.

## Behavior

- The callback gets no more packets. A packet that already waits can still arrive just after the call.
- Other callbacks stay active.
- A function that was never added has no effect.
- You can add the same function again later.

## Errors

On Saiko, the call raises an error while the library is off. Athena raises an error for a value that is not a function.

## Example

```luau
local function Listen(Packet)
    print(Packet.Size)
end

raknet.addsendhook(Listen)
raknet.removesendhook(Listen)
raknet.removesendhook(Listen) -- no error, because the hook is already gone
```

## Notes for executor developers

1. Find the entry by the closure, for example with `lua_topointer`.
2. Return if there is no entry.
3. Erase only that entry. Another OS thread can walk the list, so use a mutex, or build a new list and swap it.
4. Call `lua_unref` after no thread uses the callback.

> [!TIP]
> `lua_ref` gives a new number for each call. Two refs of the same function are never equal, so do not search by the ref.

## What finalUNC checks

After the removal, a new hook proves that packets still arrive. Only then does the silence of the old callback count.

These checks count only in the finalUNC lobby, where the hook must see [the data of a remote](raknet.addsendhook.md#what-finalunc-checks). In other games they are skipped, and only a wrong result shows.

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| stops the callback | Core | the callback gets no packet after its removal, while a new hook still gets packets | Find the entry by the closure, for example with lua_topointer. A new lua_ref for the argument gives another number each time, so a comparison of refs finds nothing |
| keeps the other hooks | Strict | a second callback still gets packets after the removal of the first one | Erase only the entry of the given callback. Do not clear the list and do not remove the native hook while the list has entries |
| ignores a function that is not a hook | Strict | no error for a function that was never added | Return with no work when the search finds no entry. Do not erase at the end iterator, because that crashes the client |
| the callback can be added again | Strict | after a removal and a new add, the same callback gets packets again | Delete the entry fully on removal. If you only mark it as removed, the next add sees the old mark or thinks that the callback is already in the list |
<!-- checks:end -->

## See also

- [raknet.addsendhook](raknet.addsendhook.md): adds the callback
- [raknet.removereceivehook](raknet.removereceivehook.md): the other direction

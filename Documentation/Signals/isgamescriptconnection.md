# isgamescriptconnection

Tells if a script of the game made a connection, and not a CoreScript of Roblox. Use it to leave the connections of Roblox alone.

**Optional** | [Signals](../README.md#signals) | Also named `is_game_script_connection`

## Syntax

```luau
isgamescriptconnection(Connection: Connection): boolean
```

## Example

```luau
local Player = game:GetService("Players").LocalPlayer

for _, Entry in getconnections(Player.CharacterAdded) do
    if Entry.Function then
        print(debug.info(Entry.Function, "s"), isgamescriptconnection(Entry))
    end
end
-- in most games: Players.You.PlayerScripts.RbxCharacterSounds true
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Connection` | [Connection](Connection.md) | The connection |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `IsGame` | `boolean` | `true` for a LocalScript or a ModuleScript of the game, `false` for a CoreScript |

## Behavior

- For a connection of your own script, Lynx gives false. No other document says it, so finalUNC accepts both answers.
- Wave takes the `RBXScriptConnection` from `Signal:Connect()`. [Connection](Connection.md#which-object-the-functions-take) has the details.

## How to build it

1. Return `false` for an engine slot.
2. Get the script of the thread in the slot.
3. Return `false` if there is no script or if it is a CoreScript, and `true` in all other cases.

Common mistakes:

- Another Luau state counts as a CoreScript. A script under an Actor has its own state too, but it is a game script.
- Each Luau slot gives `true`. That is [isluaconnection](isluaconnection.md).

## What finalUNC checks

finalUNC needs a [getconnections](getconnections.md) that works. To find a CoreScript, it reads events that only CoreScripts can use. If none of them has a connection, that check is skipped.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"isgamescriptconnection"}}
```

**Core checks (2)**

<details>
<summary>is true for a game script</summary>

**Expected:** exactly true for a connection of a script in PlayerScripts, such as the script Signals of the lobby

**How to fix:** Read the identity or the script of the thread that called Connect. A LocalScript of the game is not a CoreScript

</details>
<details>
<summary>is false for a CoreScript</summary>

**Expected:** a Luau connection that only a CoreScript can have made gives exactly false

**How to fix:** A CoreScript runs with a higher identity and in a different Luau state. Do not return true for each Luau slot

</details>

**Edge cases (1)**

<details>
<summary>gives a boolean</summary>

**Expected:** a connection that this script made gives true or false, not nil and not an error

**How to fix:** Push a boolean for each Luau connection. Lynx gives false for a connection of the executor, and no other document names the answer

</details>
<!-- checks:end -->

## See also

- [getconnections](getconnections.md): the connections to test

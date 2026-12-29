# isnetworkowner

Tells if your client simulates the physics of a part. If it does, the position and the velocity that you write go to the server and to the other players.

**Extended** | Instances | Alias: `is_network_owner`

## Syntax

```luau
isnetworkowner(Part: BasePart): boolean
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Part` | `BasePart` | The part to test |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `IsOwner` | `boolean` | `true` if the local player owns the physics of the part |

## Behavior

- The parts of your own character give `true` in most games. Server authority, an anchored character or a seat can change this.
- An anchored part gives `false`, because the server owns all anchored parts.
- The character of another player gives `false`.
- The owner of a loose part can change at any moment. Ask again before you use the part.
- For a part that your own script made, executors differ.

## Errors

| When | What happens |
| --- | --- |
| `Part` is not a `BasePart` | An error |

## Example

```luau
local Character = game:GetService("Players").LocalPlayer.Character
local Root = Character:WaitForChild("HumanoidRootPart")

print(isnetworkowner(Root)) --> true

for _, Part in workspace:GetDescendants() do
    if Part:IsA("BasePart") and Part.Anchored then
        print(isnetworkowner(Part)) --> false
        break
    end
end
```

## Notes for executor developers

1. Check the class of the argument, then get the physics primitive of the part.
2. Read the address of its owner. The hidden property `NetworkOwnerV3` shows the same value. For a part that is joined to others, ask its `AssemblyRootPart`, because one owner simulates the whole assembly.
3. Compare it with the address of the local player.

If you cannot read the owner, this test gives the same answer: the part is in the game, it is not anchored, and its `ReceiveAge` is 0. Saiko does this. In a Studio test, a loose part of the server kept a `ReceiveAge` above 0 even while it was at rest, and a part that the server gave to the player had 0.

Common mistakes:

- `Part.ReceiveAge == 0` alone is the answer. It is also true for each anchored part.
- `not Part.Anchored` is the answer. It is also true for the character of each other player.
- `Part:GetNetworkOwner()` is called. It works only on the server and raises an error on the client.

## What finalUNC checks

finalUNC reads parts and does not change them. The lobby has an anchored part and a loose part that turns, and the server owns both.

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| own character gives true | Core | exactly true for the HumanoidRootPart of the local player | Compare the network owner address in the part primitive with the address of the local player. Do not call Part:GetNetworkOwner(), because it works only on the server |
| anchored part gives false | Core | exactly false for at least one anchored part of the map, because the server owns all anchored parts | Do not use ReceiveAge == 0 alone, because it is also 0 for each anchored part. Read the owner, or test Anchored first |
| loose part of another owner gives false | Strict | exactly false for the Rotor of the lobby or for the character of another player, because both move and come from the network | Compare the owner with the local player. A part that is not anchored can belong to another player, so Anchored alone is not enough |
| rejects a value that is not a BasePart | Strict | nil, a string and a table each raise an error | Check the userdata tag of argument 1 before you read the pointer, and call luaL_argerror |
| rejects an Instance of a wrong class | Strict | a Folder in place of the part raises an error | Check IsA("BasePart") before you read the primitive. A Folder has no primitive, so the pointer that you read is garbage |
<!-- checks:end -->

## See also

- [getsimulationradius](getsimulationradius.md): the radius in which a client can own parts

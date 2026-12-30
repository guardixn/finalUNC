# cloneref

Gives you a second reference to an Instance that you already have. Both work on the same object, but `==` between them is false, so a game script that keeps its own reference in a weak table cannot see that you hold one too.

**Standard** | [Instances](../README.md#instances) | Also named `clonereference`, `clone_ref`, `clone_reference`, `duplicateref`, `duplicate_ref`

## Syntax

```luau
cloneref<T>(Object: T & Instance): T
```

## Example

```luau
local Part = Instance.new("Part")
local Clone = cloneref(Part)

print(typeof(Clone)) --> Instance
print(Clone == Part) --> false
print(compareinstances(Clone, Part)) --> true

Clone.Name = "Renamed"
print(Part.Name) --> Renamed
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Object` | `Instance` | The Instance that gets a second reference |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Clone` | `T` | A new reference to the same object, with the same type |

## Behavior

- `typeof` of the clone is `Instance`. `==` and `rawequal` with `Object` give false, and as a table key it is another key.
- Each call makes a new reference. Two clones of one Instance are not equal.
- A write through one reference is visible through the other. `Clone:Destroy()` destroys the original.
- `Instance:Clone()` is a different function, which makes a new object.
- Lookups do not change. `FindFirstChild` and `Parent` still give the original reference.
- If you write the clone to `ObjectValue.Value` and read it back, you get the original reference.
- A clone of `game` finds the same services and has the functions that the executor added to `game`.
- The clone does not keep `Object` alive. When no script holds the first reference, the garbage collector frees it.
- Extra arguments are ignored. Remote spies such as SimpleSpy call `cloneref(...)` with all arguments of a remote.

## Errors

| When | What happens |
| --- | --- |
| `Object` is missing or not an Instance | An error |
| `Object` is destroyed | Works while a script holds it. Lynx returns nil |

## How to build it

The engine function `RBX::Instance::pushInstance` keeps a weak table in the registry: C++ pointer to userdata. This table is why two lookups of one Instance are equal.

1. Check that argument 1 is an Instance. Compare the userdata tag, or use `typeof`.
2. Read the entry of the pointer and save it.
3. Set the entry to nil.
4. Call `pushInstance`. It finds no entry, so it makes a new userdata.
5. Write the saved entry back.

Common mistakes:

- Step 5 is missing. From then on each game script gets your clone, and a comparison with its older reference is false.
- `Instance:Clone()` or a proxy table is returned. Engine calls do not accept a proxy.
- One clone is kept for each Instance. Each call must make a new userdata.
- A hook of `game` compares the userdata. Then `cloneref(game):HttpGet(...)` misses the hook. Compare the C++ pointer.

> [!TIP]
> Return exactly one value, also when the caller passes more than one argument.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"cloneref"}}
```

**Core checks (2)**

<details>
<summary>clone is an Instance that is not equal to the original</summary>

**Expected:** the Luau VM names the type Instance, and == between the clone and the original is false

**How to fix:** Clear the entry of the C++ pointer in the instance cache, then call pushInstance, so that it allocates a new userdata. Do not return the argument

</details>
<details>
<summary>clone and original are the same object</summary>

**Expected:** a name that you set through one reference is visible through the other one

**How to fix:** Push the same C++ Instance pointer again. Do not call Instance:Clone(), because that makes a new object

</details>

**Edge cases (12)**

<details>
<summary>each call gives a new reference</summary>

**Expected:** two clones of one Instance are not equal, and a clone of a clone is not equal to its source

**How to fix:** Allocate a new userdata on each call. Do not keep one clone for each Instance in a table

</details>
<details>
<summary>lookups still give the original</summary>

**Expected:** FindFirstChild gives the original reference before and after the call

**How to fix:** Save the cache entry before you clear it, and write it back after pushInstance. If you do not, each game script receives your clone

</details>
<details>
<summary>engine reads the clone as the same Instance</summary>

**Expected:** an ObjectValue that gets the clone gives the original reference back

**How to fix:** The new userdata must hold the C++ pointer with the Instance tag, as pushInstance makes it. A proxy object fails in each engine call

</details>
<details>
<summary>children and class are the same</summary>

**Expected:** the clone finds the child of the original, and IsA gives the same result

**How to fix:** Push the original C++ pointer. A copy of the object has no link to the children of the original

</details>
<details>
<summary>events of the clone fire for the original</summary>

**Expected:** a connection through the clone runs when a property changes through the original

**How to fix:** Use the same C++ object. Its signals belong to the object and not to the userdata

</details>
<details>
<summary>works with a service</summary>

**Expected:** the clone of Players is not equal to Players, and gives the same LocalPlayer

**How to fix:** Handle services in the same way as other Instances. Do not add a special case that returns the service itself

</details>
<details>
<summary>clone of game works like game</summary>

**Expected:** GetService gives the same service, game.HttpGet can be read, and workspace.Parent is still game

**How to fix:** In your hooks of \_\_index and \_\_namecall for game, compare the C++ pointer or the class DataModel. A comparison with the userdata of game misses each other reference

</details>
<details>
<summary>ignores extra arguments</summary>

**Expected:** cloneref(Folder, nil, 5, "x", {}) gives one clone of the folder, because remote spies pass all arguments of a call

**How to fix:** Read only argument 1. Do not check lua\_gettop for an exact count, and return 1 value

</details>
<details>
<summary>Destroy through the clone destroys the original</summary>

**Expected:** after clone:Destroy(), the original has no parent and its Parent is locked

**How to fix:** Give the clone the pointer of the original object. If the original stays alive, the clone is a copy

</details>
<details>
<summary>clone does not keep the original reference</summary>

**Expected:** after the script drops the original reference, the garbage collector frees it, although the clone still lives

**How to fix:** Do not store the argument in a table or in the registry. The clone needs only the pointer of the Instance

</details>
<details>
<summary>rejects a value that is not an Instance</summary>

**Expected:** nil, no argument, a number, a string and a table each raise an error

**How to fix:** Check the userdata tag or typeof before you read the pointer, and call luaL\_argerror. A read of lua\_touserdata without a check can crash the client

</details>
<details>
<summary>rejects other userdata</summary>

**Expected:** a CFrame, a signal and a newproxy value each raise an error

**How to fix:** lua\_isuserdata is true for each Roblox type. Compare lua\_userdatatag, or the metatable, with those of an Instance before you read the pointer

</details>
<!-- checks:end -->

## See also

- [compareinstances](compareinstances.md): compares a clone with its original
- [cache.invalidate](../Cache/cache.invalidate.md): makes the engine forget the reference that all scripts share

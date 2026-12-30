# NamecallFilter.new

Makes a call filter that matches when a method with a given name is called. It is the usual filter for a hook on `__namecall`, which otherwise runs for every method call of the game.

**Optional** | [Closures](../README.md#closures)

## Syntax

```luau
NamecallFilter.new(Method: string): NamecallFilter
```

## Example

```luau
local Folder = Instance.new("Folder")
local Original

Original = hookmetamethod(game, "__namecall", function(Self, ...)
    print("IsA was called on", Self.Name) --> IsA was called on Folder

    return Original(Self, ...)
end, true, NamecallFilter.new("IsA"))

print(Folder:IsA("Folder")) --> true
print(#Folder:GetChildren()) --> 0

hookmetamethod(game, "__namecall", Original)
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Method` | `string` | The name of the method, such as `"FireServer"` |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Filter` | `NamecallFilter` | A filter object for `hookfunction`, `hookmetamethod`, `oth.hook` or `getfilter` |

## Behavior

- Only calls with a colon have a method name. The filter is of no use in a hook of a normal function.
- The whole name counts, with upper and lower case. `kick`, `KickAll` and `Kick` are different names.
- The arguments do not matter.

Many methods have an old name in lower case, such as `httpGet`. Join two filters with [`AnyFilter`](AnyFilter.new.md) to match both.

The filter object has these properties:

| Property | Type | Description |
| --- | --- | --- |
| `NamecallMethod` | `string` | The name of the method |

## Errors

| When | What happens |
| --- | --- |
| `Method` is not a string | An error |

## How to build it

The instruction `NAMECALL` writes the method name to `L->namecall` before the call. Intern the name of the filter once and compare the two `TString` pointers.

- Read `L->namecall` first. Each method call that your own code makes replaces it.
- If the hook runs on another thread, as in `oth.hook`, evaluate the filter on the thread of the caller.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"NamecallFilter.new"}}
```

**Core checks (1)**

<details>
<summary>matches the method</summary>

**Expected:** Object:Kick() goes to the hook, and Object:Destroy() goes to the original

**How to fix:** The instruction NAMECALL puts the method name in L-\>namecall. Compare that TString with the name of the filter before you call anything

</details>

**Edge cases (4)**

<details>
<summary>compares the whole name</summary>

**Expected:** Object:kick(), Object:KickAll() and Object:Kic() go to the original when the filter has the name Kick

**How to fix:** Compare the full length and the case. Equal Luau strings have one address, so a pointer comparison is enough. strncmp accepts a longer name

</details>
<details>
<summary>ignores the arguments</summary>

**Expected:** Object:Destroy("Kick") goes to the original, and Object:Kick("Destroy") goes to the hook

**How to fix:** Read L-\>namecall and not the arguments of the call

</details>
<details>
<summary>shows its setting</summary>

**Expected:** NamecallMethod gives the name of the method

**How to fix:** Answer this name in \_\_index of the filter object

</details>
<details>
<summary>refuses a value that is not a string</summary>

**Expected:** a table as the method raises an error

**How to fix:** Check the argument with luaL\_checktype(L, 1, LUA\_TSTRING)

</details>
<!-- checks:end -->

## See also

- [`hookmetamethod`](hookmetamethod.md): replaces a metamethod of an object, and returns a function that still runs the original metamethod
- [`getfilter`](getfilter.md): makes a function that sends each call to one of two functions, as a call filter decides
- [`AnyFilter.new`](AnyFilter.new.md): makes a call filter that matches when at least one filter in a list matches
- [`getnamecallmethod`](../Metatable/getnamecallmethod.md): returns the name of the method that called the __namecall metamethod

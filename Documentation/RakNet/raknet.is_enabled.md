# raknet.is_enabled

Tells if the packet library is turned on. Many executors turn it off by default, so ask before you use a hook.

**Optional** | [RakNet](../README.md#raknet) | Also named `RakNet.is_enabled`, `raknet.enabled`, `RakNet.enabled`, `raknet.isenabled`, `net.is_available`

## Syntax

```luau
raknet.is_enabled(): boolean
```

## Example

```luau
local Flag = raknet.is_enabled

if type(Flag) == "function" then
    Flag = Flag()
end

print(Flag) --> true
```

The example prints `false` if the library is off.

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `IsEnabled` | `boolean` | `true` if the library is on |

## Behavior

- It works while the library is off.
- It only reads the setting. A call does not change it.

| Executor | Form | While the library is off |
| --- | --- | --- |
| Saiko, Velocity | `raknet.is_enabled()` | The other functions raise an error on Saiko |
| Athena | `raknet.is_enabled()` | The whole library does not exist |
| Lynx | `raknet.enabled()` | The hook functions do nothing |
| Real | `RakNet.is_enabled`, a field with a boolean | The other functions do not exist |
| Volt | `net.is_available()` | The other functions need the library to be on |

## How to build it

1. Read the setting that decides if you register the library.
2. Push it with `lua_pushboolean`.
3. Register this function also while the library is off.

> [!TIP]
> Use a function and not a field. The user can change the setting during the session, and a field that you set one time does not follow it.

## What finalUNC checks

Turn the library on before you run the test. While it is off, all RakNet entries are skipped, also this one, because a function that always returns `false` looks the same. An executor that removes the other functions while the library is off has them in the list of missing functions.

The answer `true` counts only in the finalUNC lobby, after a hook of the library saw [the data of a remote](raknet.addsendhook.md#what-finalunc-checks).

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"raknet.is_enabled"}}
```

**Core checks (2)**

<details>
<summary>gives a boolean</summary>

**Expected:** exactly true or false, from a call or from the field itself. With false the check is skipped, because a function that always returns false looks the same

**How to fix:** Push the setting with lua\_pushboolean and return 1 value. This function must also work while the library is off, so do not put it behind the check that the other functions have

</details>
<details>
<summary>true means that the library exists</summary>

**Expected:** when the answer is true, there is a function that adds a send hook, or a signal for sent packets

**How to fix:** Read the same setting that decides if you register the library. A constant true tells a script to use functions that are not there

</details>
<!-- checks:end -->

## See also

- [raknet.addsendhook](raknet.addsendhook.md): needs the library to be on
- [The net library](net.md): the library with `net.is_available`

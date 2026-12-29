# iscorescript

Says if a script belongs to Roblox and not to the game. Use it to skip the scripts of Roblox in a list.

**Optional** | Scripts

## Syntax

```luau
iscorescript(Script: LuaSourceContainer): boolean
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Script` | `LuaSourceContainer` | The script to look at |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `IsCore` | `boolean` | `true` for a script of Roblox, `false` for a script of the game |

## Behavior

- A `LocalScript` or `ModuleScript` of the game gives `false`.
- The name of the script does not matter.
- Executors use two rules. One looks at the class, so only a `CoreScript` gives `true`. The other, in Kawaii, looks at the place, so every script in `CoreGui` gives `true`, also a `ModuleScript`. finalUNC accepts both.
- With the rule of the class, the modules of Roblox in `CoreGui` and `CorePackages` give `false`. With the rule of the place, a script of the user in `CoreGui` gives `true`.

## Errors

| When | What happens |
| --- | --- |
| The value is not a script | An error in Kawaii. No other source defines it |

## Example

```luau
print(iscorescript(Instance.new("LocalScript"))) -- false

for _, Object in game:GetService("CoreGui"):GetDescendants() do
    if Object.ClassName == "CoreScript" then
        print(iscorescript(Object)) -- true
        break
    end
end
```

## Notes for executor developers

Compare the class of the instance with `CoreScript` and push the result as a boolean.

> [!NOTE]
> `LocalScript` and `CoreScript` both inherit from `BaseScript`, so an `IsA("BaseScript")` test says `true` for both.

- The place in the tree is the weaker rule, because user interfaces often keep their own scripts in `CoreGui`.
- Push `false` for a normal script. `nil` is not `false` for a script that compares.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| a LocalScript is not a CoreScript | Core | a new LocalScript gives exactly false | Return a boolean in each case. Push false for a normal script, not nil and not the script |
| a ModuleScript is not a CoreScript | Core | a new ModuleScript gives exactly false | ModuleScript does not inherit from BaseScript. Handle it as its own class and return false for a module of the game |
| finds a script of Roblox | Core | a CoreScript in CoreGui gives exactly true. If the call refuses that class, a ModuleScript in CoreGui gives exactly true | Compare the class name of the instance with CoreScript, or look for CoreGui above the instance. Do not test for BaseScript, because LocalScript inherits from it too |
| does not trust the name | Strict | LocalScripts with the names CoreScript and StarterScript give false | Read the class of the instance, not its Name. Every script can have the name of a CoreScript |
<!-- checks:end -->

## See also

- [`getscripts`](getscripts.md): lists scripts without CoreScripts
- [`getrunningscripts`](getrunningscripts.md): lists running scripts without CoreScripts
- [`isgamescriptconnection`](../Signals/isgamescriptconnection.md): the same question for a connection

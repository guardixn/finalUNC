# AllFilter.new

Makes a call filter that matches when every filter in a list matches. It is the usual way to describe one exact call.

**Optional** | Closures

## Syntax

```luau
AllFilter.new(Filters: {Filter}?): AllFilter
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Filters` | `{Filter}?` | The filters. The default is an empty list. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Filter` | `AllFilter` | A filter object for `hookfunction`, `hookmetamethod`, `oth.hook` or `getfilter` |

## Behavior

- The filters are checked in order, and the first one that fails ends the check. Put the cheapest filter first, such as `NamecallFilter`.
- An empty list matches every call.
- The list can hold every filter class, also `AnyFilter` and `AllFilter`.

The filter object has these properties:

| Property | Type | Description |
| --- | --- | --- |
| `Filters` | `{Filter}` | The list |

## Errors

| When | What happens |
| --- | --- |
| The list has a value that is not a filter | An error on Athena when you make the filter. A filter that never matches is also correct. |
| The list contains itself | An error on Lynx. The filter never matches on Athena. |

## Example

```luau
local Folder = Instance.new("Folder")
local Original

Original = hookmetamethod(game, "__namecall", function()
    return "hooked"
end, true, AllFilter.new({
    NamecallFilter.new("GetFullName"),
    ArgumentFilter.new(1, Folder)
}))

print(Folder:GetFullName()) --> hooked
print(workspace:GetFullName()) --> Workspace

hookmetamethod(game, "__namecall", Original)
```

## Notes for executor developers

1. Start with `true` and stop at the first filter that does not match.
2. Use one common function that evaluates every filter class. The lists can then contain each other.
3. Limit the depth. Lynx stops at 64 levels, so a list that contains itself cannot hang the client.

Do not skip an entry that is not a filter. The hook would then get more calls than the script wants.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| needs every filter | Core | with "a string" and "two arguments", only a call that fits both goes to the hook | Evaluate the list in order and stop at the first filter that does not match |
| matches everything without filters | Strict | an empty list sends every call to the hook | Start with true and change it only when a filter does not match |
| accepts other lists of filters | Strict | AnyFilter in AllFilter works like "(A or B) and C" | Evaluate each entry through one common function, so a list can hold every filter class |
| shows its list | Strict | Filters gives a table that contains the filters | Keep the table in the registry and return it from __index |
| a wrong entry never matches | Strict | a number in the list raises an error, or the filter matches no call | Check each entry when you get the list. Do not skip an entry that is not a filter, because the hook then gets more calls than the script wants |
<!-- checks:end -->

## See also

- [`AnyFilter.new`](AnyFilter.new.md): makes a call filter that matches when at least one filter in a list matches
- [`NotFilter.new`](NotFilter.new.md): makes a call filter that matches when another filter does not match
- [`getfilter`](getfilter.md): makes a function that sends each call to one of two functions, as a call filter decides
- [`NamecallFilter.new`](NamecallFilter.new.md): makes a call filter that matches when a method with a given name is called

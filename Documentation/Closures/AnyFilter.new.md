# AnyFilter.new

Makes a call filter that matches when at least one filter in a list matches. Use it when one hook handles several methods or values.

**Extended** | Closures

## Syntax

```luau
AnyFilter.new(Filters: {Filter}?): AnyFilter
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Filters` | `{Filter}?` | The filters. The default is an empty list. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Filter` | `AnyFilter` | A filter object for `hookfunction`, `hookmetamethod`, `oth.hook` or `getfilter` |

## Behavior

- The filters are checked in order, and the first one that matches ends the check.
- An empty list matches no call. This is the opposite of [`AllFilter`](AllFilter.new.md).
- The list can hold every filter class, also other lists.

The filter object has these properties:

| Property | Type | Description |
| --- | --- | --- |
| `Filters` | `{Filter}` | The list |

## Errors

| When | What happens |
| --- | --- |
| The list has a value that is not a filter | An error on Athena when you make the filter. A filter that never matches is also correct. |

## Example

```luau
local TextOrNumber = AnyFilter.new({
    TypeFilter.new(1, "string"),
    TypeFilter.new(1, "number")
})
local Call = getfilter(TextOrNumber, function()
    return "refused"
end, function(Value)
    return `accepted {Value}`
end)

print(Call("a")) --> accepted a
print(Call(5)) --> accepted 5
print(Call({})) --> refused
```

## Notes for executor developers

Start with `false` and stop at the first filter that matches. Share the code with `AllFilter`: the two classes differ only in the start value and in the result that ends the loop.

A script can change the table in `Filters`. Read the list at each call, or copy it on a change and say so in your docs.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| needs one filter | Core | with "a string" and "a number", both go to the hook, and a table goes to the original | Evaluate the list in order and stop at the first filter that matches |
| matches nothing without filters | Strict | an empty list sends every call to the original | Start with false and change it only when a filter matches. This is the opposite of AllFilter |
| shows its list | Strict | Filters gives a table that contains the filters | Keep the table in the registry and return it from __index |
| a wrong entry never matches | Strict | a number in the list raises an error, or the filter matches no call | Check each entry when you get the list, or treat a value that is not a filter as "does not match" |
<!-- checks:end -->

## See also

- [`AllFilter.new`](AllFilter.new.md): makes a call filter that matches when every filter in a list matches
- [`NotFilter.new`](NotFilter.new.md): makes a call filter that matches when another filter does not match
- [`getfilter`](getfilter.md): makes a function that sends each call to one of two functions, as a call filter decides

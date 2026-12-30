# AnyFilter.new

Makes a call filter that matches when at least one filter in a list matches. Use it when one hook handles several methods or values.

**Optional** | [Closures](../README.md#closures)

## Syntax

```luau
AnyFilter.new(Filters: {Filter}?): AnyFilter
```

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

## How to build it

Start with `false` and stop at the first filter that matches. Share the code with `AllFilter`: the two classes differ only in the start value and in the result that ends the loop.

A script can change the table in `Filters`. Read the list at each call, or copy it on a change and say so in your docs.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"AnyFilter.new"}}
```

**Core checks (1)**

<details>
<summary>needs one filter</summary>

**Expected:** with "a string" and "a number", both go to the hook, and a table goes to the original

**How to fix:** Evaluate the list in order and stop at the first filter that matches

</details>

**Edge cases (3)**

<details>
<summary>matches nothing without filters</summary>

**Expected:** an empty list sends every call to the original

**How to fix:** Start with false and change it only when a filter matches. This is the opposite of AllFilter

</details>
<details>
<summary>shows its list</summary>

**Expected:** Filters gives a table that contains the filters

**How to fix:** Keep the table in the registry and return it from \_\_index

</details>
<details>
<summary>a wrong entry never matches</summary>

**Expected:** a number in the list raises an error, or the filter matches no call

**How to fix:** Check each entry when you get the list, or treat a value that is not a filter as "does not match"

</details>
<!-- checks:end -->

## See also

- [`AllFilter.new`](AllFilter.new.md): makes a call filter that matches when every filter in a list matches
- [`NotFilter.new`](NotFilter.new.md): makes a call filter that matches when another filter does not match
- [`getfilter`](getfilter.md): makes a function that sends each call to one of two functions, as a call filter decides

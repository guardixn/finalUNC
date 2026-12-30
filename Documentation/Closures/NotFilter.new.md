# NotFilter.new

Makes a call filter that matches when another filter does not match. Use it to leave out one kind of call and hook all others.

**Optional** | [Closures](../README.md#closures)

## Syntax

```luau
NotFilter.new(Target: Filter): NotFilter
```

## Example

```luau
local HasArguments = NotFilter.new(ArgCountFilter.new(0))
local Call = getfilter(HasArguments, function()
    return "empty"
end, function(...)
    return `{select("#", ...)} arguments`
end)

print(Call()) --> empty
print(Call("a", "b")) --> 2 arguments
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Target` | `Filter` | The filter to turn around |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Filter` | `NotFilter` | A filter object for `hookfunction`, `hookmetamethod`, `oth.hook` or `getfilter` |

## Behavior

- A call that `Target` matches goes to the original. Each other call goes to the hook.
- `Target` can be every filter class, also another `NotFilter`.

The filter object has these properties:

| Property | Type | Description |
| --- | --- | --- |
| `Target` | `Filter` | The inner filter |

## Errors

| When | What happens |
| --- | --- |
| `Target` is not a filter | An error on Athena. Lynx makes a filter that never matches. |

## How to build it

Evaluate `Target` with the same arguments and return the opposite.

> [!WARNING]
> Keep "does not match" and "cannot be evaluated" apart. If a broken inner filter gives `false` and you turn it into `true`, the hook gets every call.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"NotFilter.new"}}
```

**Core checks (1)**

<details>
<summary>turns the result around</summary>

**Expected:** a call that the inner filter matches goes to the original, and all other calls go to the hook

**How to fix:** Evaluate the inner filter with the same arguments and return the opposite

</details>

**Edge cases (3)**

<details>
<summary>turns a turned result back</summary>

**Expected:** NotFilter in NotFilter gives the result of the inner filter

**How to fix:** Accept every filter class as the target, also NotFilter itself

</details>
<details>
<summary>shows the inner filter</summary>

**Expected:** Target gives the filter that it turns around

**How to fix:** Hold the inner filter with a reference that the garbage collector sees, and return the same object

</details>
<details>
<summary>a wrong target never matches</summary>

**Expected:** a table in place of the filter raises an error, or the new filter matches no call

**How to fix:** Check the target when you make the filter. If it is not a filter, the result must not become a match only because you turn it around

</details>
<!-- checks:end -->

## See also

- [`getfilter`](getfilter.md): makes a function that sends each call to one of two functions, as a call filter decides
- [`AllFilter.new`](AllFilter.new.md): makes a call filter that matches when every filter in a list matches
- [`AnyFilter.new`](AnyFilter.new.md): makes a call filter that matches when at least one filter in a list matches

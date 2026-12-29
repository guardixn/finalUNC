# NotFilter.new

Makes a call filter that matches when another filter does not match. Use it to leave out one kind of call and hook all others.

**Extended** | Closures

## Syntax

```luau
NotFilter.new(Target: Filter): NotFilter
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

## Notes for executor developers

Evaluate `Target` with the same arguments and return the opposite.

> [!WARNING]
> Keep "does not match" and "cannot be evaluated" apart. If a broken inner filter gives `false` and you turn it into `true`, the hook gets every call.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| turns the result around | Core | a call that the inner filter matches goes to the original, and all other calls go to the hook | Evaluate the inner filter with the same arguments and return the opposite |
| turns a turned result back | Strict | NotFilter in NotFilter gives the result of the inner filter | Accept every filter class as the target, also NotFilter itself |
| shows the inner filter | Strict | Target gives the filter that it turns around | Hold the inner filter with a reference that the garbage collector sees, and return the same object |
| a wrong target never matches | Strict | a table in place of the filter raises an error, or the new filter matches no call | Check the target when you make the filter. If it is not a filter, the result must not become a match only because you turn it around |
<!-- checks:end -->

## See also

- [`getfilter`](getfilter.md): makes a function that sends each call to one of two functions, as a call filter decides
- [`AllFilter.new`](AllFilter.new.md): makes a call filter that matches when every filter in a list matches
- [`AnyFilter.new`](AnyFilter.new.md): makes a call filter that matches when at least one filter in a list matches

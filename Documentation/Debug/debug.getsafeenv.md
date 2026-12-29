# debug.getsafeenv

Tells if an environment table has the `safeenv` flag. While the flag is on, Luau may use saved values of globals and does not look them up again.

**Extended** | Debug | Also: `debug.issafeenv`, `debug.isuntouched`, `isuntouched`

## Syntax

```luau
debug.getsafeenv(Target: {[any]: any} | (...any) -> ...any | thread): boolean
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Target` | table, function or thread | A table is its own environment. A function stands for its environment, and a thread for its globals. Some executors accept only tables under the `untouched` names. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `IsSafe` | boolean | `true` if the flag is on. |

## Behavior

- The flag is on the table, so all functions with this environment give the same result.
- Luau turns it off when a script uses `getfenv` or `setfenv` on the environment.

> [!WARNING]
> In Lynx, `debug.getsafeenv` is another function: it returns the environment table and turns the flag off. The flag is read with `debug.issafeenv` there. finalUNC uses that name first if it exists.

## Errors

Other types of targets are not documented. An error is usual.

## Example

```luau
local Space = {}

debug.setsafeenv(Space, true)
print(debug.getsafeenv(Space)) --> true

debug.setsafeenv(Space, false)
print(debug.getsafeenv(Space)) --> false
```

## Notes for executor developers

1. Find the table: argument 1 itself, `cl->env` for a function, or `gt` for a thread.
2. Push its `safeenv` field with `lua_pushboolean`.

**Common mistakes**

- The environment of the function that makes the call. The question is about argument 1.
- `lua_pushinteger`. The field is a byte, and 0 is a true value in Luau.

## What finalUNC checks

finalUNC gives a function its own `math.abs` through `setfenv` and calls it. Luau uses its built-in `math.abs` only while the flag is on, so the result shows the real state of the flag. Another check needs no `debug.setsafeenv`: a new table has the flag off, and a module of the game that just loaded has it on.

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| tells what Luau does with the table | Core | the result is true while a function with this environment calls the built-in math.abs, and false while it looks up math.abs in the environment | Return the safeenv field of the Luau table with lua_pushboolean. The VM reads this byte before it uses a built-in function without a lookup. Do not return a constant or a value from a list of your own |
| knows the states that Luau gives | Core | exactly false for a new table, and exactly true for a function from a module of the game that just loaded | Push the safeenv field with lua_pushboolean, because it is a byte. Luau makes each table with 0 and turns the flag on for the globals of each new script, until something calls getfenv or setfenv |
| each table has its own flag | Strict | a table with true and a table with false keep their own values | Read the flag of the table in argument 1. Do not read L->gt, the environment of the script that makes the call |
| function stands for its environment | Strict | for a function, the result is the flag of its environment table | If argument 1 is a function, read safeenv of cl->env |
<!-- checks:end -->

## See also

- [`debug.setsafeenv`](debug.setsafeenv.md): changes the flag
- [`getgenv`](../Environment/getgenv.md): explains why script environments need the flag off
- Lynx docs: <https://getlynx.gg/docs/api/debug>
- Luau performance guide: <https://luau.org/performance/>

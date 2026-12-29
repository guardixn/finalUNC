# gethwid

Returns a private text that identifies this computer or this user. Script authors use it to bind a license to one person.

**Extended** | Miscellaneous | Aliases: `get_hwid`, `get_user_identifier`

> [!WARNING]
> The value is private. Do not print it, save it in a shared file, or send it to a server that the user does not know.

## Syntax

```luau
gethwid(): string
```

## Parameters

None.

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Id` | `string` | A text that is not empty. It has no fixed format or length. |

## Behavior

- The result is the same on each call in one session, from each thread.
- Wave and Potassium describe a hardware id. Volt returns an external id of the user that does not come from the hardware.
- The value does not have to match a header that [request](../Network/request.md) sends.

## Errors

No document defines an error. An executor can raise one when it cannot make an id.

## Example

```luau
local Licensed = {
    ["id of the buyer"] = true
}

print(type(gethwid())) --> string
print(Licensed[gethwid()] == true) --> false
```

## Notes for executor developers

1. Make the id one time, and keep it for the session.
2. Return a hash and not the raw serial numbers, because each script can read the result.
3. When the read of the hardware fails, use another source or raise an error. With an empty text, all these users have the same id.

The checks compare the value only inside the script. The report never shows it or its length. One computer cannot show if two users get different ids, so a good result is shown as skipped.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| returns one text | Core | a string that is not empty. A second call and a call from another thread return the same text | Make the id one time, keep it, and return it with lua_pushlstring. If the read of the hardware data fails, use another source or raise an error. An empty text is the same for all users, and a new random value cannot identify a user |
| ignores arguments | Strict | a call with an argument returns the same id | Push the stored id. Do not return the value at stack index 1, which is the argument of the script |
| is not the name of the executor | Strict | the id differs from the result of identifyexecutor | Return a value that belongs to the computer or the user. The name of the executor is the same for everyone |
<!-- checks:end -->

## See also

- [identifyexecutor](identifyexecutor.md) names the executor

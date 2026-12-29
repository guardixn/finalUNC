# httppost

Sends a POST request like [game.HttpPost](game.HttpPost.md), but as a global function.

**Extended** | Network | Aliases: `HttpPost`, `http_post`

> [!NOTE]
> UNC and sUNC do not describe this function. Velocity, Madium and Wave have it, with two different argument lists.

## Syntax

```luau
httppost(Url: string, Data: string, ContentType: string?): string
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Url` | `string` | The full address of the server. Wave needs `game` before it. |
| `Data` | `string` | The body of the request. |
| `ContentType` | `string?` | The type of the data, such as `text/plain`. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Body` | `string` | The complete body of the reply. |

## Behavior

- The server receives the method POST and the data without a change.
- Only the calling thread waits.
- Because the argument list differs, [request](request.md) is the safer choice for a script that must run everywhere.

## Errors

A missing URL raises an error.

## Example

```luau
local HttpService = game:GetService("HttpService")
local Url = "https://httpbin.org/anything"
local Success, Text = pcall(httppost, Url, "Hello", "text/plain")

if not Success then
    Text = httppost(game, Url, "Hello", "text/plain")
end

print(HttpService:JSONDecode(Text).data) --> Hello
```

## Notes for executor developers

Accept both lists. If argument 1 is not a string, remove it from the stack and continue with the URL. Then call the function behind `game:HttpPost`, with the same blocked addresses.

Give the length of the data to the HTTP library, because a C string ends at the first zero byte.

A script can write the reply to a POST request itself. So the checks first download a picture with [request](request.md) or [game:HttpGet](game.HttpGet.md), and they are skipped when neither of them gets it.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| sends the data and returns the reply | Core | httppost(Url, Data, Type), or httppost(game, Url, Data, Type) as in Wave, sends the data and gives the body of the reply as a string | Register the C function of game:HttpPost also as a global. When argument 1 is not a string, skip it and read the URL and the data after it |
| sends the content type | Strict | the server receives the third argument as the Content-Type header | Add a Content-Type header with the argument after the data. When the script gives none, any type is correct |
| keeps binary data | Strict | all 256 byte values arrive without a change | Read the data with lua_tolstring and give its length to the HTTP library. A C string ends at the first zero byte |
| rejects missing arguments | Strict | httppost(nil) raises an error | Check the URL and the data with luaL_checklstring before you start the request |
<!-- checks:end -->

## See also

- [game.HttpPost](game.HttpPost.md)
- [request](request.md)

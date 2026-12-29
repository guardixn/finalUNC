# game.HttpPost

Sends a POST request with a body and returns the body of the reply as a string. The name and the parameters follow the engine method `HttpPostAsync`.

**Extended** | Network | Aliases: `game.HttpPostAsync`

> [!NOTE]
> UNC and sUNC do not describe this function. For a new script, [request](request.md) is the better choice, because it also gives the status.

## Syntax

```luau
game:HttpPost(Url: string, Data: string, ContentType: string?): string
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Url` | `string` | The full address of the server. |
| `Data` | `string` | The body of the request. It can hold any bytes. |
| `ContentType` | `string?` | The type of the data, such as `application/json`. Always give it, because the default differs. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Body` | `string` | The complete body of the reply. |

## Behavior

- Only the calling thread waits.
- The server receives `Data` without a change, and `ContentType` as the `Content-Type` header.
- `game:HttpPost(...)` and `game.HttpPost(game, ...)` give the same result.
- The result for a status such as 404 is not defined.

## Errors

| When | What happens |
| --- | --- |
| The URL is missing, or is not a string | An error |
| The server cannot be reached | An error in most executors |

## Example

```luau
local HttpService = game:GetService("HttpService")
local Text = game:HttpPost("https://httpbin.org/anything", "Hello", "text/plain")
local Data = HttpService:JSONDecode(Text)

print(Data.method, Data.data) --> POST Hello
```

## Notes for executor developers

Share the code with `request` and return only the `Body` field. The stack has `game` at index 1, the URL at 2, the data at 3 and the type at 4.

- Answer the name in `__index` and in `__namecall` of `game`.
- Read the data with `lua_tolstring` and give its length to the HTTP library. A C string ends at the first zero byte.
- Replace the form type that libcurl adds by itself with the third argument.

A script can write the reply to a POST request itself. So the checks first download a picture with [request](request.md) or [game:HttpGet](game.HttpGet.md), and they are skipped when neither of them gets it.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| sends the data and returns the reply | Core | the server receives the method POST and the data, and the result is the body as a string | Set the method to POST, send the third argument of the C function as the body (game is the first), and return only the body of the reply |
| works as a method of game | Core | game:HttpPost(Url, Data, Type) gives the same kind of result as game.HttpPost(game, Url, Data, Type) | A method call uses __namecall and a read of the field uses __index. Answer the name HttpPost in both metamethods of game |
| does not stop the game while it waits | Core | the game runs more frames while the server waits for half a second | Do the transfer on a worker thread. Yield the Luau thread and resume it from the task scheduler when the reply is complete |
| sends the content type | Strict | the server receives the third argument as the Content-Type header | Add a Content-Type header with the third argument. When the script gives none, any type is correct, and the engine method uses */* |
| keeps binary data | Strict | all 256 byte values arrive without a change | Read the data with lua_tolstring and give its length to the HTTP library. A C string ends at the first zero byte |
| sends large data | Strict | 200000 bytes arrive complete, and the large reply is complete too | Do not copy the data into a buffer with a fixed size, and append each part of the reply until the transfer ends |
| rejects a missing URL | Strict | game:HttpPost(nil, Data) raises an error | Check the URL with luaL_checkstring(L, 2) before you start the request. Without the check, the script waits for a request that never starts |
<!-- checks:end -->

## See also

- [request](request.md)
- [httppost](httppost.md) is the global form

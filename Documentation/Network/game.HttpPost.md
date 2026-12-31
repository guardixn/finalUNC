# game.HttpPost

Sends a POST request with a body and returns the body of the reply as a string. The name and the parameters follow the engine method `HttpPostAsync`.

**Standard** | [Network](../README.md#network) | Also named `game.HttpPostAsync`

> [!NOTE]
> UNC and sUNC do not describe this function. For a new script, [request](request.md) is the better choice, because it also gives the status.

## Syntax

```luau
game:HttpPost(Url: string, Data: string, ContentType: string?): string
```

## Example

```luau
local HttpService = game:GetService("HttpService")
local Text = game:HttpPost("https://httpbin.org/anything", "Hello", "text/plain")
local Data = HttpService:JSONDecode(Text)

print(Data.method, Data.data) --> POST Hello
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

## How to build it

Share the code with `request` and return only the `Body` field. The stack has `game` at index 1, the URL at 2, the data at 3 and the type at 4.

- Answer the name in `__index` and in `__namecall` of `game`.
- Read the data with `lua_tolstring` and give its length to the HTTP library. A C string ends at the first zero byte.
- Replace the form type that libcurl adds by itself with the third argument.

A script can write the reply to a POST request itself. So the checks count only when [request](request.md) or [game:HttpGet](game.HttpGet.md) downloads a picture from the same services.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"game.HttpPost"}}
```

**Core checks (4)**

<details>
<summary>sends the data and returns the reply</summary>

**Expected:** the server receives the method POST and the data, and the result is the body as a string

**How to fix:** Set the method to POST, send the third argument of the C function as the body (game is the first), and return only the body of the reply

</details>
<details>
<summary>works as a method of game</summary>

**Expected:** game:HttpPost(Url, Data, Type) gives the same kind of result as game.HttpPost(game, Url, Data, Type)

**How to fix:** A method call uses \_\_namecall and a read of the field uses \_\_index. Answer the name HttpPost in both metamethods of game

</details>
<details>
<summary>does not stop the game while it waits</summary>

**Expected:** the game runs more frames while the server waits for half a second

**How to fix:** Do the transfer on a worker thread. Yield the Luau thread and resume it from the task scheduler when the reply is complete

</details>
<details>
<summary>the finalUNC server gets the call</summary>

**Expected:** in the finalUNC lobby, the web server of finalUNC gets a random code from this function and signs it

**How to fix:** Send the call to the address, the method, the headers and the body that the script gives, and hand back the real reply. A cache or a reply that you make up has no signature

</details>

**Edge cases (4)**

<details>
<summary>sends the content type</summary>

**Expected:** the server receives the third argument as the Content-Type header

**How to fix:** Add a Content-Type header with the third argument. When the script gives none, any type is correct, and the engine method uses \*/\*

</details>
<details>
<summary>keeps binary data</summary>

**Expected:** all 256 byte values arrive without a change

**How to fix:** Read the data with lua\_tolstring and give its length to the HTTP library. A C string ends at the first zero byte

</details>
<details>
<summary>sends large data</summary>

**Expected:** 200000 bytes arrive complete, and the large reply is complete too

**How to fix:** Do not copy the data into a buffer with a fixed size, and append each part of the reply until the transfer ends

</details>
<details>
<summary>rejects a missing URL</summary>

**Expected:** game:HttpPost(nil, Data) raises an error

**How to fix:** Check the URL with luaL\_checkstring(L, 2) before you start the request. Without the check, the script waits for a request that never starts

</details>
<!-- checks:end -->

## See also

- [request](request.md)
- [httppost](httppost.md) is the global form

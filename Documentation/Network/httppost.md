# httppost

Sends a POST request like [game.HttpPost](game.HttpPost.md), but as a global function.

**Extra** | [Network](../README.md#network) | Also named `HttpPost`, `http_post`

> [!NOTE]
> UNC and sUNC do not describe this function. Velocity, Madium and Wave have it, with two different argument lists.

## Syntax

```luau
httppost(Url: string, Data: string, ContentType: string?): string
```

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

## How to build it

Accept both lists. If argument 1 is not a string, remove it from the stack and continue with the URL. Then call the function behind `game:HttpPost`, with the same blocked addresses.

Give the length of the data to the HTTP library, because a C string ends at the first zero byte.

A script can write the reply to a POST request itself. So the checks count only when [request](request.md) or [game:HttpGet](game.HttpGet.md) downloads a picture from the same services.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"httppost"}}
```

**Core checks (2)**

<details>
<summary>sends the data and returns the reply</summary>

**Expected:** httppost(Url, Data, Type), or httppost(game, Url, Data, Type) as in Wave, sends the data and gives the body of the reply as a string

**How to fix:** Register the C function of game:HttpPost also as a global. When argument 1 is not a string, skip it and read the URL and the data after it

</details>
<details>
<summary>the finalUNC server gets the call</summary>

**Expected:** in the finalUNC lobby, the web server of finalUNC gets a random code from this function and signs it

**How to fix:** Send the call to the address, the method, the headers and the body that the script gives, and hand back the real reply. A cache or a reply that you make up has no signature

</details>

**Edge cases (3)**

<details>
<summary>sends the content type</summary>

**Expected:** the server receives the third argument as the Content-Type header

**How to fix:** Add a Content-Type header with the argument after the data. When the script gives none, any type is correct

</details>
<details>
<summary>keeps binary data</summary>

**Expected:** all 256 byte values arrive without a change

**How to fix:** Read the data with lua\_tolstring and give its length to the HTTP library. A C string ends at the first zero byte

</details>
<details>
<summary>rejects missing arguments</summary>

**Expected:** httppost(nil) raises an error

**How to fix:** Check the URL and the data with luaL\_checklstring before you start the request

</details>
<!-- checks:end -->

## See also

- [game.HttpPost](game.HttpPost.md)
- [request](request.md)

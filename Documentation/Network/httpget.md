# httpget

Sends a GET request like [game.HttpGet](game.HttpGet.md), but as a global function that needs no method call on `game`.

**Standard** | [Network](../README.md#network) | Also named `HttpGet`, `http_get`

> [!NOTE]
> UNC and sUNC do not describe this function. Athena, Lynx, Velocity, Madium, Potassium and Wave have it.

## Syntax

```luau
httpget(Url: string): string
```

## Example

```luau
local function Download(Url)
    local Success, Text = pcall(httpget, Url)

    if Success then
        return Text
    end

    return game:HttpGet(Url)
end

print(Download("https://httpbin.org/base64/SGVsbG8=")) --> Hello
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Url` | `string` | The full address of the page or file. Wave needs `game` before it. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Body` | `string` | The complete body of the reply. |

## Behavior

- Wave documents `httpget(game, Url)`, and Potassium accepts both forms. The other docs show only `httpget(Url)`.
- Only the calling thread waits.
- The rules for blocked addresses are the ones of `game:HttpGet`.

## Errors

A missing URL raises an error. Without a connection, most executors raise an error too.

## How to build it

Register the C function of `game:HttpGet` under this name, and accept both forms. If argument 1 is a string, it is the URL. If it is a userdata, it is `game`, and the URL comes after it.

> [!WARNING]
> A second function with its own code often misses the list of blocked addresses. Use one function for all names.

One check downloads the same picture as in [game.HttpGet](game.HttpGet.md), and the other checks count only when it arrives.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"httpget"}}
```

**Core checks (4)**

<details>
<summary>returns the body as a string</summary>

**Expected:** httpget(Url), or httpget(game, Url) as in Wave, gives the complete reply, and the server received the query of the URL

**How to fix:** Register the C function of game:HttpGet also as a global. Look at the type of argument 1: a string is the URL, and a userdata is game with the URL after it

</details>
<details>
<summary>receives a file from the web</summary>

**Expected:** all 8090 bytes of a picture on the server, which no script can make up

**How to fix:** Send the request to the server, and push the body with lua\_pushlstring and its length, because a picture has zero bytes

</details>
<details>
<summary>does not stop the game while it waits</summary>

**Expected:** the game runs more frames while the server waits for half a second

**How to fix:** Yield the Luau thread and do the transfer on a worker thread, as in game:HttpGet

</details>
<details>
<summary>the finalUNC server gets the call</summary>

**Expected:** in the finalUNC lobby, the web server of finalUNC gets a random code from this function and signs it

**How to fix:** Send the call to the address, the method, the headers and the body that the script gives, and hand back the real reply. A cache or a reply that you make up has no signature

</details>

**Edge cases (1)**

<details>
<summary>rejects a missing URL</summary>

**Expected:** httpget(nil) raises an error

**How to fix:** Check the URL with luaL\_checkstring before you start the request

</details>
<!-- checks:end -->

## See also

- [game.HttpGet](game.HttpGet.md)
- [httppost](httppost.md)

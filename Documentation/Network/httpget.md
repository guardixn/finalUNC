# httpget

Sends a GET request like [game.HttpGet](game.HttpGet.md), but as a global function that needs no method call on `game`.

**Extended** | Network | Aliases: `HttpGet`, `http_get`

> [!NOTE]
> UNC and sUNC do not describe this function. Athena, Lynx, Velocity, Madium, Potassium and Wave have it.

## Syntax

```luau
httpget(Url: string): string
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

## Notes for executor developers

Register the C function of `game:HttpGet` under this name, and accept both forms. If argument 1 is a string, it is the URL. If it is a userdata, it is `game`, and the URL comes after it.

> [!WARNING]
> A second function with its own code often misses the list of blocked addresses. Use one function for all names.

One check downloads the same picture as in [game.HttpGet](game.HttpGet.md), because a script can write the reply of an echo service itself.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| returns the body as a string | Core | httpget(Url), or httpget(game, Url) as in Wave, gives the complete reply, and the server received the query of the URL | Register the C function of game:HttpGet also as a global. Look at the type of argument 1: a string is the URL, and a userdata is game with the URL after it |
| receives a file from the web | Core | all 8090 bytes of a picture on the server, which no script can make up | Send the request to the server, and push the body with lua_pushlstring and its length, because a picture has zero bytes |
| does not stop the game while it waits | Core | the game runs more frames while the server waits for half a second | Yield the Luau thread and do the transfer on a worker thread, as in game:HttpGet |
| rejects a missing URL | Strict | httpget(nil) raises an error | Check the URL with luaL_checkstring before you start the request |
<!-- checks:end -->

## See also

- [game.HttpGet](game.HttpGet.md)
- [httppost](httppost.md)

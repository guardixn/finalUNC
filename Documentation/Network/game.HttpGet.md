# game.HttpGet

Sends a GET request and returns the body of the reply as a string. Nearly every script loader uses it: `loadstring(game:HttpGet(Url))()`.

**Standard** | [Network](../README.md#network) | Also named `game.HttpGetAsync`

> [!NOTE]
> UNC and sUNC do not describe this function. Its behavior comes from the docs of the executors and from the scripts that use it.

## Syntax

```luau
game:HttpGet(Url: string, NoCache: boolean?): string
```

## Example

```luau
local Success, Text = pcall(game.HttpGet, game, "https://httpbin.org/base64/SGVsbG8=", true)

if Success and Text ~= "" then
    print(Text) --> Hello
end
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Url` | `string` | The full address of the page or file. |
| `NoCache` | `boolean?` | `true` asks for a new copy when the executor keeps old replies. Executors without a cache ignore it. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Body` | `string` | The complete body, with any bytes. It is not a table. |

## Behavior

- Only the calling thread waits. Another thread can cancel it with `task.cancel`.
- `game:HttpGet(Url)` and `game.HttpGet(game, Url)` give the same result. `workspace.Parent` works as `game` too.
- Redirects are followed, and gzip replies are decompressed.
- For a status such as 404, some executors raise an error and others return the body.
- Real and Lynx save replies. In Real, `true` as the second argument skips the saved copy. Lynx does not read that argument, so add a random value to the query of the URL when you need a new copy there.
- `game.HttpGetAsync` is the name of the engine method, and some executors open that one. Its second parameter is an `Enum.HttpRequestType`.

## Errors

| When | What happens |
| --- | --- |
| The URL is missing, or is not a string | An error |
| The server cannot be reached | An error in most executors. Real returns an empty string |

## How to build it

1. Answer the name `HttpGet` in `__namecall` and in `__index` of `game`. A hook of only one of them breaks `game.HttpGet` or `game:HttpGet`.
2. Read the URL at index 2, because index 1 is `game`. Accept each userdata of the DataModel, not one saved object.
3. Yield, do the transfer on a worker thread, and resume the thread if it still waits.
4. Push the body with `lua_pushlstring`.

If you call `lua_resume` yourself, look at `lua_hasfinalizers` when the thread has ended, and run the function from `lua_pushfinalizerfunction`. Without this, the callbacks of `coroutine.finally` never run. The scheduler of Roblox does it for you.

> [!WARNING]
> Never send the Roblox cookies of the user, and accept only `http://` and `https://`.

Usual mistakes:

- The second argument goes to the engine method. `true` is not an `Enum.HttpRequestType`, so the call fails.
- `true` turns the cache on in place of off.
- A reply arrives after `task.cancel`, and the dead thread is resumed.

A script can write the reply of an echo service itself. So one check downloads a picture of 8090 bytes and compares its bytes, and the other checks count only when this picture arrives.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"game.HttpGet"}}
```

**Core checks (5)**

<details>
<summary>returns the body as a string</summary>

**Expected:** a string with the complete reply, and the server received the query of the URL

**How to fix:** Return only the body, not the reply table of request. The first argument of the C function is game, so the URL is at index 2

</details>
<details>
<summary>receives a file from the web</summary>

**Expected:** all 8090 bytes of a picture on the server, which no script can make up

**How to fix:** Send the request to the server. Push the body with lua\_pushlstring and its length. lua\_pushstring stops at the first zero byte, so pictures and sounds arrive cut

</details>
<details>
<summary>works as a method of game</summary>

**Expected:** game:HttpGet(Url) gives the same kind of result as game.HttpGet(game, Url)

**How to fix:** A method call uses \_\_namecall and a read of the field uses \_\_index. Answer the name HttpGet in both metamethods of game

</details>
<details>
<summary>does not stop the game while it waits</summary>

**Expected:** the game runs more frames while the server waits for half a second

**How to fix:** Do the transfer on a worker thread. Yield the Luau thread and resume it from the task scheduler when the reply is complete

</details>
<details>
<summary>the call really leaves the game</summary>

**Expected:** a request with a random text reaches the web, and the result is the real reply to this text

**How to fix:** Send the call to the address, the method, the headers and the body that the script gives, and hand back the real reply. Do not answer from a cache, and do not make up a reply

</details>

**Edge cases (10)**

<details>
<summary>a waiting thread can be cancelled</summary>

**Expected:** task.cancel ends three threads that wait for a reply. They never continue, and the next request gets its own reply

**How to fix:** Keep a reference to the waiting thread, and check its state before you resume it. If the script cancelled it, drop the reply. Script hubs cancel a slow download after some seconds, and a resume of a dead thread can close the client

</details>
<details>
<summary>runs coroutine.finally of a waiting thread</summary>

**Expected:** a callback from coroutine.finally gets finished and the result of a thread that waited in game:HttpGet

**How to fix:** Resume the thread through the task scheduler of Roblox. If you call lua\_resume yourself, ask lua\_hasfinalizers when the thread has ended, then run the function from lua\_pushfinalizerfunction

</details>
<details>
<summary>receives a large reply</summary>

**Expected:** a reply of 100000 bytes is complete

**How to fix:** The HTTP library gives the body in parts. Append each part to one buffer until the transfer ends, and do not use a buffer with a fixed size

</details>
<details>
<summary>decompresses the reply</summary>

**Expected:** the plain text of a reply that the server sent with gzip

**How to fix:** Turn on automatic decompression: CURLOPT\_ACCEPT\_ENCODING with an empty string, or WINHTTP\_OPTION\_DECOMPRESSION

</details>
<details>
<summary>follows redirects</summary>

**Expected:** two 302 replies lead to the body of the last page

**How to fix:** Turn on redirects (CURLOPT\_FOLLOWLOCATION, or keep the WinHTTP default). Script links often redirect to another address

</details>
<details>
<summary>accepts true as the second argument</summary>

**Expected:** game:HttpGet(Url, true) works, because many scripts call it in this way

**How to fix:** Ignore the second argument, or use it only to skip your cache. Do not pass it to the engine method HttpGetAsync, which expects an Enum.HttpRequestType there

</details>
<details>
<summary>true as the second argument does not turn a cache on</summary>

**Expected:** two calls with true give two new ids from a page that makes ids, or the executor caches the calls without true as well

**How to fix:** When the second argument is true, do not read your cache and do not let the HTTP library use its own. A test for the wrong value turns the cache on in place of off

</details>
<details>
<summary>accepts game from workspace.Parent</summary>

**Expected:** game.HttpGet(workspace.Parent, Url) gives the reply, because workspace.Parent is the same DataModel

**How to fix:** Check that the first argument is an Instance of the class DataModel. Do not compare it with one saved userdata. Dex and other tools get game in this way

</details>
<details>
<summary>rejects a missing URL</summary>

**Expected:** game:HttpGet(nil) raises an error

**How to fix:** Check the URL with luaL\_checkstring(L, 2) before you start the request. Without the check, the script waits for a request that never starts

</details>
<details>
<summary>leaves an encoded URL as it is</summary>

**Expected:** a query with %2F, %20, %26 and %3D reaches the server with exactly these signs

**How to fix:** Pass the URL to the HTTP library without a change. If you encode it again, %20 becomes %2520, and the server gets another value

</details>
<!-- checks:end -->

## See also

- [request](request.md) also gives the status and the headers
- [httpget](httpget.md) is the global form
- [game.HttpPost](game.HttpPost.md) sends data

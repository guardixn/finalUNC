# request

Sends one HTTP request, waits for the reply and returns it as a table. It is the general function for web services: you select the method, the headers and the body, and you see the status.

**Standard** | Network | Aliases: `http_request`, `http.request`, `syn.request`, `httprequest`, `httpRequest`

## Syntax

```luau
type RequestOptions = {
    Url: string,
    Method: string,
    Headers: {[string]: string}?,
    Body: string?,
    Cookies: {[string]: string}?
}

type Reply = {
    Success: boolean,
    StatusCode: number,
    StatusMessage: string,
    Headers: {[string]: string},
    Body: string
}

request(Options: RequestOptions): Reply
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Options.Url` | `string` | The full address with `http://` or `https://`. |
| `Options.Method` | `string` | `GET`, `POST`, `PUT`, `PATCH`, `DELETE`, `HEAD` or `OPTIONS`, in capital letters. |
| `Options.Headers` | `{[string]: string}?` | The headers of the request. |
| `Options.Body` | `string?` | The data to send. It can hold any bytes. |
| `Options.Cookies` | `{[string]: string}?` | Names and values for the `Cookie` header. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Success` | `boolean` | `true` for the status codes 200 to 299. |
| `StatusCode` | `number` | The HTTP status, such as 200 or 404. |
| `StatusMessage` | `string` | The text of the status, such as `OK`. |
| `Headers` | `{[string]: string}` | The headers of the reply. |
| `Body` | `string` | The complete body, or an empty string. |

## Behavior

- Only the calling thread waits. Another thread can cancel it with `task.cancel`.
- A 404 or 500 is a normal return with `Success = false`.
- Redirects are followed. After a 307 or 308, the same method and body are sent again.
- gzip and deflate replies are decompressed.
- A `Body` without a `Content-Type` header is sent as plain data, not as a web form.
- Header names can be in lower case, because HTTP/2 sends them so. Compare them without case.

> [!WARNING]
> sUNC executors add a `User-Agent`, a `PREFIX-User-Identifier` and a `PREFIX-Fingerprint` header, and Volt adds a `Volt-Signature`. A server can recognize the user with them. An echo service sends them back, so do not share its reply.

Executors differ in these points:

- sUNC and UNC require `Method`. Volt, Real, Athena, Wave and Volcano send a `GET` without it. An error is also correct, so always give the method.
- `StatusMessage` is `OK` in the sUNC example and `HTTP/1.1 200 OK` in the UNC example.
- Without a connection, most raise an error, some return `Success = false`, and Real returns a text with the reason.
- Real does not accept `HEAD` and `OPTIONS`, and Volcano does not accept `OPTIONS`, although sUNC lists them. The Volt page does not list `Cookies`.
- Lynx sends no `Body` with `DELETE`. HTTP gives such a body no meaning, so put the data into the URL.
- A header that the server sends two times can have both values with a comma, or only one of them.

## Errors

| When | What happens |
| --- | --- |
| The argument is not a table, or it has no `Url` | An error |
| The server cannot be reached | An error, `Success = false`, or a text |

## Example

```luau
local HttpService = game:GetService("HttpService")

local Success, Reply = pcall(request, {
    Url = "https://httpbin.org/anything",
    Method = "POST",
    Headers = {
        ["Content-Type"] = "application/json"
    },
    Body = HttpService:JSONEncode({score = 100})
})

if Success and type(Reply) == "table" and Reply.Success then
    local Data = HttpService:JSONDecode(Reply.Body)

    print(Reply.StatusCode, Data.method, Data.data) --> 200 POST {"score":100}
end
```

## Notes for executor developers

1. Check the table and copy all fields. Read `Body` with `lua_tolstring` and its length.
2. Yield the Luau thread with `lua_yield`, and do the transfer on a worker thread.
3. Keep the buffer, the headers and a reference to the waiting thread in one object for each request.
4. Append each part that the write callback gets.
5. Resume the thread from the Roblox task scheduler, but only if it still waits.

If you call `lua_resume` yourself, look at `lua_hasfinalizers` when the thread has ended, and run the function from `lua_pushfinalizerfunction`. Without this, the callbacks of `coroutine.finally` never run. The scheduler of Roblox does it for you.

> [!TIP]
> Script hubs cancel a slow download with `task.cancel`. If the reply arrives later and you resume the dead thread, the client can close.

Settings for libcurl:

- Set `CURLOPT_POSTFIELDSIZE_LARGE` before `CURLOPT_COPYPOSTFIELDS`. Add `CURLOPT_CUSTOMREQUEST` for `PUT`, `PATCH` and `DELETE`, and `CURLOPT_NOBODY` for `HEAD`.
- Remove the default type `application/x-www-form-urlencoded` when the script gives no `Content-Type`.
- Set `CURLOPT_ACCEPT_ENCODING` to an empty string, and turn on `CURLOPT_FOLLOWLOCATION`.
- Take the text of the status from your own table when the reply has none. HTTP/2 does not send it.

The checks use the public echo services httpbin.io, httpbingo.org and httpbin.org. They send only random text and fixed bytes, and the report never shows a body or a header value. A script can write an echo itself, so one check downloads a picture of 8090 bytes from the same services and compares its bytes. The other checks count only when this picture arrives. If no service answers, also not through `game:HttpGet`, the checks are skipped.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| returns a complete reply table | Core | a table with Success = true, StatusCode = 200, a StatusMessage string, a Body string and the reply headers as strings | Fill all five fields before you resume the thread. Push the status with lua_pushinteger, not as text, and put each reply header into the Headers table under its name |
| sends the query and the headers | Core | the server receives the query of the URL and the header that the script gave | Send the URL with its query string, and add each entry of Headers to the request (CURLOPT_HTTPHEADER or WinHttpAddRequestHeaders). Read the value of each entry, not only its name |
| receives a file from the web | Core | Body has all 8090 bytes of a picture on the server, which no script can make up | Send the request to the server. Push Body with lua_pushlstring and its length, because a picture has zero bytes, and append each part that the write callback gets |
| sends the body of a POST request | Core | the server receives the method POST and the same UTF-8 text | Pass Method to the HTTP library and send Body with its real length. In libcurl, set CURLOPT_POSTFIELDSIZE_LARGE before CURLOPT_COPYPOSTFIELDS |
| returns a 404 as a normal reply | Core | no error, and StatusCode = 404 | Raise an error only when there is no HTTP reply. An error status is a reply too, and the script reads it from StatusCode |
| does not stop the game while it waits | Core | the game runs more frames while the server waits for half a second | Do the transfer on a worker thread. Yield the Luau thread with lua_yield, and resume it from the Roblox task scheduler when the reply is complete |
| a waiting thread can be cancelled | Strict | task.cancel ends three threads that wait for a reply. They never continue, and the next request gets its own reply | Keep a reference to the waiting thread, and check its state before you resume it. If the script cancelled it, drop the reply. Script hubs cancel a slow download after some seconds, and a resume of a dead thread can close the client |
| runs coroutine.finally of a waiting thread | Strict | a callback from coroutine.finally gets finished and the result of a thread that waited in request | Resume the thread through the task scheduler of Roblox. If you call lua_resume yourself, ask lua_hasfinalizers when the thread has ended, then run the function from lua_pushfinalizerfunction |
| Success is false for a 404 | Strict | Success is false when the status is not from 200 to 299 | Set Success = StatusCode >= 200 and StatusCode < 300, as Real and Volcano document it. The result of the transfer (CURLE_OK) tells only that a reply arrived |
| StatusMessage is the text of the status | Strict | StatusMessage has OK for 200 and Not Found for 404, in any letter case | HTTP/2 sends no reason phrase. When the wire has none, take the text from a table of the standard phrases, such as 404 = Not Found |
| adds a User-Agent header | Strict | the server receives a User-Agent header that is not empty | Set a default User-Agent such as ExecutorName/1.0 (CURLOPT_USERAGENT or the first argument of WinHttpOpen). Some servers refuse a request that has none |
| uses GET when Method is missing | Strict | a table with only Url sends a GET request, or it raises an error, because sUNC and UNC require Method | Set the method to GET before you read the options table, and replace it only if the Method field is not nil. Never send another method |
| supports PUT, PATCH and DELETE | Strict | the server receives each method, and the body of PUT and PATCH | Set CURLOPT_CUSTOMREQUEST to the method, and send the body also for PUT and PATCH, not only for POST |
| supports HEAD | Strict | HEAD gives the status 200 with an empty Body | Accept the method, because sUNC lists it, and set CURLOPT_NOBODY for it. Without this option the client waits for a body that never comes |
| supports OPTIONS | Strict | OPTIONS gives the list of methods that the server allows | Accept the method, because sUNC lists it, and send it with CURLOPT_CUSTOMREQUEST. Do not replace it with GET |
| keeps binary data | Strict | all 256 byte values arrive at the server without a change | Read Body with lua_tolstring and give its length to the HTTP library, because a C string ends at the first zero byte |
| sends large data | Strict | 200000 bytes arrive complete, and the large reply is complete too | Do not copy Body into a buffer with a fixed size. In the write callback, append each part and do not keep only the last one |
| sends a body without a type as plain data | Strict | a POST request with a Body and no Content-Type header is not sent as a form | libcurl adds the type application/x-www-form-urlencoded to each POST body, and the server then reads the text as a form. When the script gives no Content-Type, remove this default with the header line Content-Type: and no value |
| decompresses the reply | Strict | Body has the plain text of a reply that the server sent with gzip | Turn on automatic decompression: CURLOPT_ACCEPT_ENCODING with an empty string, or WINHTTP_OPTION_DECOMPRESSION. The raw data starts with the bytes 1F 8B |
| follows redirects | Strict | two 302 replies lead to the last page | Turn on redirects (CURLOPT_FOLLOWLOCATION, or keep the WinHTTP default). Many download links depend on this |
| a 307 redirect repeats the request | Strict | after a 307 reply, the new address gets the same method and the same body | After a 307 or 308, send the method and the body again. Only a 301, 302 or 303 can change a POST into a GET |
| sends the Cookies field | Strict | the server receives each entry of Cookies in the Cookie header | Join the entries of the Cookies table as name=value with a semicolon and a space between them, and send them as one Cookie header (CURLOPT_COOKIE) |
| two requests at the same time get their own replies | Strict | each thread receives the reply to its own request | Keep the reply buffer, the headers and the waiting thread in one object for each request. A static buffer or one global waiting thread mixes the replies |
| rejects missing options | Strict | request(nil) raises an error | Check the argument with luaL_checktype(L, 1, LUA_TTABLE) before you start the request |
| a server that does not exist is not a success | Strict | an error, a text with the reason, or Success = false | When the transfer fails, raise an error in the waiting thread or return Success = false. Never return Success = true without a status from a server |
<!-- checks:end -->

## See also

- [game.HttpGet](game.HttpGet.md) returns only the body
- [WebSocket.connect](WebSocket.connect.md) keeps a connection open

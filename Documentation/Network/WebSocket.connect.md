# WebSocket.connect

Opens a WebSocket connection and returns an object that sends and receives messages. Use it when a server must reach the script at any time, for example for a chat or a remote control.

**Standard** | [Network](../README.md#network) | Also named `WebSocket.new`, `websocket.connect`, `syn.websocket.connect`

## Syntax

```luau
type WebSocket = {
    Send: (self: WebSocket, Message: string) -> (),
    Close: (self: WebSocket) -> (),
    OnMessage: Signal<string>,
    OnClose: Signal<>
}

WebSocket.connect(Url: string): WebSocket
```

## Example

```luau
local Socket = WebSocket.connect("wss://httpbin.io/websocket/echo")
local Received = nil

Socket.OnMessage:Connect(function(Message)
    Received = Message
end)

Socket.OnClose:Connect(function()
    print("closed")
end)

Socket:Send("hello")

repeat
    task.wait()
until Received

print(Received) --> hello
Socket:Close() --> closed
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Url` | `string` | The address of the server. It starts with `wss://` (encrypted) or `ws://`. |

## Returns

A table or a userdata with these members:

| Name | Type | Description |
| --- | --- | --- |
| `Send(Message)` | method | Sends one text message. |
| `Close()` | method | Ends the connection. |
| `OnMessage` | signal | Fires with the text of each message that arrives. |
| `OnClose` | signal | Fires when the connection ends. |

## Behavior

- `connect` waits until the server accepts the connection.
- `OnMessage` fires one time for each message, in the order of the server. A large message is not split.
- A text message must be valid UTF-8. It can contain zero bytes.
- `OnClose` fires after `Close`, and also when the server ends the connection.
- `Send` after `Close` has no effect in Volt, Real and Lynx. In other executors it can raise an error.
- `Send(Bytes, true)` sends a binary message in Volt, Real and Lynx.
- The signals have `Connect`, and the connection has `Disconnect`. Their type can be `RBXScriptSignal`, a custom object or a table.

> [!TIP]
> Volt connects again by itself after the server ends the connection. Call `Close` when you do not need the socket any more.

## Errors

| When | What happens |
| --- | --- |
| The URL is missing, or is not a string | An error |
| The server cannot be reached, or it is not a WebSocket server | An error with the reason, as Volt and Synapse X document it. Use `pcall` |

## How to build it

1. Use TLS for `wss://` and none for `ws://`. The ports are 443 and 80.
2. Return only after the status 101 and a correct `Sec-WebSocket-Accept` header. Raise an error for everything else.
3. Collect the parts of a message until the FIN bit is set. In WinHTTP, wait for a buffer type that is not a `FRAGMENT` type.
4. Put each event in one queue, and fire it from the task scheduler. This also keeps the order.
5. End a connection in one function. Call it from `Close`, from a close frame, from the end of the stream and from a read error. A flag makes sure that `OnClose` fires one time.

> [!WARNING]
> The Luau object can live longer than the native socket. Count the references, and check the closed flag in `Send` and `Close`.

A frame length has three forms: 7 bits up to 125, a 2-byte number up to 65535, and an 8-byte number above that. Frames of the client must have a mask.

The checks use the public echo servers httpbin.io, echo.websocket.org and httpbingo.org. They send only random text and fixed bytes. One check connects to a web page whose address ends like the one of an echo server. A function that only gives the text back, without a connection, answers there too.

The checks count only when [request](request.md) or [game:HttpGet](game.HttpGet.md) downloads a real picture from the web. This is no full proof: a function that knows the addresses of these servers can still write the echo itself.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"WebSocket.connect"}}
```

**Core checks (4)**

<details>
<summary>sends and receives a text message</summary>

**Expected:** a random text comes back from an echo server through OnMessage

**How to fix:** Return an object with Send, Close, OnMessage and OnClose. Send one masked text frame for each Send call, and fire OnMessage with the text of each frame that arrives

</details>
<details>
<summary>Close fires OnClose</summary>

**Expected:** OnClose fires after the script calls Close

**How to fix:** Fire OnClose from the one function that ends a connection, so a local close and a remote close both reach it

</details>
<details>
<summary>a web page sends no messages</summary>

**Expected:** connect to a page without WebSocket support raises an error. A socket is only accepted here if it sends nothing back

**How to fix:** Open a real connection, and check the reply of the server. The status must be 101, and Sec-WebSocket-Accept must fit the key that you sent

</details>
<details>
<summary>the finalUNC server gets the call</summary>

**Expected:** in the finalUNC lobby, the web server of finalUNC gets a random code from this function and signs it

**How to fix:** Send the call to the address, the method, the headers and the body that the script gives, and hand back the real reply. A cache or a reply that you make up has no signature

</details>

**Edge cases (11)**

<details>
<summary>OnClose fires one time after Close</summary>

**Expected:** one event, also when the script calls Close again

**How to fix:** Keep a closed flag in the socket object. Set it before you fire OnClose, and return at once when it is already set

</details>
<details>
<summary>keeps UTF-8 text and zero bytes</summary>

**Expected:** a text with a zero byte, Cyrillic letters and an emoji comes back with the same bytes

**How to fix:** Use lua\_tolstring in Send and lua\_pushlstring for OnMessage. A zero byte is valid UTF-8, but it ends a C string

</details>
<details>
<summary>sends and receives large messages</summary>

**Expected:** messages of 125, 126, 65535 and 65536 bytes come back, each one in a single event

**How to fix:** A frame has a 7-bit length up to 125, then 126 with 2 bytes, then 127 with 8 bytes. Collect the parts of a message until the FIN bit is set (in WinHTTP, until the type is not a FRAGMENT type), then fire OnMessage one time

</details>
<details>
<summary>keeps the order of messages</summary>

**Expected:** 20 messages come back in the order in which the script sent them, and none is lost or repeated

**How to fix:** Put received messages in one queue (first in, first out) and fire them from the task scheduler. Do not start a new thread for each message

</details>
<details>
<summary>binary messages keep their bytes</summary>

**Expected:** if Send(Bytes, true) works, all 256 byte values come back without a change

**How to fix:** Use opcode 2 when the second argument is true, and do not convert the bytes. Give the bytes to OnMessage as a string with its length, and true as the second argument

</details>
<details>
<summary>connects without encryption</summary>

**Expected:** a text comes back from an echo server with a ws:// address

**How to fix:** Read the scheme of the URL. Use port 80 without TLS for ws://, and port 443 with TLS for wss://. In WinHTTP, set WINHTTP\_FLAG\_SECURE only for wss://

</details>
<details>
<summary>OnClose fires when the server closes</summary>

**Expected:** OnClose fires after the server ends the connection

**How to fix:** In the read loop, treat a close frame, the end of the TCP stream and a read error as a closed connection, and call the same function that Close uses

</details>
<details>
<summary>a failed connection raises an error</summary>

**Expected:** a missing URL, a URL without a server, a server that does not exist and a page that answers 200 instead of 101 raise an error

**How to fix:** Check the argument with luaL\_checkstring. Wait until the handshake ends, and raise an error with the reason if it fails. If you return nil, the script stops later at Socket.OnMessage, and nobody sees the reason

</details>
<details>
<summary>no message arrives after Close</summary>

**Expected:** a Send after Close does nothing or raises an error, and its text never comes back

**How to fix:** Check the closed flag at the start of Send. Keep the native socket alive with a reference count while the Luau object exists, because a freed handle can crash the game

</details>
<details>
<summary>two sockets do not share messages</summary>

**Expected:** each socket receives only the messages of its own connection

**How to fix:** Give each connection its own object with its own signals. Do not keep the handlers in one global list

</details>
<details>
<summary>a disconnected handler gets no messages</summary>

**Expected:** after Disconnect only the other handler of OnMessage runs

**How to fix:** Remove the handler from the list of the signal in Disconnect. A real RBXScriptSignal from a BindableEvent does this for you

</details>
<!-- checks:end -->

## See also

- [request](request.md) sends one request and ends

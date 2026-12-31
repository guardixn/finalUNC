local Bytes = require("@finalUNC/Support/Files/Bytes")
local Network = require("@finalUNC/Support/Network/Network")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")
local WebProof = require("@finalUNC/Support/Network/WebProof")
local WebSockets = require("@finalUNC/Support/Network/WebSockets")

type Test = Types.TestOf<"WebSocket.connect">

local Definition: Types.Definition = {
    Name = "WebSocket.connect",
    Category = "Network",
    Tier = "Standard",
    Aliases = { "WebSocket.new", "websocket.connect", "syn.websocket.connect" },
    Lane = "WebSocket",
    Timeout = 120,
    Purpose = "Opens a WebSocket connection and returns an object that sends and receives messages",
    Signature = "WebSocket.connect(Url: string): {Send: (self, Message: string) -> (), Close: (self) -> (), OnMessage: Signal<string>, OnClose: Signal<>}",
    Cases = Proof.AfterEach(Network.NewWebProof(), {
        {
            Name = "sends and receives a text message",
            Level = "Core",
            Expect = "a random text comes back from an echo server through OnMessage",
            Fix = "Return an object with Send, Close, OnMessage and OnClose. Send one masked text frame for each Send call, and fire OnMessage with the text of each frame that arrives",
            Run = function(Test: Test)
                WebSockets.Live(Test, true)
            end,
        },
        {
            Name = "Close fires OnClose",
            Level = "Core",
            Expect = "OnClose fires after the script calls Close",
            Fix = "Fire OnClose from the one function that ends a connection, so a local close and a remote close both reach it",
            Run = function(Test: Test)
                WebSockets.Talk(Test, "OnClose after Close", function(Link: WebSockets.Link): string?
                    local Success: boolean = pcall(function(): ()
                        Link.Socket:Close()
                    end)

                    if not Success then
                        return "an error from Close"
                    end

                    local Fired: boolean = Test:Until(function(): boolean
                        return Link.Closes > 0
                    end, 12)

                    return not Fired and "OnClose did not fire in 12 seconds" or nil
                end)
            end,
        },
        {
            Name = "a web page sends no messages",
            Level = "Core",
            Expect = "connect to a page without WebSocket support raises an error. A socket is only accepted here if it sends nothing back",
            Fix = "Open a real connection, and check the reply of the server. The status must be 101, and Sec-WebSocket-Accept must fit the key that you sent",
            Run = WebSockets.CheckPage,
        },
        {
            Name = "OnClose fires one time after Close",
            Level = "Strict",
            Expect = "one event, also when the script calls Close again",
            Fix = "Keep a closed flag in the socket object. Set it before you fire OnClose, and return at once when it is already set",
            Run = function(Test: Test)
                WebSockets.Talk(Test, "the number of OnClose events", function(Link: WebSockets.Link): string?
                    for _ = 1, 2 do
                        pcall(function(): ()
                            Link.Socket:Close()
                        end)

                        Test:Until(function(): boolean
                            return Link.Closes > 0
                        end, 12)
                    end

                    Test:Until(function(): boolean
                        return Link.Closes > 1
                    end, 0.5)

                    return Link.Closes ~= 1 and `{Link.Closes} events` or nil
                end)
            end,
        },
        {
            Name = "keeps UTF-8 text and zero bytes",
            Level = "Strict",
            Expect = "a text with a zero byte, Cyrillic letters and an emoji comes back with the same bytes",
            Fix = "Use lua_tolstring in Send and lua_pushlstring for OnMessage. A zero byte is valid UTF-8, but it ends a C string",
            Run = function(Test: Test)
                WebSockets.Talk(
                    Test,
                    "a text with a zero byte and UTF-8 letters",
                    function(Link: WebSockets.Link): string?
                        return WebSockets.Echo(Test, Link, `{Test:Random()}\0\208\191\226\156\147\240\159\152\128`)
                    end
                )
            end,
        },
        {
            Name = "sends and receives large messages",
            Level = "Strict",
            Expect = "messages of 125, 126, 65535 and 65536 bytes come back, each one in a single event",
            Fix = "A frame has a 7-bit length up to 125, then 126 with 2 bytes, then 127 with 8 bytes. Collect the parts of a message until the FIN bit is set (in WinHTTP, until the type is not a FRAGMENT type), then fire OnMessage one time",
            Run = function(Test: Test)
                WebSockets.Talk(Test, "a large message", function(Link: WebSockets.Link): string?
                    for _, Size: number in { 125, 126, 65535, 65536 } do
                        local Start: string = `{Size} {Test:Random()} `
                        local Problem: string? = WebSockets.Echo(Test, Link, `{Start}{string.rep("x", Size - #Start)}`)

                        if Problem then
                            return `{Size} bytes: {Problem}`
                        end
                    end

                    return nil
                end)
            end,
        },
        {
            Name = "keeps the order of messages",
            Level = "Strict",
            Expect = "20 messages come back in the order in which the script sent them, and none is lost or repeated",
            Fix = "Put received messages in one queue (first in, first out) and fire them from the task scheduler. Do not start a new thread for each message",
            Run = function(Test: Test)
                WebSockets.Talk(Test, "the order of 20 messages", function(Link: WebSockets.Link): string?
                    local Marker: string, Sent: { string } = Test:Random(), {}

                    for Number = 1, 20 do
                        table.insert(Sent, `{Marker} {Number}`)

                        local Problem: string? = WebSockets.Say(Link, Sent[Number])

                        if Problem then
                            return Problem
                        end
                    end

                    local Problem: string? = WebSockets.Hear(Test, Link, Sent[20])

                    if Problem then
                        return `the last message: {Problem}`
                    end

                    local Received: { string } = {}

                    for _, v: unknown in Link.Messages do
                        if type(v) == "string" and string.find(v, Marker, 1, true) then
                            table.insert(Received, v)
                        end
                    end

                    return table.concat(Received, "\n") ~= table.concat(Sent, "\n")
                            and `a different list with {#Received} messages`
                        or nil
                end)
            end,
        },
        {
            Name = "binary messages keep their bytes",
            Level = "Strict",
            Expect = "if Send(Bytes, true) works, all 256 byte values come back without a change",
            Fix = "Use opcode 2 when the second argument is true, and do not convert the bytes. Give the bytes to OnMessage as a string with its length, and true as the second argument",
            Run = function(Test: Test)
                local Link = WebSockets.NeedStrictServer(Test)
                local Problem: string? = WebSockets.Say(Link, Bytes.All, true)

                Test:Until(function(): boolean
                    return #Link.Messages > 0 or Link.Closes > 0
                end, not Problem and 6 or 0)

                local Same: boolean = Bytes.Difference(Link.Messages[1], Bytes.All) == nil

                if #Link.Messages == 0 or not Same and Link.Kinds[1] ~= "true" then
                    Test:Skip("this executor has no binary parameter for Send, and no standard requires it")
                end

                Bytes.Equal(Test, Link.Messages[1], Bytes.All, "the binary message")
                Test:OneOf(Link.Kinds[1], { "true", "nil" }, "the second argument of OnMessage for a binary message")
            end,
        },
        {
            Name = "connects without encryption",
            Level = "Strict",
            Expect = "a text comes back from an echo server with a ws:// address",
            Fix = "Read the scheme of the URL. Use port 80 without TLS for ws://, and port 443 with TLS for wss://. In WinHTTP, set WINHTTP_FLAG_SECURE only for wss://",
            Run = function(Test: Test)
                WebSockets.TalkPlain(Test, "a text message over ws://", function(Link: WebSockets.Link): string?
                    return WebSockets.Echo(Test, Link, Test:Random())
                end)
            end,
        },
        {
            Name = "OnClose fires when the server closes",
            Level = "Strict",
            Expect = "OnClose fires after the server ends the connection",
            Fix = "In the read loop, treat a close frame, the end of the TCP stream and a read error as a closed connection, and call the same function that Close uses",
            Run = function(Test: Test)
                WebSockets.TalkLimited(Test, "OnClose after the server closed", function(Link: WebSockets.Link): string?
                    local Problem: string? = WebSockets.Echo(Test, Link, Test:Random(50))
                        or WebSockets.Say(Link, Test:Random(200))

                    if Problem then
                        return Problem
                    end

                    local Fired: boolean = Test:Until(function(): boolean
                        return Link.Closes > 0
                    end, 12)

                    return not Fired and "OnClose did not fire in 12 seconds" or nil
                end)
            end,
        },
        {
            Name = "a failed connection raises an error",
            Level = "Strict",
            Expect = "a missing URL, a URL without a server, a server that does not exist and a page that answers 200 instead of 101 raise an error",
            Fix = "Check the argument with luaL_checkstring. Wait until the handshake ends, and raise an error with the reason if it fails. If you return nil, the script stops later at Socket.OnMessage, and nobody sees the reason",
            Run = function(Test: Test)
                WebSockets.Live(Test)
                Network.MustRaise(Test, "WebSocket.connect(nil)", nil)
                Network.MustRaise(Test, "a URL without a server", "wss://")
                Network.MustRaise(Test, "connect to a server that does not exist", `wss://{Test:Random()}.invalid/`)
                Network.MustRaise(Test, "connect to a web page", "wss://httpbin.io/get")
            end,
        },
        {
            Name = "no message arrives after Close",
            Level = "Strict",
            Expect = "a Send after Close does nothing or raises an error, and its text never comes back",
            Fix = "Check the closed flag at the start of Send. Keep the native socket alive with a reference count while the Luau object exists, because a freed handle can crash the game",
            Run = function(Test: Test)
                WebSockets.Talk(Test, "a Send after Close", function(Link: WebSockets.Link): string?
                    local Text: string = Test:Random()

                    pcall(function(): ()
                        Link.Socket:Close()
                    end)

                    WebSockets.Say(Link, Text)

                    local Came: boolean = Test:Until(function(): boolean
                        return WebSockets.Has(Link, Text)
                    end, 0.5)

                    return Came and "the text of the Send came back" or nil
                end)
            end,
        },
        {
            Name = "two sockets do not share messages",
            Level = "Strict",
            Expect = "each socket receives only the messages of its own connection",
            Fix = "Give each connection its own object with its own signals. Do not keep the handlers in one global list",
            Run = function(Test: Test)
                WebSockets.Talk(Test, "the messages of two open sockets", function(Link: WebSockets.Link): string?
                    local One: string, Two: string = Test:Random(), Test:Random()
                    local Other, Problem: string? = WebSockets.Dial(Test, Link.Url)

                    if not Other then
                        return `the second socket: {Problem}`
                    end

                    Problem = WebSockets.Say(Link, One)
                        or WebSockets.Echo(Test, Other, Two)
                        or WebSockets.Hear(Test, Link, One)

                    if Problem then
                        return Problem
                    end

                    local Mixed: boolean = Test:Until(function(): boolean
                        return WebSockets.Has(Link, Two) or WebSockets.Has(Other, One)
                    end, 0.3)

                    return Mixed and "a socket received the message of the other socket" or nil
                end)
            end,
        },
        {
            Name = "a disconnected handler gets no messages",
            Level = "Strict",
            Expect = "after Disconnect only the other handler of OnMessage runs",
            Fix = "Remove the handler from the list of the signal in Disconnect. A real RBXScriptSignal from a BindableEvent does this for you",
            Run = function(Test: Test)
                WebSockets.Talk(Test, "a handler after Disconnect", function(Link: WebSockets.Link): string?
                    local One: string, Two: string, Heard: { [string]: boolean } = Test:Random(), Test:Random(), {}
                    local Connection = Link.Socket.OnMessage:Connect(function(Message: string): ()
                        Heard[Message] = true
                    end)

                    local Problem: string? = WebSockets.Echo(Test, Link, One)

                    if Problem then
                        return Problem
                    end

                    if
                        not Test:Until(function(): boolean
                            return Heard[One]
                        end, 2)
                    then
                        return "the second handler did not run while it was connected"
                    end

                    Connection:Disconnect()

                    Problem = WebSockets.Echo(Test, Link, Two)

                    return Problem or Heard[Two] and "the disconnected handler ran" or nil
                end)
            end,
        },
        WebProof.Case("WebSocket"),
    }),
}

return Definition

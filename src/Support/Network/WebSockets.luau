local EchoServers = require("@finalUNC/Support/Network/EchoServers")
local Env = require("@finalUNC/Shared/Env")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"WebSocket.connect">
type Socket = ExecutorTypes.WebSocket

type Server = {
    Url: string,
    Page: string,
}

export type Link = {
    Socket: Socket,
    Url: string,
    Messages: { unknown },
    Kinds: { string },
    Closes: number,
}

type Talk = (Link: Link) -> string?

local WebSockets = {}

local DialSeconds: number, ReplySeconds: number = 10, 8

local Servers: { Server } = {
    { Url = "wss://httpbin.io/websocket/echo", Page = "https://httpbin.io/get" },
    { Url = "wss://echo.websocket.org/", Page = "https://echo.websocket.org/" },
    { Url = "wss://httpbingo.org/websocket/echo", Page = "https://httpbingo.org/get" },
}

local Home: Server = {
    Url = "wss://finalunc.cloud/web/socket",
    Page = "https://finalunc.cloud/web/get",
}

local PlainServers: { Server } = {
    { Url = "ws://httpbin.io/websocket/echo", Page = "http://httpbin.io/get" },
    { Url = "ws://httpbingo.org/websocket/echo", Page = "http://httpbingo.org/get" },
}

local function Listen(Test: Test, Socket: Socket, Url: string): Link
    if type(Socket) ~= "table" and type(Socket) ~= "userdata" then
        Test:Fail("the type of the socket", "table or userdata", typeof(Socket))
    end

    Test:Defer(function(): ()
        pcall(EchoServers.Close, Socket)
    end)

    local Link: Link = {
        Socket = Socket,
        Url = Url,
        Messages = {},
        Kinds = {},
        Closes = 0,
    }

    local function AddHandler(Name: "OnMessage" | "OnClose", Handler: (...unknown) -> ()): ()
        local Signal: any = Env.Read(Socket, Name)

        Test:Runs(`{Name}:Connect of the socket`, function(): ()
            Test:Connect(Signal, Handler)
        end)
    end

    AddHandler("OnMessage", function(Message: unknown, Kind: unknown): ()
        table.insert(Link.Messages, Message)
        Link.Kinds[#Link.Messages] = tostring(Kind)
    end)
    AddHandler("OnClose", function(): ()
        Link.Closes += 1
    end)

    return Link
end

local function Connect(Test: Test, Url: string): (string, any)
    local State, Socket = EchoServers.Attempt(DialSeconds, function(): Socket
        return Test.Target(Url)
    end, EchoServers.Close)

    return State, Socket
end

function WebSockets.Dial(Test: Test, Url: string): (Link?, string?, boolean?)
    local State: string, Socket: any = Connect(Test, Url)

    if State == "raised" then
        return nil, "an error from connect", true
    elseif State == "silent" then
        return nil, `no result from connect in {DialSeconds} seconds`, true
    end

    return Listen(Test, Socket, Url), nil, nil
end

function WebSockets.Say(Link: Link, Text: string, IsBinary: boolean?): string?
    local Success: boolean = pcall(function(): ()
        if IsBinary then
            Link.Socket:Send(Text, true)
            return
        end

        Link.Socket:Send(Text)
    end)

    return not Success and "an error from Send" or nil
end

function WebSockets.Has(Link: Link, Text: string): boolean
    return table.find(Link.Messages, Text) ~= nil
end

function WebSockets.Hear(Test: Test, Link: Link, Text: string): string?
    if Test:Until(function(): boolean
        return WebSockets.Has(Link, Text)
    end, ReplySeconds) then
        return nil
    end

    for _, v: unknown in Link.Messages do
        if type(v) ~= "string" then
            return `OnMessage gave a value of type {typeof(v)} instead of a string`
        end
    end

    local Count: number = #Link.Messages

    return `the message did not come back, and OnMessage fired {Count} {Count == 1 and "time" or "times"}`
end

function WebSockets.Echo(Test: Test, Link: Link, Text: string): string?
    return WebSockets.Say(Link, Text) or WebSockets.Hear(Test, Link, Text)
end

local function TalkTo(Test: Test, List: { Server }, What: string, Suffix: string, Needed: number, Talk: Talk): Server
    local Problems: { EchoServers.Problem } = {}

    for _, v: Server in List do
        EchoServers.CheckTime(Test)

        local Link: Link?, Problem: string?, IsSilent: boolean? = WebSockets.Dial(Test, `{v.Url}{Suffix}`)

        if Link then
            Problem, IsSilent = Talk(Link), true
        end

        if not Problem then
            Test.Asserts += 1
            return v
        end

        if Link then
            pcall(EchoServers.Close, Link.Socket)
        end

        table.insert(Problems, {
            Page = v.Page,
            Url = v.Url,
            Text = Problem,
            IsSilent = IsSilent == true,
            IsLimited = false,
        })
    end

    return EchoServers.Blame(Test, What, Problems, Needed)
end

WebSockets.Live = EchoServers.Remember(function(Test: Test): Server
    return TalkTo(Test, Servers, "a text message", "", 2, function(Link: Link): string?
        return WebSockets.Echo(Test, Link, Test:Random())
    end)
end)

function WebSockets.CheckPage(Test: Test): ()
    WebSockets.Live(Test)

    local Url: string, Text: string = `wss://httpbin.io/anything/{Test:Random()}/websocket/echo`, Test:Random()
    local State: string, Socket: any = Connect(Test, Url)

    Test.Asserts += 1

    if State ~= "returned" or not Socket then
        return
    end

    local Link: Link = Listen(Test, Socket, Url)

    WebSockets.Say(Link, Text)
    Test:Until(function(): boolean
        return #Link.Messages > 0 or Link.Closes > 0
    end, 3)
    Test:False(WebSockets.Has(Link, Text), "a web page sent the message back")
end

function WebSockets.Talk(Test: Test, What: string, Talk: Talk): ()
    local First: Server = WebSockets.Live(Test)
    local List: { Server } = { First }

    for _, v: Server in Servers do
        if v ~= First and #List < 2 then
            table.insert(List, v)
        end
    end

    TalkTo(Test, List, What, "", 1, Talk)
end

function WebSockets.TalkHome(Test: Test, What: string, Talk: Talk): ()
    TalkTo(Test, { Home }, What, "", 1, Talk)
end

function WebSockets.TalkLimited(Test: Test, What: string, Talk: Talk): ()
    WebSockets.Live(Test)
    TalkTo(Test, { Servers[1], Servers[3] }, What, "?max_fragment_size=64&max_message_size=64", 1, Talk)
end

function WebSockets.TalkPlain(Test: Test, What: string, Talk: Talk): ()
    WebSockets.Live(Test)
    TalkTo(Test, PlainServers, What, "", 1, Talk)
end

function WebSockets.NeedStrictServer(Test: Test): Link
    local Reason: string = "the echo service that checks the frame type did not answer"

    if WebSockets.Live(Test) ~= Servers[1] then
        Test:Skip(Reason)
    end

    return WebSockets.Dial(Test, Servers[1].Url) or Test:Skip(Reason)
end

return WebSockets

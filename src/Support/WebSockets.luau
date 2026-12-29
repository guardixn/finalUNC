local EchoServers = require("@finalUNC/Support/EchoServers")
local Types = require("@finalUNC/Types")

local WebSockets = {}

local Sockets: { { [string]: string } } = {
    { Url = "wss://httpbin.io/websocket/echo", Page = "https://httpbin.io/get" },
    { Url = "wss://echo.websocket.org/", Page = "https://echo.websocket.org/" },
    { Url = "wss://httpbingo.org/websocket/echo", Page = "https://httpbingo.org/get" },
}

local PlainSockets: { { [string]: string } } = {
    { Url = "ws://httpbin.io/websocket/echo", Page = "http://httpbin.io/get" },
    { Url = "ws://httpbingo.org/websocket/echo", Page = "http://httpbingo.org/get" },
}

local function Listen(Test: Types.Test, Socket: any, Url: string): any
    if type(Socket) ~= "table" and type(Socket) ~= "userdata" then
        Test:Fail("the type of the socket", "table or userdata", typeof(Socket))
    end

    Test:Defer(function()
        pcall(EchoServers.Close, Socket)
    end)

    local Link: any = {
        Socket = Socket,
        Url = Url,
        Messages = {},
        Kinds = {},
        Closes = 0,
    }

    local Handlers: { [string]: (...any) -> () } = {
        OnMessage = function(Message: any, Kind: any)
            table.insert(Link.Messages, Message)
            Link.Kinds[#Link.Messages] = tostring(Kind)
        end,
        OnClose = function()
            Link.Closes += 1
        end,
    }

    for Name: string, Handler: (...any) -> () in Handlers do
        if not pcall(function()
            Test:Connect(Socket[Name], Handler)
        end) then
            Test:Fail(`{Name}:Connect of the socket`, "a connection", "an error")
        end
    end

    return Link
end

function WebSockets.Dial(Test: Types.Test, Url: string): (any, string?, boolean?)
    local State: string, Socket = EchoServers.Attempt(10, function()
        return Test.Target(Url)
    end, EchoServers.Close)

    if State == "raised" then
        return nil, "an error from connect", true
    end

    if State == "silent" then
        return nil, "no result from connect in 10 seconds", true
    end

    return Listen(Test, Socket, Url)
end

function WebSockets.Say(Link: any, Text: string, Binary: boolean?): string?
    local Success: boolean = pcall(function()
        if Binary then
            Link.Socket:Send(Text, true)
            return
        end

        Link.Socket:Send(Text)
    end)

    return not Success and "an error from Send" or nil
end

function WebSockets.Hear(Test: Types.Test, Link: any, Text: string, Seconds: number?): string?
    local Heard: boolean = Test:Until(function()
        return table.find(Link.Messages, Text) ~= nil
    end, Seconds or 8)

    if Heard then
        return nil
    end

    for _, v: any in Link.Messages do
        if type(v) ~= "string" then
            return `OnMessage gave a value of type {typeof(v)} instead of a string`
        end
    end

    local Count: number = #Link.Messages

    return `the message did not come back, and OnMessage fired {Count} {Count == 1 and "time" or "times"}`
end

function WebSockets.Echo(Test: Types.Test, Link: any, Text: string): string?
    return WebSockets.Say(Link, Text) or WebSockets.Hear(Test, Link, Text)
end

local function TalkTo(
    Test: Types.Test,
    List: { any },
    What: string,
    Suffix: string,
    Needed: number,
    Talk: (any) -> string?
): any
    local Problems: { any } = {}

    for _, v: any in List do
        EchoServers.CheckTime(Test)

        local Link, Problem: string?, Silent: boolean? = WebSockets.Dial(Test, `{v.Url}{Suffix}`)

        if Link then
            Problem, Silent = Talk(Link), true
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
            Silent = Silent,
        })
    end

    return EchoServers.Blame(Test, What, Problems, Needed)
end

function WebSockets.Live(Test: Types.Test, Fresh: boolean?): any
    return EchoServers.Remember(Test, Fresh, function(Session: any)
        Session.Server = TalkTo(Test, Sockets, "a text message", "", 2, function(Link: any)
            return WebSockets.Echo(Test, Link, Test:Random())
        end)
    end)
end

function WebSockets.CheckPage(Test: Types.Test): ()
    WebSockets.Live(Test)

    local Url: string, Text: string = `wss://httpbin.io/anything/{Test:Random()}/websocket/echo`, Test:Random()
    local State: string, Socket = EchoServers.Attempt(10, function()
        return Test.Target(Url)
    end, EchoServers.Close)

    Test.Asserts += 1

    if State ~= "returned" or not Socket then
        return
    end

    local Link = Listen(Test, Socket, Url)

    WebSockets.Say(Link, Text)
    Test:Until(function()
        return #Link.Messages > 0 or Link.Closes > 0
    end, 3)
    Test:False(table.find(Link.Messages, Text) ~= nil, "a web page sent the message back")
end

function WebSockets.Talk(Test: Types.Test, What: string, Talk: (any) -> string?): ()
    local Session = WebSockets.Live(Test)
    local List: { any } = { Session.Server }

    for _, v: any in Sockets do
        if v ~= Session.Server and #List < 2 then
            table.insert(List, v)
        end
    end

    TalkTo(Test, List, What, "", 1, Talk)
end

function WebSockets.TalkLimited(Test: Types.Test, What: string, Talk: (any) -> string?): ()
    WebSockets.Live(Test)
    TalkTo(Test, { Sockets[1], Sockets[3] }, What, "?max_fragment_size=64&max_message_size=64", 1, Talk)
end

function WebSockets.TalkPlain(Test: Types.Test, What: string, Talk: (any) -> string?): ()
    WebSockets.Live(Test)
    TalkTo(Test, PlainSockets, What, "", 1, Talk)
end

function WebSockets.NeedStrictServer(Test: Types.Test): any
    if WebSockets.Live(Test).Server ~= Sockets[1] then
        Test:Skip("the echo service that checks the frame type did not answer")
    end

    return (WebSockets.Dial(Test, Sockets[1].Url))
        or Test:Skip("the echo service that checks the frame type did not answer")
end

return WebSockets

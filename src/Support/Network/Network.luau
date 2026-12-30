local Bytes = require("@finalUNC/Support/Files/Bytes")
local EchoServers = require("@finalUNC/Support/Network/EchoServers")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Threads = require("@finalUNC/Support/Closures/Threads")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Query = EchoServers.Query
type Reply = EchoServers.Reply

-- The first request of a function. Many checks look at its reply.
export type Live = {
    Marker: string,
    Header: string,
    Value: string,
    Type: string,
    Host: string,
    Reply: Reply,
}

local Network = {}

local LeastFrames: number, LargeSize: number = 3, 200000
local ErrorSeconds: number, PictureSeconds: number = 20, 10
local Delay: number, ShortDelay: number = 0.5, 0.3
local FileReaders: { [string]: boolean } = {
    request = true,
    httpget = true,
    ["game.HttpGet"] = true,
}
local PicturePath: string, PictureSize: number, PictureSum: number = "/image/png", 8090, 3092330674

function Network.Payload(Text: unknown): unknown
    local Encoded: string? = type(Text) == "string" and string.match(Text, "^data:[^,]*;base64,(.*)$") or nil

    if not Encoded then
        return Text
    end

    return Bytes.FromBase64((string.gsub(string.gsub(Encoded, "%-", "+"), "_", "/")))
end

function Network.MustRaise(Test: Types.Test, What: string, ...: string | DataModel | nil): ()
    local Arguments = table.pack(...)
    local State, Result = EchoServers.Attempt(ErrorSeconds, function(): any
        return Test.Target(table.unpack(Arguments, 1, Arguments.n))
    end, EchoServers.Close)

    if State ~= "raised" then
        pcall(EchoServers.Close, Result)
        Test:Fail(What, "an error", State == "silent" and `no result in {ErrorSeconds} seconds` or "no error")
    end

    Test:Equal(State, "raised", What)
end

local function IsPicture(Body: unknown): boolean
    if type(Body) ~= "string" or #Body ~= PictureSize then
        return false
    end

    local Sum: number = 0

    for Position: number = 1, #Body do
        Sum = (Sum * 31 + string.byte(Body, Position)) % 2 ^ 32
    end

    return Sum == PictureSum
end

local function IsPost(Test: Types.TestBase): boolean
    return string.find(string.lower(Test.Definition.Name), "httppost$") ~= nil
end

Network.Live = EchoServers.Remember(function(Test: Types.Test): Live
    local Marker: string, Header: string, Value: string, Type: string =
        Test:Random(), `X-{Values.RandomName()}`, Test:Random(), `text/{Test:Random()}`

    local Query: Query = {
        Path = `/get?probe={Marker}`,
        Method = "GET",
        Headers = {
            [Header] = Value,
        },
        Json = true,
    }

    if IsPost(Test) then
        Query.Path, Query.Body, Query.Type = "/anything", Marker, Type
    end

    local Replies: { Reply }, Host: string = EchoServers.Fetch(Test, nil, "the first request", { Query })

    return {
        Marker = Marker,
        Header = Header,
        Value = Value,
        Type = Type,
        Host = Host,
        Reply = Replies[1],
    }
end)

function Network.FetchAll(Test: Types.Test, What: string, Queries: { Query }): { Reply }
    local Live: Live, Fixed: string? = Network.Live(Test), Queries[1].Host
    local Replies: { Reply }, Host: string = EchoServers.Fetch(Test, Fixed or Live.Host, What, Queries)

    if not Fixed then
        Live.Host = Host
    end

    Test.Asserts += 1

    return Replies
end

function Network.Fetch(Test: Types.Test, What: string, Query: Query): Reply
    return Network.FetchAll(Test, What, { Query })[1]
end

local function GetsPicture(Ask: (Url: string) -> unknown): boolean
    for _, Host: string in EchoServers.Hosts do
        local _, Body: unknown = EchoServers.Attempt(PictureSeconds, function(): unknown
            return Ask(`{Host}{PicturePath}`)
        end)

        if IsPicture(Body) then
            return true
        end
    end

    return false
end

local function ReadsWeb(Test: Types.Test): boolean
    if FileReaders[Test.Definition.Name] then
        return GetsPicture(function(Url: string): unknown
            local Raw: any = EchoServers.Send(Test, Url, {
                Path = "",
                Method = "GET",
            })

            return type(Raw) == "table" and Raw.Body or Raw
        end)
    end

    for _, v: EchoServers.Reader in EchoServers.OtherReaders(Test) do
        if GetsPicture(function(Url: string): unknown
            return (v.Ask(Url))
        end) then
            return true
        end
    end

    return false
end

function Network.NewWebProof(): (Test: Types.Test) -> ()
    return Proof.Once(function(Test: Types.Test): string?
        if ReadsWeb(Test) then
            return nil
        end

        local Readers: string = FileReaders[Test.Definition.Name] and Test.TargetName or "request or game:HttpGet"

        return `a script can write each reply of an echo service itself. {Readers} must also get a picture from the web, and this did not work`
    end)
end

function Network.CheckPicture(Test: Types.Test): ()
    local Reply: Reply = Network.Fetch(Test, "a request for a picture", {
        Path = PicturePath,
        Method = "GET",
        Check = function(Reply: Reply): string?
            return string.sub(Reply.Body, 1, 1) == "<" and "a web page and not the picture" or nil
        end,
    })

    Test:Equal(Reply.Status, 200, "the status of the reply")
    Test:Equal(#Reply.Body, PictureSize, "the size of the picture in bytes")
    Test:True(IsPicture(Reply.Body), "the bytes are those of the picture on the server")
end

function Network.CheckType(Test: Types.Test): ()
    local Live: Live = Network.Live(Test)
    local Kind: unknown = EchoServers.Header(Live.Reply.Json.headers, "Content-Type")

    Test:True(
        type(Kind) == "string" and string.find(string.lower(Kind), Live.Type, 1, true) ~= nil,
        "the server received the Content-Type of the script"
    )
end

function Network.CheckRedirects(Test: Types.Test): ()
    local Reply: Reply = Network.Fetch(Test, "a request with two redirects", {
        Path = "/redirect/2",
        Method = "GET",
        Json = true,
    })

    Test:True(string.find(Reply.Json.url, "/get$") ~= nil, "the reply comes from the last page of the redirects")
end

function Network.CheckBinary(Test: Types.Test): ()
    local Reply: Reply = Network.Fetch(Test, "a request with 256 different bytes", {
        Path = "/anything",
        Method = "POST",
        Body = Bytes.All,
        Type = "application/octet-stream",
        Json = true,
    })

    Bytes.Equal(Test, Network.Payload(Reply.Json.data), Bytes.All, "the binary data that the server received")
end

function Network.CheckLarge(Test: Types.Test): ()
    local Text: string = string.rep(Test:Random(10), LargeSize // 10)
    local Reply: Reply = Network.Fetch(Test, `a request with {LargeSize} bytes`, {
        Path = "/anything",
        Method = "POST",
        Body = Text,
        Type = "text/plain",
        Json = true,
    })

    Bytes.Equal(Test, Network.Payload(Reply.Json.data), Text, "the large data after both ways")
end

function Network.HasMarker(Reply: Reply, Marker: string): string?
    if type(Reply.Json.args) == "table" and EchoServers.First(Reply.Json.args.probe) == Marker then
        return nil
    end

    return "a reply without the random query value"
end

function Network.FetchMarker(Test: Types.Test, What: string, Request: (Url: string) -> unknown): ()
    local Marker: string = Test:Random()

    Network.Fetch(Test, What, {
        Path = `/get?probe={Marker}`,
        Json = true,
        Send = Request,
        Check = function(Reply: Reply): string?
            return Network.HasMarker(Reply, Marker)
        end,
    })
end

function Network.CheckCancel(Test: Types.Test): ()
    local Host: string, Waiting: { thread }, Returned: number = Network.Live(Test).Host, {}, 0

    for _ = 1, 3 do
        local Thread: thread = task.spawn(function(): ()
            pcall(function(): ()
                EchoServers.Send(Test, Host, {
                    Path = `/delay/{Delay}?probe={Test:Random()}`,
                    Method = "GET",
                })
            end)
            Returned += 1
        end)

        table.insert(Waiting, Thread)
        Test:Defer(function(): ()
            pcall(task.cancel, Thread)
        end)
    end

    local HasEnded: boolean = Test:Until(function(): boolean
        return Returned > 0
    end, Delay / 2)

    if HasEnded then
        Test:Skip("a request ended before it could be cancelled, although the server waits before it answers")
    end

    for _, v: thread in Waiting do
        Test:Runs("task.cancel of a thread that waits for a reply", task.cancel, v)
        Test:Equal(coroutine.status(v), "dead", "the state of the thread after task.cancel")
    end

    local Marker: string = Test:Random()
    local Reply: Reply = Network.Fetch(Test, "a request after three cancelled requests", {
        Path = `/delay/{Delay}?probe={Marker}`,
        Method = "GET",
        Json = true,
    })

    Test:Equal(Network.HasMarker(Reply, Marker), nil, "the problem with the reply after the cancelled requests")
    Test:Equal(Returned, 0, "the number of cancelled threads that continued")
end

function Network.CheckFinally(Test: Types.Test): ()
    local Host: string = Network.Live(Test).Host

    Threads.CheckFinally(Test, function(): ()
        EchoServers.Send(Test, Host, {
            Path = `/get?probe={Test:Random()}`,
            Method = "GET",
        })
    end)
end

function Network.CheckFrames(Test: Types.Test): ()
    local Body: string? = IsPost(Test) and Test:Random() or nil
    local Reply: Reply = Network.Fetch(Test, "a request with a slow answer", {
        Path = `/delay/{ShortDelay}?probe={Test:Random()}`,
        Method = "GET",
        Body = Body,
        Type = Body and "text/plain" or nil,
        Json = true,
    })

    if Reply.Seconds < ShortDelay * 0.8 then
        Test:Skip("the echo service did not wait before it answered")
    end

    if Reply.Frames < LeastFrames then
        Test:Fail("the frames that the game ran while the call waited", `{LeastFrames} or more`, tostring(Reply.Frames))
    end
end

return Network

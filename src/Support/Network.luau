local Bytes = require("@finalUNC/Support/Bytes")
local EchoServers = require("@finalUNC/Support/EchoServers")
local Threads = require("@finalUNC/Support/Threads")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Core/Values")

local Network = {}

local LeastFrames: number = 3
local Delay: number, ShortDelay: number = 0.5, 0.3
local PicturePath: string, PictureSize: number, PictureSum: number = "/image/png", 8090, 3092330674

function Network.Payload(Text: any): any
    local Encoded: string? = type(Text) == "string" and string.match(Text, "^data:[^,]*;base64,(.*)$") or nil

    if not Encoded then
        return Text
    end

    return Bytes.FromBase64((string.gsub(string.gsub(Encoded, "%-", "+"), "_", "/")))
end

function Network.MustRaise(Test: Types.Test, What: string, ...: any): ()
    local Arguments = table.pack(...)
    local State: string, Result = EchoServers.Attempt(20, function()
        return Test.Target(table.unpack(Arguments, 1, Arguments.n))
    end, EchoServers.Close)

    if State ~= "raised" then
        pcall(EchoServers.Close, Result)
        Test:Fail(What, "an error", State == "silent" and "no result in 20 seconds" or "no error")
    end

    Test:Equal(State, "raised", What)
end

local function IsPicture(Body: any): boolean
    if type(Body) ~= "string" or #Body ~= PictureSize then
        return false
    end

    local Sum: number = 0

    for Position: number = 1, #Body do
        Sum = (Sum * 31 + string.byte(Body, Position)) % 2 ^ 32
    end

    return Sum == PictureSum
end

local function NeedWeb(Test: Types.Test): ()
    for _, Reader: any in EchoServers.OtherReaders(Test) do
        for _, Host: string in EchoServers.Hosts do
            local _, Body: any = EchoServers.Attempt(10, function()
                return (Reader.Ask(`{Host}{PicturePath}`))
            end)

            if IsPicture(Body) then
                return
            end
        end
    end

    Test:Skip(
        "a script can write the reply to a POST request itself, and neither request nor game:HttpGet gets a file from the web here"
    )
end

function Network.Live(Test: Types.Test, Fresh: boolean?): any
    return EchoServers.Remember(Test, Fresh, function(Session: any)
        Session.Marker, Session.Value, Session.Header = Test:Random(), Test:Random(), `X-{Values.RandomName()}`

        local IsPost: boolean = string.find(string.lower(Test.Definition.Name), "httppost$") ~= nil
        local Query: any = {
            Path = `/get?probe={Session.Marker}`,
            Method = "GET",
            Headers = {
                [Session.Header] = Session.Value,
            },
            Json = true,
        }

        if IsPost then
            Session.Type = `text/{Test:Random()}`
            Query.Path, Query.Body, Query.Type = "/anything", Session.Marker, Session.Type
        end

        local Replies: { any }, Host: string = EchoServers.Fetch(Test, nil, "the first request", { Query })

        Session.Reply, Session.Host = Replies[1], Host

        if IsPost then
            NeedWeb(Test)
        end
    end)
end

function Network.FetchAll(Test: Types.Test, What: string, Queries: { any }): { any }
    local Session, Fixed: string? = Network.Live(Test), Queries[1].Host
    local Replies: { any }, Host: string = EchoServers.Fetch(Test, Fixed or Session.Host, What, Queries)

    if not Fixed then
        Session.Host = Host
    end

    Test.Asserts += 1

    return Replies
end

function Network.Fetch(Test: Types.Test, What: string, Query: any): any
    return Network.FetchAll(Test, What, { Query })[1]
end

function Network.CheckPicture(Test: Types.Test): ()
    local Reply = Network.Fetch(Test, "a request for a picture", {
        Path = PicturePath,
        Method = "GET",
        Check = function(Reply: any): string?
            return string.sub(Reply.Body, 1, 1) == "<" and "a web page and not the picture" or nil
        end,
    })

    Test:Equal(Reply.Status, 200, "the status of the reply")
    Test:Equal(#Reply.Body, PictureSize, "the size of the picture in bytes")
    Test:True(IsPicture(Reply.Body), "the bytes are those of the picture on the server")
end

function Network.CheckType(Test: Types.Test): ()
    local Session = Network.Live(Test)
    local Kind = EchoServers.Header(Session.Reply.Json.headers, "Content-Type")

    Test:True(
        type(Kind) == "string" and string.find(string.lower(Kind), Session.Type, 1, true) ~= nil,
        "the server received the Content-Type of the script"
    )
end

function Network.HasMarker(Reply: any, Marker: string): string?
    if type(Reply.Json.args) == "table" and EchoServers.First(Reply.Json.args.probe) == Marker then
        return nil
    end

    return "a reply without the random query value"
end

function Network.FetchMarker(Test: Types.Test, What: string, Request: (string) -> any): ()
    local Marker: string = Test:Random()

    Network.Fetch(Test, What, {
        Path = `/get?probe={Marker}`,
        Json = true,
        Send = Request,
        Check = function(Reply: any): string?
            return Network.HasMarker(Reply, Marker)
        end,
    })
end

function Network.CheckCancel(Test: Types.Test): ()
    local Host: string, Waiting: { thread }, Returned: number = Network.Live(Test).Host, {}, 0

    for _ = 1, 3 do
        table.insert(
            Waiting,
            task.spawn(function()
                pcall(function()
                    EchoServers.Send(Test, Host, {
                        Path = `/delay/{Delay}?probe={Test:Random()}`,
                        Method = "GET",
                    })
                end)
                Returned += 1
            end)
        )
    end

    local HasEnded: boolean = Test:Until(function()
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
    local Reply = Network.Fetch(Test, "a request after three cancelled requests", {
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

function Network.CheckFrames(Test: Types.Test, Query: any): ()
    Query.Path, Query.Json = `/delay/{ShortDelay}?probe={Test:Random()}`, true

    local Reply = Network.Fetch(Test, "a request with a slow answer", Query)

    if Reply.Seconds < ShortDelay * 0.8 then
        Test:Skip("the echo service did not wait before it answered")
    end

    if Reply.Frames < LeastFrames then
        Test:Fail("the frames that the game ran while the call waited", `{LeastFrames} or more`, tostring(Reply.Frames))
    end
end

return Network

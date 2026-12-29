local Env = require("@finalUNC/Core/Env")
local Types = require("@finalUNC/Types")

local EchoServers = {}

EchoServers.Hosts = { "https://httpbin.io", "https://httpbingo.org", "https://httpbin.org" }

local ClientErrors: { number } = { 400, 405, 411, 415 }
local Sessions: { [string]: any } = {}

local Offline: { [string]: any } = {
    Until = 0,
    Reason = "",
}

function EchoServers.First(Value: any): any
    if type(Value) == "table" then
        return Value[1]
    end

    return Value
end

function EchoServers.Header(List: any, Name: string): any
    if type(List) ~= "table" then
        return nil
    end

    for Key: any, Value: any in next, List do
        if type(Key) == "string" and string.lower(Key) == string.lower(Name) then
            return EchoServers.First(Value)
        end
    end

    return nil
end

function EchoServers.Decode(Text: any): any
    local Success: boolean, Result: any = pcall(function()
        return game:GetService("HttpService"):JSONDecode(Text)
    end)

    return Success and type(Result) == "table" and Result or nil
end

function EchoServers.Attempt(Seconds: number, Action: () -> any, OnLate: ((any) -> ())?): (string, any, number)
    local State: string, Result: any, Frames: number, Late: boolean = "silent", nil, 0, false

    task.spawn(function()
        local Success: boolean, Value: any = pcall(Action)

        if Late then
            if Success and OnLate then
                pcall(OnLate, Value)
            end

            return
        end

        State, Result = Success and "returned" or "raised", Value
    end)

    local Deadline: number = os.clock() + Seconds

    while State == "silent" and os.clock() < Deadline do
        task.wait()
        Frames += 1
    end

    Late = State == "silent"

    return State, Result, Frames
end

function EchoServers.Close(Socket: any): ()
    Socket:Close()
end

local function IsLimited(State: string, Value: any): boolean
    if type(Value) == "table" then
        return Value.StatusCode == 429
    end

    local Text: string = string.lower(string.sub(tostring(Value), 1, 400))

    if State == "raised" and string.find(Text, "%f[%w]429%f[%W]") then
        return true
    end

    return string.find(Text, "rate limit", 1, true) ~= nil or string.find(Text, "too many requests", 1, true) ~= nil
end

local function ReadTable(Test: Types.Test, Raw: any, Query: any): (any, string?)
    if type(Raw) == "string" then
        return nil, "a text and not a reply table"
    end

    if type(Raw) ~= "table" then
        Test:Fail("the type of the return value", "table", typeof(Raw))
    end

    if type(Raw.StatusCode) ~= "number" then
        if Raw.Success == false then
            return nil, "Success = false and no StatusCode"
        end

        Test:Fail("the type of StatusCode", "number", typeof(Raw.StatusCode))
    end

    local Status: number = Raw.StatusCode

    if Status ~= (Query.Status or 200) and (Status < 200 or Status > 399) and not table.find(ClientErrors, Status) then
        return nil, `the status {Status}`
    end

    if type(Raw.Body) ~= "string" then
        Test:Fail("the type of Body", "string", typeof(Raw.Body))
    end

    return {
        Status = Status,
        Success = Raw.Success,
        Message = Raw.StatusMessage,
        Headers = Raw.Headers,
        Body = Raw.Body,
    }
end

local function ReadText(Test: Types.Test, Raw: any): (any, string?)
    if Raw == nil or Raw == "" then
        return nil, "an empty result"
    end

    if type(Raw) ~= "string" then
        Test:Fail("the type of the return value", "string", typeof(Raw))
    end

    local Start: string = string.lower(string.sub(Raw, 1, 400))

    if string.find(Start, "<html", 1, true) or string.find(Start, "<!doctype", 1, true) then
        return nil, "a web page instead of the reply of the service"
    end

    return {
        Status = 200,
        Body = Raw,
    }
end

local function ReadReply(Test: Types.Test, Raw: any, Query: any): (any, string?)
    local Reader: any = Test.Definition.Name == "request" and ReadTable or ReadText
    local Reply, Problem: string? = Reader(Test, Raw, Query)

    if not Reply then
        return nil, Problem
    end

    if Query.Json and Reply.Status ~= 200 then
        return nil, `the status {Reply.Status}`
    end

    if Query.Json then
        Reply.Json = EchoServers.Decode(Reply.Body)

        if not Reply.Json or type(Reply.Json.url) ~= "string" or type(Reply.Json.headers) ~= "table" then
            return nil, "a body that is not the complete JSON of the service"
        end
    end

    Problem = Query.Check and Query.Check(Reply) or nil

    if Problem then
        return nil, Problem
    end

    return Reply
end

local function SendGet(Test: Types.Test, Url: string): any
    return Test.Target(game, Url)
end

local function SendPost(Test: Types.Test, Url: string, Query: any): any
    return Test.Target(game, Url, Query.Body, Query.Type)
end

local function SendGlobal(Test: Types.Test, Url: string, Query: any): any
    local Success: boolean, Body: any = pcall(Test.Target, Url, Query.Body, Query.Type)

    if Success and type(Body) == "string" and Body ~= "" then
        return Body
    end

    return SendPost(Test, Url, Query)
end

local Senders: { [string]: (any, string, any) -> any } = {
    ["game.HttpGet"] = SendGet,
    ["game.HttpPost"] = SendPost,
    httpget = SendGlobal,
    httppost = SendGlobal,
    request = function(Test: Types.Test, Url: string, Query: any): any
        return Test.Target({
            Url = Url,
            Method = Query.Method,
            Headers = Query.Headers,
            Body = Query.Body,
            Cookies = Query.Cookies,
        })
    end,
}

function EchoServers.Send(Test: Types.Test, Host: string, Query: any): any
    local Url: string = `{Host}{Query.Path}`

    if Query.Send then
        return Query.Send(Url)
    end

    return Senders[Test.Definition.Name](Test, Url, Query)
end

function EchoServers.OtherReaders(Test: Types.Test): { any }
    local Readers: { any } = {}
    local Request: any, Get: any = Env.Find("request"), Env.Find("game.HttpGet")

    if Request and Test.Definition.Name ~= "request" then
        table.insert(Readers, {
            Name = "request",
            Ask = function(Url: string): (any, boolean)
                local Reply = Request({
                    Url = Url,
                    Method = "GET",
                })

                return Reply.Body, Reply.StatusCode == 200
            end,
        })
    end

    if Get and Test.Definition.Name ~= "game.HttpGet" then
        table.insert(Readers, {
            Name = "game:HttpGet",
            Ask = function(Url: string): (any, boolean)
                local Body = Get(game, Url)

                return Body, type(Body) == "string" and Body ~= ""
            end,
        })
    end

    return Readers
end

local function IsAlive(Test: Types.Test, Ask: any, Page: string): boolean
    local Marker: string = Test:Random()
    local State: string, Alive = EchoServers.Attempt(5, function()
        if not string.find(Page, "/get", 1, true) then
            local _, Good: boolean = Ask(Page)

            return Good
        end

        local Json = EchoServers.Decode((Ask(`{Page}?probe={Marker}`)))

        return Json ~= nil and type(Json.args) == "table" and EchoServers.First(Json.args.probe) == Marker
    end)

    return State == "returned" and Alive == true
end

function EchoServers.Blame(Test: Types.Test, What: string, Problems: { any }, Needed: number): never
    local Control = EchoServers.OtherReaders(Test)[1]

    for Position: number = #Problems, 1, -1 do
        if Problems[Position].Limited then
            table.remove(Problems, Position)
        end
    end

    if #Problems < Needed then
        Test:Skip(
            "the echo services do not accept more requests at this moment. Wait a minute and run this check again"
        )
    end

    if not Control then
        for _, v: any in Problems do
            if not v.Silent then
                Test:Skip(
                    "the echo services gave no usable reply, and there is no second network function to compare with"
                )
            end
        end

        Test:Note("this executor has no second network function, so a blocked network gives the same result")
        Test:Fail(What, Test.Case.Expect, `{Problems[1].Text}, with {Problems[1].Url}`)
    end

    local Alive: { any } = {}

    for _, v: any in Problems do
        if IsAlive(Test, Control.Ask, v.Page) then
            table.insert(Alive, v)
        end

        if #Alive >= Needed then
            Test:Fail(
                What,
                Test.Case.Expect,
                `{Alive[1].Text}, with {Alive[1].Url}. The server works, because {Control.Name} got a reply from it`
            )
        end
    end

    Offline.Until = os.clock() + 60
    Offline.Reason = `no echo service answered, also not through {Control.Name}, so this check proves nothing`

    return Test:Skip(Offline.Reason)
end

function EchoServers.CheckTime(Test: Types.Test): ()
    Test.Began = Test.Began or os.clock()

    if os.clock() - Test.Began > 60 then
        Test:Skip("the echo services answer too slowly at this moment")
    end
end

local function Exchange(Test: Types.Test, Host: string, Queries: { any }): ({ any }?, string?, boolean?, boolean?)
    local Results: { any }, Count: number = {}, 0

    for Position: number, Query: any in Queries do
        task.spawn(function()
            local Started: number = os.clock()
            local State: string, Raw, Frames: number = EchoServers.Attempt(10, function()
                return EchoServers.Send(Test, Host, Query)
            end)

            Results[Position] = {
                State = State,
                Raw = Raw,
                Frames = Frames,
                Seconds = os.clock() - Started,
            }
            Count += 1
        end)
    end

    while Count < #Queries do
        task.wait()
    end

    local Replies: { any } = {}

    for Position: number, v: any in Results do
        if v.State ~= "silent" and IsLimited(v.State, v.Raw) then
            return nil, "a refusal because of too many requests", false, true
        end

        if v.State == "raised" then
            return nil, "an error", true
        end

        if v.State == "silent" then
            return nil, "no answer in 10 seconds", true
        end

        local Reply, Problem: string? = ReadReply(Test, v.Raw, Queries[Position])

        if not Reply then
            return nil, Problem, false
        end

        Reply.Frames, Reply.Seconds = v.Frames, v.Seconds
        Replies[Position] = Reply
    end

    return Replies
end

function EchoServers.Fetch(Test: Types.Test, First: string?, What: string, Queries: { any }): ({ any }, string)
    local Order: { string }, Problems: { any } = { First }, {}

    for _, v: string in EchoServers.Hosts do
        if v ~= First then
            table.insert(Order, v)
        end
    end

    for _, Host: string in Order do
        EchoServers.CheckTime(Test)

        local Replies: { any }?, Problem: string?, Silent: boolean?, Limited: boolean? = Exchange(Test, Host, Queries)

        if Replies then
            return Replies, Host
        end

        table.insert(Problems, {
            Page = `{Host}/get`,
            Url = `{Host}{string.match(Queries[1].Path, "^[^?]*")}`,
            Text = Problem,
            Silent = Silent,
            Limited = Limited,
        })
    end

    return EchoServers.Blame(Test, What, Problems, 1), ""
end

function EchoServers.Remember(Test: Types.Test, Fresh: boolean?, Prove: (any) -> ()): any
    local Name: string = Test.Definition.Name
    local Session: any = Sessions[Name]

    if not Fresh and Session and Session.Target == Test.Target then
        if Session.Failure then
            Test:Fail(Session.Failure.What, Session.Failure.Expected, Session.Failure.Got)
        elseif Session.SkipReason then
            Test:Skip(Session.SkipReason)
        end

        return Session
    end

    if os.clock() < Offline.Until then
        Test:Skip(Offline.Reason)
    end

    Session = {
        Target = Test.Target,
    }

    local Success: boolean, Problem: any = pcall(Prove, Session)

    if not Success then
        Session.Failure, Session.SkipReason = Test.Failure, Test.SkipReason
        Sessions[Name] = (Test.Failure or Test.SkipReason) and Session or nil
        error(Problem, 0)
    end

    Sessions[Name] = Session

    return Session
end

return EchoServers

local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Types = require("@finalUNC/Types")

export type Reply = {
    Status: number,
    Body: string,
    Success: unknown,
    Message: unknown,
    Headers: unknown,
    Json: any,
    Frames: number,
    Seconds: number,
}

export type Query = {
    Path: string,
    Host: string?,
    Method: string?,
    Headers: { [string]: string }?,
    Body: string?,
    Type: string?,
    Cookies: { [string]: string }?,
    Status: number?,
    Json: boolean?,
    Send: ((Url: string) -> unknown)?,
    Check: ((Reply: Reply) -> string?)?,
}

export type Problem = {
    Page: string,
    Url: string,
    Text: string,
    IsSilent: boolean,
    IsLimited: boolean,
}

export type Reader = {
    Name: string,
    Ask: (Url: string) -> (unknown, boolean),
}

type State = "silent" | "returned" | "raised"

type Answer = {
    State: State,
    Raw: unknown,
    Frames: number,
    Seconds: number,
}

type Trouble = {
    Text: string,
    IsSilent: boolean,
    IsLimited: boolean,
}

type Session<Facts> = {
    Target: unknown,
    Facts: Facts?,
    Failure: Types.Failure?,
    SkipReason: string?,
}

local EchoServers = {}

EchoServers.Hosts = { "https://httpbin.io", "https://httpbingo.org", "https://httpbin.org" }

local ReplySeconds: number, ProbeSeconds: number, CheckSeconds: number, OfflineSeconds: number = 10, 5, 60, 60
local TooManyRequests: number = 429
local ClientErrors: { number } = { 400, 405, 411, 415 }
local OfflineUntil: number, OfflineReason: string = 0, ""

function EchoServers.First(Value: any): unknown
    if type(Value) == "table" then
        return Value[1]
    end

    return Value
end

function EchoServers.Header(List: unknown, Name: string): unknown
    if type(List) ~= "table" then
        return nil
    end

    for Key: unknown, Value: unknown in next, List do
        if type(Key) == "string" and string.lower(Key) == string.lower(Name) then
            return EchoServers.First(Value)
        end
    end

    return nil
end

function EchoServers.Decode(Text: unknown): any
    if type(Text) ~= "string" then
        return nil
    end

    local Success: boolean, Result: unknown = pcall(function(): unknown
        return game:GetService("HttpService"):JSONDecode(Text)
    end)

    return Success and type(Result) == "table" and Result or nil
end

function EchoServers.Attempt(Seconds: number, Action: () -> any, OnLate: ((Value: any) -> ())?): (State, any, number)
    local State: State, Result: any, Frames: number, IsLate: boolean = "silent", nil, 0, false

    task.spawn(function(): ()
        local Success: boolean, Value: any = pcall(Action)

        if IsLate then
            if Success and OnLate then
                pcall(OnLate, Value)
            end

            return
        end

        Result = Value

        if Success then
            State = "returned"
        else
            State = "raised"
        end
    end)

    local Deadline: number = os.clock() + Seconds

    while State == "silent" and os.clock() < Deadline do
        task.wait()
        Frames += 1
    end

    IsLate = State == "silent"

    return State, Result, Frames
end

function EchoServers.Close(Socket: ExecutorTypes.WebSocket): ()
    Socket:Close()
end

local function IsLimited(State: State, Value: any): boolean
    if type(Value) == "table" then
        return Value.StatusCode == TooManyRequests
    end

    local Text: string = string.lower(string.sub(tostring(Value), 1, 400))

    if State == "raised" and string.find(Text, `%f[%w]{TooManyRequests}%f[%W]`) then
        return true
    end

    return string.find(Text, "rate limit", 1, true) ~= nil or string.find(Text, "too many requests", 1, true) ~= nil
end

local function NewReply(Status: number, Body: string): Reply
    return {
        Status = Status,
        Body = Body,
        Frames = 0,
        Seconds = 0,
    }
end

local function IsServerProblem(Status: number, Want: number): boolean
    return Status ~= Want and (Status < 200 or Status > 399) and not table.find(ClientErrors, Status)
end

local function ReadTable(Test: Types.Test, Raw: any, Query: Query): (Reply?, string?)
    if type(Raw) == "string" then
        return nil, "a text and not a reply table"
    elseif type(Raw) ~= "table" then
        Test:Fail("the type of the return value", "table", typeof(Raw))
    elseif type(Raw.StatusCode) ~= "number" and Raw.Success == false then
        return nil, "Success = false and no StatusCode"
    end

    local Status: number = Test:Type(Raw.StatusCode, "number", "StatusCode")

    if IsServerProblem(Status, Query.Status or 200) then
        return nil, `the status {Status}`
    end

    local Reply: Reply = NewReply(Status, Test:Type(Raw.Body, "string", "Body"))

    Reply.Success, Reply.Message, Reply.Headers = Raw.Success, Raw.StatusMessage, Raw.Headers

    return Reply, nil
end

local function ReadText(Test: Types.Test, Raw: unknown): (Reply?, string?)
    if Raw == nil or Raw == "" then
        return nil, "an empty result"
    end

    local Body: string = Test:Type(Raw, "string", "the return value")
    local Start: string = string.lower(string.sub(Body, 1, 400))

    if string.find(Start, "<html", 1, true) or string.find(Start, "<!doctype", 1, true) then
        return nil, "a web page instead of the reply of the service"
    end

    return NewReply(200, Body), nil
end

local function FindJsonProblem(Reply: Reply): string?
    if Reply.Status ~= 200 then
        return `the status {Reply.Status}`
    end

    Reply.Json = EchoServers.Decode(Reply.Body)

    if not Reply.Json or type(Reply.Json.url) ~= "string" or type(Reply.Json.headers) ~= "table" then
        return "a body that is not the complete JSON of the service"
    end

    return nil
end

local function ReadReply(Test: Types.Test, Raw: unknown, Query: Query): (Reply?, string?)
    local Reply: Reply?, Problem: string? = nil, nil

    if Test.Definition.Name == "request" then
        Reply, Problem = ReadTable(Test, Raw, Query)
    else
        Reply, Problem = ReadText(Test, Raw)
    end

    if not Reply then
        return nil, Problem
    end

    if Query.Json then
        Problem = FindJsonProblem(Reply)
    end

    if not Problem and Query.Check then
        Problem = Query.Check(Reply)
    end

    if Problem then
        return nil, Problem
    end

    return Reply, nil
end

local function SendGlobal(Test: Types.Test, Url: string, Query: Query): unknown
    local Success: boolean, Body: unknown = pcall(Test.Target, Url, Query.Body, Query.Type)

    if Success and type(Body) == "string" and Body ~= "" then
        return Body
    end

    return Test.Target(game, Url, Query.Body, Query.Type)
end

local function SendOptions(Test: Types.Test, Url: string, Query: Query): unknown
    return Test.Target({
        Url = Url,
        Method = Query.Method,
        Headers = Query.Headers or Query.Type and { ["Content-Type"] = Query.Type },
        Body = Query.Body,
        Cookies = Query.Cookies,
    })
end

function EchoServers.Send(Test: Types.Test, Host: string, Query: Query): unknown
    local Url: string, Name: string = `{Host}{Query.Path}`, Test.Definition.Name

    if Query.Send then
        return Query.Send(Url)
    elseif Name == "request" then
        return SendOptions(Test, Url, Query)
    elseif Name == "game.HttpGet" then
        return Test.Target(game, Url)
    elseif Name == "game.HttpPost" then
        return Test.Target(game, Url, Query.Body, Query.Type)
    end

    return SendGlobal(Test, Url, Query)
end

function EchoServers.OtherReaders(Test: Types.TestBase): { Reader }
    local Readers: { Reader } = {}
    local Request, Get = Test:Find("request"), Test:Find("game.HttpGet")

    if Request and Test.Definition.Name ~= "request" then
        table.insert(Readers, {
            Name = "request",
            Ask = function(Url: string): (unknown, boolean)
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
            Ask = function(Url: string): (unknown, boolean)
                local Body: unknown = Get(game, Url)

                return Body, type(Body) == "string" and Body ~= ""
            end,
        })
    end

    return Readers
end

local function IsAlive(Test: Types.TestBase, Reader: Reader, Page: string): boolean
    local Marker: string = Test:Random()
    local State: State, Alive: unknown = EchoServers.Attempt(ProbeSeconds, function(): boolean
        if not string.find(Page, "/get", 1, true) then
            local _, Good: boolean = Reader.Ask(Page)

            return Good
        end

        local Json: any = EchoServers.Decode((Reader.Ask(`{Page}?probe={Marker}`)))

        return Json ~= nil and type(Json.args) == "table" and EchoServers.First(Json.args.probe) == Marker
    end)

    return State == "returned" and Alive == true
end

local function BlameWithoutReader(Test: Types.TestBase, What: string, Problems: { Problem }): never
    for _, v: Problem in Problems do
        if not v.IsSilent then
            return Test:Skip(
                "the echo services gave no usable reply, and there is no second network function to compare with"
            )
        end
    end

    Test:Note("this executor has no second network function, so a blocked network gives the same result")

    return Test:Fail(What, Test.Case.Expect, `{Problems[1].Text}, with {Problems[1].Url}`)
end

function EchoServers.Blame(Test: Types.TestBase, What: string, Problems: { Problem }, Needed: number): never
    local Reader: Reader?, Guilty: { Problem }, Alive: { Problem } = EchoServers.OtherReaders(Test)[1], {}, {}

    for _, v: Problem in Problems do
        if not v.IsLimited then
            table.insert(Guilty, v)
        end
    end

    if #Guilty < Needed then
        return Test:Skip(
            "the echo services do not accept more requests at this moment. Wait a minute and run this check again"
        )
    elseif not Reader then
        return BlameWithoutReader(Test, What, Guilty)
    end

    for _, v: Problem in Guilty do
        if #Alive < Needed and IsAlive(Test, Reader, v.Page) then
            table.insert(Alive, v)
        end
    end

    if #Alive >= Needed then
        return Test:Fail(
            What,
            Test.Case.Expect,
            `{Alive[1].Text}, with {Alive[1].Url}. The server works, because {Reader.Name} got a reply from it`
        )
    end

    OfflineUntil = os.clock() + OfflineSeconds
    OfflineReason = `no echo service answered, also not through {Reader.Name}, so this check proves nothing`

    return Test:Skip(OfflineReason)
end

function EchoServers.CheckTime(Test: Types.TestBase): ()
    local Began: number = Test.Began or os.clock()

    Test.Began = Began

    if os.clock() - Began > CheckSeconds then
        Test:Skip("the echo services answer too slowly at this moment")
    end
end

local function AskAtOnce(Test: Types.Test, Host: string, Queries: { Query }): { Answer }
    local Answers: { Answer }, Count: number = {}, 0

    for Position: number, Query: Query in Queries do
        task.spawn(function(): ()
            local Started: number = os.clock()
            local State: State, Raw: unknown, Frames: number = EchoServers.Attempt(ReplySeconds, function(): unknown
                return EchoServers.Send(Test, Host, Query)
            end)

            Answers[Position] = {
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

    return Answers
end

local function NewTrouble(Text: string, IsSilent: boolean, IsRefused: boolean): Trouble
    return {
        Text = Text,
        IsSilent = IsSilent,
        IsLimited = IsRefused,
    }
end

local function ReadAnswer(Test: Types.Test, Answer: Answer, Query: Query): (Reply?, Trouble)
    if Answer.State == "silent" then
        return nil, NewTrouble(`no answer in {ReplySeconds} seconds`, true, false)
    elseif IsLimited(Answer.State, Answer.Raw) then
        return nil, NewTrouble("a refusal because of too many requests", false, true)
    elseif Answer.State == "raised" then
        return nil, NewTrouble("an error", true, false)
    end

    local Reply: Reply?, Problem: string? = ReadReply(Test, Answer.Raw, Query)

    if Reply then
        Reply.Frames, Reply.Seconds = Answer.Frames, Answer.Seconds
    end

    return Reply, NewTrouble(Problem or "no reply", false, false)
end

local function Exchange(Test: Types.Test, Host: string, Queries: { Query }): ({ Reply }?, Trouble?)
    local Replies: { Reply } = {}

    for Position: number, v: Answer in AskAtOnce(Test, Host, Queries) do
        local Reply: Reply?, Trouble: Trouble = ReadAnswer(Test, v, Queries[Position])

        if not Reply then
            return nil, Trouble
        end

        Replies[Position] = Reply
    end

    return Replies, nil
end

function EchoServers.Fetch(
    Test: Types.Test,
    First: string?,
    What: string,
    Queries: { Query },
    Hosts: { string }?
): ({ Reply }, string)
    local Order: { string }, Problems: { Problem } = {}, {}

    for _, v: string in Hosts or EchoServers.Hosts do
        table.insert(Order, v == First and 1 or #Order + 1, v)
    end

    for _, Host: string in Order do
        EchoServers.CheckTime(Test)

        local Replies: { Reply }?, Trouble: Trouble? = Exchange(Test, Host, Queries)

        if Replies then
            return Replies, Host
        elseif Trouble then
            table.insert(Problems, {
                Page = `{Host}/get`,
                Url = `{Host}{string.match(Queries[1].Path, "^[^?]*") or ""}`,
                Text = Trouble.Text,
                IsSilent = Trouble.IsSilent,
                IsLimited = Trouble.IsLimited,
            })
        end
    end

    return EchoServers.Blame(Test, What, Problems, 1), ""
end

local function Replay<Facts>(Test: Types.Test, Session: Session<Facts>): Facts
    local Failure: Types.Failure? = Session.Failure

    if Failure then
        return Test:Fail(Failure.What, Failure.Expected, Failure.Got)
    end

    return Session.Facts or Test:Skip(Session.SkipReason or "the first request did not end")
end

function EchoServers.Remember<Facts>(Prove: (Test: Types.Test) -> Facts): (Test: Types.Test, IsFresh: boolean?) -> Facts
    local Sessions: { [string]: Session<Facts> } = {}

    return function(Test: Types.Test, IsFresh: boolean?): Facts
        local Name: string = Test.Definition.Name
        local Known: Session<Facts>? = Sessions[Name]

        if not IsFresh and Known and Known.Target == Test.Target then
            return Replay(Test, Known)
        end

        if os.clock() < OfflineUntil then
            return Test:Skip(OfflineReason)
        end

        local Session: Session<Facts> = {
            Target = Test.Target,
        }

        local Success: boolean, Problem: unknown = pcall(function(): ()
            Session.Facts = Prove(Test)
        end)

        Sessions[Name] = Session

        if not Success then
            Session.Failure, Session.SkipReason = Test.Failure, Test.SkipReason
            Sessions[Name] = (Test.Failure or Test.SkipReason) and Session or nil
            error(Problem, 0)
        end

        return Replay(Test, Session)
    end
end

return EchoServers

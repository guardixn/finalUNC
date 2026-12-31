local EchoServers = require("@finalUNC/Support/Network/EchoServers")
local Judge = require("@finalUNC/Support/Proof/Judge")
local Lobby = require("@finalUNC/Support/Proof/Lobby")
local Types = require("@finalUNC/Types")
local WebSockets = require("@finalUNC/Support/Network/WebSockets")

type Task = "WebGet" | "WebPost" | "WebRequest" | "WebSocket"
type Query = EchoServers.Query
type Reply = EchoServers.Reply

local WebProof = {}

local Host: string, What: string = "https://finalunc.cloud/web", "the reply from the web"
local Pattern: string = `^{string.rep("%x", 32)}$`

local function NewQuery(Task: Task, Code: string): Query
    if Task == "WebPost" then
        return {
            Path = "/post",
            Method = "POST",
            Body = Code,
            Type = "text/plain",
        }
    elseif Task == "WebRequest" then
        return {
            Path = "/put",
            Method = "PUT",
            Headers = {
                ["X-Code"] = Code,
            },
        }
    end

    return {
        Path = `/get?code={Code}`,
        Method = "GET",
    }
end

local function FindProof(Task: Task, Reply: Reply): string?
    local Json: any = EchoServers.Decode(Reply.Body)
    local Proof: unknown = Json and Json.proof

    if Task == "WebRequest" then
        Proof = EchoServers.Header(Reply.Headers, "X-Proof")
    end

    return type(Proof) == "string" and string.match(Proof, Pattern) or nil
end

local function FetchProof(Test: Types.Test, Task: Task, Code: string): string
    local Query: Query, Proof: string? = NewQuery(Task, Code), nil

    Query.Check = function(Reply: Reply): string?
        Proof = FindProof(Task, Reply)

        return not Proof and "a reply that does not belong to this request" or nil
    end
    EchoServers.Fetch(Test, nil, What, { Query }, { Host })

    return Proof or ""
end

local function HearProof(Test: Types.TestOf<"WebSocket.connect">, Code: string): string
    local Proof: string = ""

    WebSockets.TalkHome(Test, What, function(Link: WebSockets.Link): string?
        local Problem: string? = WebSockets.Say(Link, Code)

        if Problem then
            return Problem
        end

        Test:Until(function(): boolean
            local Message: unknown = Link.Messages[1]

            Proof = type(Message) == "string" and string.match(Message, Pattern) or ""

            return Proof ~= ""
        end, 8)

        return Proof == "" and "no message that belongs to this text" or nil
    end)

    return Proof
end

function WebProof.Case(Task: Task): Types.Case
    return {
        Name = "the call really leaves the game",
        Level = "Core",
        Expect = "a request with a random text reaches the web, and the result is the real reply to this text",
        Fix = "Send the call to the address, the method, the headers and the body that the script gives, and hand back the real reply. Do not answer from a cache, and do not make up a reply",
        Run = function(Test: Types.Test): ()
            Lobby.Need(Test, "what this web check needs")
            Judge.CheckReply(Test, Task, function(Code: string): string
                if Task == "WebSocket" then
                    return HearProof(Test :: any, Code)
                end

                return FetchProof(Test, Task, Code)
            end)
        end,
    }
end

return WebProof

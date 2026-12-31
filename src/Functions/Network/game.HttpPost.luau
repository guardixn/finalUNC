local Bytes = require("@finalUNC/Support/Files/Bytes")
local EchoServers = require("@finalUNC/Support/Network/EchoServers")
local Network = require("@finalUNC/Support/Network/Network")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")
local WebProof = require("@finalUNC/Support/Network/WebProof")

type Test = Types.TestOf<"game.HttpPost">

local Definition: Types.Definition = {
    Name = "game.HttpPost",
    Category = "Network",
    Tier = "Standard",
    Aliases = { "game.HttpPostAsync" },
    Lane = "HttpPost",
    Timeout = 120,
    Purpose = "Sends a POST request with a body and returns the body of the reply as a string",
    Signature = "game:HttpPost(Url: string, Data: string, ContentType: string?): string",
    Cases = Proof.AfterEach(Network.NewWebProof(), {
        {
            Name = "sends the data and returns the reply",
            Level = "Core",
            Expect = "the server receives the method POST and the data, and the result is the body as a string",
            Fix = "Set the method to POST, send the third argument of the C function as the body (game is the first), and return only the body of the reply",
            Run = function(Test: Test)
                local Live = Network.Live(Test, true)

                Test:Equal(Live.Reply.Json.method, "POST", "the method that the server received")
                Bytes.Equal(
                    Test,
                    Network.Payload(Live.Reply.Json.data),
                    Live.Marker,
                    "the data that the server received"
                )
            end,
        },
        {
            Name = "works as a method of game",
            Level = "Core",
            Expect = "game:HttpPost(Url, Data, Type) gives the same kind of result as game.HttpPost(game, Url, Data, Type)",
            Fix = "A method call uses __namecall and a read of the field uses __index. Answer the name HttpPost in both metamethods of game",
            Run = function(Test: Test)
                local Game: any, Marker: string = game, Test:Random()

                Network.Fetch(Test, "a method call on game", {
                    Path = "/anything",
                    Json = true,
                    Send = function(Url: string): unknown
                        if Test.TargetName == "game.HttpPostAsync" then
                            return Game:HttpPostAsync(Url, Marker, "text/plain")
                        end

                        return Game:HttpPost(Url, Marker, "text/plain")
                    end,
                    Check = function(Reply: EchoServers.Reply): string?
                        return Bytes.Difference(Network.Payload(Reply.Json.data), Marker)
                    end,
                })
            end,
        },
        {
            Name = "does not stop the game while it waits",
            Level = "Core",
            Expect = "the game runs more frames while the server waits for half a second",
            Fix = "Do the transfer on a worker thread. Yield the Luau thread and resume it from the task scheduler when the reply is complete",
            Run = Network.CheckFrames,
        },
        {
            Name = "sends the content type",
            Level = "Strict",
            Expect = "the server receives the third argument as the Content-Type header",
            Fix = "Add a Content-Type header with the third argument. When the script gives none, any type is correct, and the engine method uses */*",
            Run = Network.CheckType,
        },
        {
            Name = "keeps binary data",
            Level = "Strict",
            Expect = "all 256 byte values arrive without a change",
            Fix = "Read the data with lua_tolstring and give its length to the HTTP library. A C string ends at the first zero byte",
            Run = Network.CheckBinary,
        },
        {
            Name = "sends large data",
            Level = "Strict",
            Expect = "200000 bytes arrive complete, and the large reply is complete too",
            Fix = "Do not copy the data into a buffer with a fixed size, and append each part of the reply until the transfer ends",
            Run = Network.CheckLarge,
        },
        {
            Name = "rejects a missing URL",
            Level = "Strict",
            Expect = "game:HttpPost(nil, Data) raises an error",
            Fix = "Check the URL with luaL_checkstring(L, 2) before you start the request. Without the check, the script waits for a request that never starts",
            Run = function(Test: Test)
                Network.Live(Test)
                Network.MustRaise(Test, "game:HttpPost(nil, Data)", game, nil, Test:Random(), "text/plain")
            end,
        },
        WebProof.Case("WebPost"),
    }),
}

return Definition

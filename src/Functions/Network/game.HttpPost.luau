local Bytes = require("@finalUNC/Support/Bytes")
local Network = require("@finalUNC/Support/Network")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"game.HttpPost">

local Definition: Types.Definition = {
    Name = "game.HttpPost",
    Category = "Network",
    Tier = "Extended",
    Aliases = { "game.HttpPostAsync" },
    Lane = "HttpPost",
    Timeout = 120,
    Purpose = "Sends a POST request with a body and returns the body of the reply as a string",
    Signature = "game:HttpPost(Url: string, Data: string, ContentType: string?): string",
    Cases = {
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
                local Marker: string = Test:Random()

                Network.Fetch(Test, "a method call on game", {
                    Path = "/anything",
                    Json = true,
                    Send = function(Url: string): any
                        if Test.TargetName == "game.HttpPostAsync" then
                            return game:HttpPostAsync(Url, Marker, "text/plain")
                        end

                        return game:HttpPost(Url, Marker, "text/plain")
                    end,
                    Check = function(Reply: any): string?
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
            Run = function(Test: Test)
                Network.CheckFrames(Test, {
                    Body = Test:Random(),
                    Type = "text/plain",
                })
            end,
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
            Run = function(Test: Test)
                local Reply = Network.Fetch(Test, "a request with 256 different bytes", {
                    Path = "/anything",
                    Body = Bytes.All,
                    Type = "application/octet-stream",
                    Json = true,
                    Check = function(Reply: any): string?
                        return Bytes.Difference(Network.Payload(Reply.Json.data), Bytes.All)
                    end,
                })

                Bytes.Equal(
                    Test,
                    Network.Payload(Reply.Json.data),
                    Bytes.All,
                    "the binary data that the server received"
                )
            end,
        },
        {
            Name = "sends large data",
            Level = "Strict",
            Expect = "200000 bytes arrive complete, and the large reply is complete too",
            Fix = "Do not copy the data into a buffer with a fixed size, and append each part of the reply until the transfer ends",
            Run = function(Test: Test)
                local Text: string = string.rep(Test:Random(10), 20000)
                local Reply = Network.Fetch(Test, "a request with 200000 bytes", {
                    Path = "/anything",
                    Body = Text,
                    Type = "text/plain",
                    Json = true,
                    Check = function(Reply: any): string?
                        return Bytes.Difference(Network.Payload(Reply.Json.data), Text)
                    end,
                })

                Bytes.Equal(Test, Network.Payload(Reply.Json.data), Text, "the large data that the server received")
            end,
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
    },
}

return Definition

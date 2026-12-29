local Bytes = require("@finalUNC/Support/Bytes")
local Network = require("@finalUNC/Support/Network")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"httppost">

local Definition: Types.Definition = {
    Name = "httppost",
    Category = "Network",
    Tier = "Extended",
    Aliases = { "HttpPost", "http_post" },
    Lane = "HttpPost",
    Timeout = 120,
    Purpose = "Sends a POST request with a body and returns the body of the reply, as a global function",
    Signature = "httppost(Url: string, Data: string, ContentType: string?): string",
    Cases = {
        {
            Name = "sends the data and returns the reply",
            Level = "Core",
            Expect = "httppost(Url, Data, Type), or httppost(game, Url, Data, Type) as in Wave, sends the data and gives the body of the reply as a string",
            Fix = "Register the C function of game:HttpPost also as a global. When argument 1 is not a string, skip it and read the URL and the data after it",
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
            Name = "sends the content type",
            Level = "Strict",
            Expect = "the server receives the third argument as the Content-Type header",
            Fix = "Add a Content-Type header with the argument after the data. When the script gives none, any type is correct",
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
            Name = "rejects missing arguments",
            Level = "Strict",
            Expect = "httppost(nil) raises an error",
            Fix = "Check the URL and the data with luaL_checklstring before you start the request",
            Run = function(Test: Test)
                Network.Live(Test)
                Network.MustRaise(Test, "httppost(nil)", nil)
            end,
        },
    },
}

return Definition

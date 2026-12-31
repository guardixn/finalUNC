local Network = require("@finalUNC/Support/Network/Network")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")
local WebProof = require("@finalUNC/Support/Network/WebProof")

type Test = Types.TestOf<"httpget">

local Definition: Types.Definition = {
    Name = "httpget",
    Category = "Network",
    Tier = "Standard",
    Aliases = { "HttpGet", "http_get" },
    Lane = "HttpGet",
    Timeout = 120,
    Purpose = "Sends a GET request and returns the body of the reply, as a global function",
    Signature = "httpget(Url: string): string",
    Cases = Proof.AfterEach(Network.NewWebProof(), {
        {
            Name = "returns the body as a string",
            Level = "Core",
            Expect = "httpget(Url), or httpget(game, Url) as in Wave, gives the complete reply, and the server received the query of the URL",
            Fix = "Register the C function of game:HttpGet also as a global. Look at the type of argument 1: a string is the URL, and a userdata is game with the URL after it",
            Run = function(Test: Test)
                local Live = Network.Live(Test, true)

                Test:Equal(Network.HasMarker(Live.Reply, Live.Marker), nil, "the problem with the reply")
            end,
        },
        {
            Name = "receives a file from the web",
            Level = "Core",
            Expect = "all 8090 bytes of a picture on the server, which no script can make up",
            Fix = "Send the request to the server, and push the body with lua_pushlstring and its length, because a picture has zero bytes",
            Run = Network.CheckPicture,
        },
        {
            Name = "does not stop the game while it waits",
            Level = "Core",
            Expect = "the game runs more frames while the server waits for half a second",
            Fix = "Yield the Luau thread and do the transfer on a worker thread, as in game:HttpGet",
            Run = Network.CheckFrames,
        },
        {
            Name = "rejects a missing URL",
            Level = "Strict",
            Expect = "httpget(nil) raises an error",
            Fix = "Check the URL with luaL_checkstring before you start the request",
            Run = function(Test: Test)
                Network.Live(Test)
                Network.MustRaise(Test, "httpget(nil)", nil)
            end,
        },
        WebProof.Case("WebGet"),
    }),
}

return Definition

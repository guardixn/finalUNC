local EchoServers = require("@finalUNC/Support/EchoServers")
local Network = require("@finalUNC/Support/Network")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"game.HttpGet">

local function ReadId(Test: Test, Path: string, NoCache: boolean?): string
    local Id: any = nil

    Network.Fetch(Test, "a request for a new id", {
        Path = Path,
        Send = function(Address: string): any
            return Test.Target(game, Address, NoCache)
        end,
        Check = function(Reply: any): string?
            local Json = EchoServers.Decode(Reply.Body)

            Id = Json and Json.uuid

            return type(Id) ~= "string" and "a body without the id of the service" or nil
        end,
    })

    return Id
end

local Definition: Types.Definition = {
    Name = "game.HttpGet",
    Category = "Network",
    Tier = "Extended",
    Aliases = { "game.HttpGetAsync" },
    Lane = "HttpGet",
    Timeout = 120,
    Purpose = "Sends a GET request and returns the body of the reply as a string",
    Signature = "game:HttpGet(Url: string, NoCache: any?): string",
    Cases = {
        {
            Name = "returns the body as a string",
            Level = "Core",
            Expect = "a string with the complete reply, and the server received the query of the URL",
            Fix = "Return only the body, not the reply table of request. The first argument of the C function is game, so the URL is at index 2",
            Run = function(Test: Test)
                local Live = Network.Live(Test, true)

                Test:Equal(Network.HasMarker(Live.Reply, Live.Marker), nil, "the problem with the reply")
            end,
        },
        {
            Name = "receives a file from the web",
            Level = "Core",
            Expect = "all 8090 bytes of a picture on the server, which no script can make up",
            Fix = "Send the request to the server. Push the body with lua_pushlstring and its length. lua_pushstring stops at the first zero byte, so pictures and sounds arrive cut",
            Run = Network.CheckPicture,
        },
        {
            Name = "works as a method of game",
            Level = "Core",
            Expect = "game:HttpGet(Url) gives the same kind of result as game.HttpGet(game, Url)",
            Fix = "A method call uses __namecall and a read of the field uses __index. Answer the name HttpGet in both metamethods of game",
            Run = function(Test: Test)
                Network.FetchMarker(Test, "a method call on game", function(Url: string): any
                    if Test.TargetName == "game.HttpGetAsync" then
                        return game:HttpGetAsync(Url)
                    end

                    return game:HttpGet(Url)
                end)
            end,
        },
        {
            Name = "does not stop the game while it waits",
            Level = "Core",
            Expect = "the game runs more frames while the server waits for half a second",
            Fix = "Do the transfer on a worker thread. Yield the Luau thread and resume it from the task scheduler when the reply is complete",
            Run = function(Test: Test)
                Network.CheckFrames(Test, {})
            end,
        },
        {
            Name = "a waiting thread can be cancelled",
            Level = "Strict",
            Expect = "task.cancel ends three threads that wait for a reply. They never continue, and the next request gets its own reply",
            Fix = "Keep a reference to the waiting thread, and check its state before you resume it. If the script cancelled it, drop the reply. Script hubs cancel a slow download after some seconds, and a resume of a dead thread can close the client",
            Run = function(Test: Test)
                Network.CheckCancel(Test)
            end,
        },
        {
            Name = "runs coroutine.finally of a waiting thread",
            Level = "Strict",
            Expect = "a callback from coroutine.finally gets finished and the result of a thread that waited in game:HttpGet",
            Fix = "Resume the thread through the task scheduler of Roblox. If you call lua_resume yourself, ask lua_hasfinalizers when the thread has ended, then run the function from lua_pushfinalizerfunction",
            Run = Network.CheckFinally,
        },
        {
            Name = "receives a large reply",
            Level = "Strict",
            Expect = "a reply of 100000 bytes is complete",
            Fix = "The HTTP library gives the body in parts. Append each part to one buffer until the transfer ends, and do not use a buffer with a fixed size",
            Run = function(Test: Test)
                local Reply = Network.Fetch(Test, "a large reply", {
                    Path = "/bytes/100000?seed=7",
                    Check = function(Reply: any): string?
                        return #Reply.Body ~= 100000 and `{#Reply.Body} bytes instead of 100000` or nil
                    end,
                })

                Test:Equal(#Reply.Body, 100000, "the number of bytes")
            end,
        },
        {
            Name = "decompresses the reply",
            Level = "Strict",
            Expect = "the plain text of a reply that the server sent with gzip",
            Fix = "Turn on automatic decompression: CURLOPT_ACCEPT_ENCODING with an empty string, or WINHTTP_OPTION_DECOMPRESSION",
            Run = function(Test: Test)
                Network.Fetch(Test, "a compressed reply", {
                    Path = "/gzip",
                    Check = function(Reply: any): string?
                        if string.sub(Reply.Body, 1, 2) == "\31\139" then
                            return "a body that is still compressed"
                        end

                        local Json = EchoServers.Decode(Reply.Body)

                        return (not Json or Json.gzipped ~= true) and "a body that is not the complete text" or nil
                    end,
                })
            end,
        },
        {
            Name = "follows redirects",
            Level = "Strict",
            Expect = "two 302 replies lead to the body of the last page",
            Fix = "Turn on redirects (CURLOPT_FOLLOWLOCATION, or keep the WinHTTP default). Script links often redirect to another address",
            Run = function(Test: Test)
                Network.Fetch(Test, "a request with two redirects", {
                    Path = "/redirect/2",
                    Json = true,
                    Check = function(Reply: any): string?
                        return not string.find(Reply.Json.url, "/get$") and "a reply from another page" or nil
                    end,
                })
            end,
        },
        {
            Name = "accepts true as the second argument",
            Level = "Strict",
            Expect = "game:HttpGet(Url, true) works, because many scripts call it in this way",
            Fix = "Ignore the second argument, or use it only to skip your cache. Do not pass it to the engine method HttpGetAsync, which expects an Enum.HttpRequestType there",
            Run = function(Test: Test)
                if Test.TargetName == "game.HttpGetAsync" then
                    Test:Skip("this executor only has the engine method, and its second argument is an enum")
                end

                Network.FetchMarker(Test, "a call with true as the second argument", function(Url: string): any
                    return Test.Target(game, Url, true)
                end)
            end,
        },
        {
            Name = "true as the second argument does not turn a cache on",
            Level = "Strict",
            Expect = "two calls with true give two new ids from a page that makes ids, or the executor caches the calls without true as well",
            Fix = "When the second argument is true, do not read your cache and do not let the HTTP library use its own. A test for the wrong value turns the cache on in place of off",
            Run = function(Test: Test)
                if Test.TargetName == "game.HttpGetAsync" then
                    Test:Skip("this executor only has the engine method, and its second argument is an enum")
                end

                local Path: string = `/uuid?probe={Test:Random()}`

                if ReadId(Test, Path, true) ~= ReadId(Test, Path, true) then
                    return
                end

                Path = `/uuid?probe={Test:Random()}`

                Test:True(ReadId(Test, Path) == ReadId(Test, Path), "two calls without true also give one saved reply")
                Test:Note(
                    "this executor saves replies and ignores the second argument. Many scripts pass true to get a new copy"
                )
            end,
        },
        {
            Name = "accepts game from workspace.Parent",
            Level = "Strict",
            Expect = "game.HttpGet(workspace.Parent, Url) gives the reply, because workspace.Parent is the same DataModel",
            Fix = "Check that the first argument is an Instance of the class DataModel. Do not compare it with one saved userdata. Dex and other tools get game in this way",
            Run = function(Test: Test)
                Network.FetchMarker(Test, "a call with workspace.Parent", function(Url: string): any
                    return Test.Target(workspace.Parent, Url)
                end)
            end,
        },
        {
            Name = "rejects a missing URL",
            Level = "Strict",
            Expect = "game:HttpGet(nil) raises an error",
            Fix = "Check the URL with luaL_checkstring(L, 2) before you start the request. Without the check, the script waits for a request that never starts",
            Run = function(Test: Test)
                Network.Live(Test)
                Network.MustRaise(Test, "game:HttpGet(nil)", game, nil)
            end,
        },
    },
}

return Definition

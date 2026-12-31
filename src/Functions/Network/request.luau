local Bytes = require("@finalUNC/Support/Files/Bytes")
local EchoServers = require("@finalUNC/Support/Network/EchoServers")
local Network = require("@finalUNC/Support/Network/Network")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")
local WebProof = require("@finalUNC/Support/Network/WebProof")

type Test = Types.TestOf<"request">

local MissingPage: EchoServers.Query = {
    Path = "/status/404",
    Method = "GET",
    Status = 404,
}

local function CheckMessage(Test: Test, Message: unknown, Text: string): ()
    local Lower: string = string.lower(Test:Type(Message, "string", "StatusMessage"))

    if not string.find(Lower, Text, 1, true) then
        Test:Fail("StatusMessage", `a text that contains {Text}, in any letter case`, Test.Describe(Message))
    end
end

local Definition: Types.Definition = {
    Name = "request",
    Category = "Network",
    Tier = "Standard",
    Aliases = { "http_request", "http.request", "syn.request", "httprequest", "httpRequest" },
    Lane = "Request",
    Timeout = 120,
    Purpose = "Sends one HTTP request, waits for the reply and returns it as a table",
    Signature = "request(Options: {Url: string, Method: string, Headers: {[string]: string}?, Body: string?, Cookies: {[string]: string}?}): {Success: boolean, StatusCode: number, StatusMessage: string, Headers: {[string]: string}, Body: string}",
    Cases = Proof.AfterEach(Network.NewWebProof(), {
        {
            Name = "returns a complete reply table",
            Level = "Core",
            Expect = "a table with Success = true, StatusCode = 200, a StatusMessage string, a Body string and the reply headers as strings",
            Fix = "Fill all five fields before you resume the thread. Push the status with lua_pushinteger, not as text, and put each reply header into the Headers table under its name",
            Run = function(Test: Test)
                local Reply = Network.Live(Test, true).Reply
                local Kind = EchoServers.Header(Reply.Headers, "Content-Type")

                Test:Equal(Reply.Status, 200, "StatusCode")
                Test:Equal(Reply.Success, true, "Success")
                Test:Type(Reply.Message, "string", "StatusMessage")

                for Key: unknown, Value: unknown in next, Test:Type(Reply.Headers, "table", "Headers") do
                    Test:True(
                        type(Key) == "string" and type(Value) == "string",
                        "each reply header has a string name and a string value"
                    )
                end

                Test:True(
                    type(Kind) == "string" and string.find(Kind, "json", 1, true) ~= nil,
                    "Headers has the Content-Type that the server sent"
                )
            end,
        },
        {
            Name = "sends the query and the headers",
            Level = "Core",
            Expect = "the server receives the query of the URL and the header that the script gave",
            Fix = "Send the URL with its query string, and add each entry of Headers to the request (CURLOPT_HTTPHEADER or WinHttpAddRequestHeaders). Read the value of each entry, not only its name",
            Run = function(Test: Test)
                local Live = Network.Live(Test)

                Test:Equal(type(Live.Reply.Json.args), "table", "the type of the query that the server received")
                Test:True(
                    EchoServers.First(Live.Reply.Json.args.probe) == Live.Marker,
                    "the server received the random query value"
                )
                Test:True(
                    EchoServers.Header(Live.Reply.Json.headers, Live.Header) == Live.Value,
                    "the server received the random header value"
                )
            end,
        },
        {
            Name = "receives a file from the web",
            Level = "Core",
            Expect = "Body has all 8090 bytes of a picture on the server, which no script can make up",
            Fix = "Send the request to the server. Push Body with lua_pushlstring and its length, because a picture has zero bytes, and append each part that the write callback gets",
            Run = Network.CheckPicture,
        },
        {
            Name = "sends the body of a POST request",
            Level = "Core",
            Expect = "the server receives the method POST and the same UTF-8 text",
            Fix = "Pass Method to the HTTP library and send Body with its real length. In libcurl, set CURLOPT_POSTFIELDSIZE_LARGE before CURLOPT_COPYPOSTFIELDS",
            Run = function(Test: Test)
                local Text: string = `{Test:Random()} \208\191\226\156\147`
                local Reply = Network.Fetch(Test, "a POST request with text", {
                    Path = "/anything",
                    Method = "POST",
                    Type = "text/plain",
                    Body = Text,
                    Json = true,
                })

                Test:Equal(Reply.Json.method, "POST", "the method that the server received")
                Bytes.Equal(Test, Network.Payload(Reply.Json.data), Text, "the body that the server received")
            end,
        },
        {
            Name = "returns a 404 as a normal reply",
            Level = "Core",
            Expect = "no error, and StatusCode = 404",
            Fix = "Raise an error only when there is no HTTP reply. An error status is a reply too, and the script reads it from StatusCode",
            Run = function(Test: Test)
                local Reply = Network.Fetch(Test, "a request for a page that does not exist", MissingPage)

                Test:Equal(Reply.Status, 404, "StatusCode")
            end,
        },
        {
            Name = "does not stop the game while it waits",
            Level = "Core",
            Expect = "the game runs more frames while the server waits for half a second",
            Fix = "Do the transfer on a worker thread. Yield the Luau thread with lua_yield, and resume it from the Roblox task scheduler when the reply is complete",
            Run = Network.CheckFrames,
        },
        {
            Name = "a waiting thread can be cancelled",
            Level = "Strict",
            Expect = "task.cancel ends three threads that wait for a reply. They never continue, and the next request gets its own reply",
            Fix = "Keep a reference to the waiting thread, and check its state before you resume it. If the script cancelled it, drop the reply. Script hubs cancel a slow download after some seconds, and a resume of a dead thread can close the client",
            Run = Network.CheckCancel,
        },
        {
            Name = "runs coroutine.finally of a waiting thread",
            Level = "Strict",
            Expect = "a callback from coroutine.finally gets finished and the result of a thread that waited in request",
            Fix = "Resume the thread through the task scheduler of Roblox. If you call lua_resume yourself, ask lua_hasfinalizers when the thread has ended, then run the function from lua_pushfinalizerfunction",
            Run = Network.CheckFinally,
        },
        {
            Name = "Success is false for a 404",
            Level = "Strict",
            Expect = "Success is false when the status is not from 200 to 299",
            Fix = "Set Success = StatusCode >= 200 and StatusCode < 300, as Real and Volcano document it. The result of the transfer (CURLE_OK) tells only that a reply arrived",
            Run = function(Test: Test)
                local Reply = Network.Fetch(Test, "a request for a page that does not exist", MissingPage)

                Test:Equal(Reply.Success, false, "Success")
            end,
        },
        {
            Name = "StatusMessage is the text of the status",
            Level = "Strict",
            Expect = "StatusMessage has OK for 200 and Not Found for 404, in any letter case",
            Fix = "HTTP/2 sends no reason phrase. When the wire has none, take the text from a table of the standard phrases, such as 404 = Not Found",
            Run = function(Test: Test)
                local Good = Network.Live(Test).Reply
                local Missing = Network.Fetch(Test, "a request for a page that does not exist", {
                    Host = "https://httpbingo.org",
                    Path = "/status/404",
                    Method = "GET",
                    Status = 404,
                })

                CheckMessage(Test, Good.Message, "ok")
                CheckMessage(Test, Missing.Message, "not found")
            end,
        },
        {
            Name = "adds a User-Agent header",
            Level = "Strict",
            Expect = "the server receives a User-Agent header that is not empty",
            Fix = "Set a default User-Agent such as ExecutorName/1.0 (CURLOPT_USERAGENT or the first argument of WinHttpOpen). Some servers refuse a request that has none",
            Run = function(Test: Test)
                local List = Network.Live(Test).Reply.Json.headers
                local Agent = EchoServers.Header(List, "User-Agent")
                local Named: boolean = false

                for Key: unknown in next, List do
                    local Name: string = string.lower(tostring(Key))

                    for _, Ending: string in { "fingerprint$", "user%-identifier$", "signature$" } do
                        Named = Named or string.find(Name, Ending) ~= nil
                    end
                end

                if not Named then
                    Test:Note(
                        "no Fingerprint, User-Identifier or Signature header was sent, so servers cannot recognize a user of this executor"
                    )
                end

                Test:True(type(Agent) == "string" and Agent ~= "", "the server received a User-Agent that is not empty")
            end,
        },
        {
            Name = "uses GET when Method is missing",
            Level = "Strict",
            Expect = "a table with only Url sends a GET request, or it raises an error, because sUNC and UNC require Method",
            Fix = "Set the method to GET before you read the options table, and replace it only if the Method field is not nil. Never send another method",
            Run = function(Test: Test)
                local Url: string = `{Network.Live(Test).Host}/anything`
                local State: string = EchoServers.Attempt(10, function(): unknown
                    return Test.Target({
                        Url = Url,
                    })
                end)

                if State == "raised" then
                    Test:Note(
                        "this executor needs Method. sUNC and UNC declare it as required, but most executors use GET"
                    )
                    Network.Fetch(Test, "a request with Method", {
                        Path = "/anything",
                        Method = "GET",
                        Json = true,
                    })
                    return
                end

                local Reply = Network.Fetch(Test, "a request without Method", {
                    Path = "/anything",
                    Json = true,
                })

                Test:Equal(Reply.Json.method, "GET", "the method that the server received")
            end,
        },
        {
            Name = "supports PUT, PATCH and DELETE",
            Level = "Strict",
            Expect = "the server receives each method, and the body of PUT and PATCH",
            Fix = "Set CURLOPT_CUSTOMREQUEST to the method, and send the body also for PUT and PATCH, not only for POST",
            Run = function(Test: Test)
                for _, Method: string in { "PUT", "PATCH" } do
                    local Text: string = `{Method} {Test:Random()}`
                    local Reply = Network.Fetch(Test, `a {Method} request`, {
                        Path = "/anything",
                        Method = Method,
                        Type = "text/plain",
                        Body = Text,
                        Json = true,
                    })

                    Test:Equal(Reply.Json.method, Method, "the method that the server received")
                    Bytes.Equal(Test, Network.Payload(Reply.Json.data), Text, `the body of the {Method} request`)
                end

                local Reply = Network.Fetch(Test, "a DELETE request", {
                    Path = "/anything",
                    Method = "DELETE",
                    Json = true,
                })

                Test:Equal(Reply.Json.method, "DELETE", "the method that the server received")
            end,
        },
        {
            Name = "supports HEAD",
            Level = "Strict",
            Expect = "HEAD gives the status 200 with an empty Body",
            Fix = "Accept the method, because sUNC lists it, and set CURLOPT_NOBODY for it. Without this option the client waits for a body that never comes",
            Run = function(Test: Test)
                local Head = Network.Fetch(Test, "a HEAD request", {
                    Path = "/get",
                    Method = "HEAD",
                })

                Test:Equal(Head.Status, 200, "StatusCode of the HEAD request")
                Test:Equal(#Head.Body, 0, "the length of Body after a HEAD request")
            end,
        },
        {
            Name = "supports OPTIONS",
            Level = "Strict",
            Expect = "OPTIONS gives the list of methods that the server allows",
            Fix = "Accept the method, because sUNC lists it, and send it with CURLOPT_CUSTOMREQUEST. Do not replace it with GET",
            Run = function(Test: Test)
                local Options = Network.Fetch(Test, "an OPTIONS request", {
                    Path = "/get",
                    Method = "OPTIONS",
                })

                Test:Equal(Options.Status, 200, "StatusCode of the OPTIONS request")
                Test:True(
                    EchoServers.Header(Options.Headers, "Access-Control-Allow-Methods") ~= nil,
                    "the reply to OPTIONS has the header Access-Control-Allow-Methods"
                )
            end,
        },
        {
            Name = "keeps binary data",
            Level = "Strict",
            Expect = "all 256 byte values arrive at the server without a change",
            Fix = "Read Body with lua_tolstring and give its length to the HTTP library, because a C string ends at the first zero byte",
            Run = Network.CheckBinary,
        },
        {
            Name = "sends large data",
            Level = "Strict",
            Expect = "200000 bytes arrive complete, and the large reply is complete too",
            Fix = "Do not copy Body into a buffer with a fixed size. In the write callback, append each part and do not keep only the last one",
            Run = Network.CheckLarge,
        },
        {
            Name = "sends a body without a type as plain data",
            Level = "Strict",
            Expect = "a POST request with a Body and no Content-Type header is not sent as a form",
            Fix = "libcurl adds the type application/x-www-form-urlencoded to each POST body, and the server then reads the text as a form. When the script gives no Content-Type, remove this default with the header line Content-Type: and no value",
            Run = function(Test: Test)
                local Text: string = Test:Random()
                local Reply = Network.Fetch(Test, "a POST request without a Content-Type header", {
                    Path = "/anything",
                    Method = "POST",
                    Body = Text,
                    Json = true,
                })

                local Kind = EchoServers.Header(Reply.Json.headers, "Content-Type")
                local Lower: string = type(Kind) == "string" and string.lower(Kind) or ""
                local IsForm: boolean = string.find(Lower, "x-www-form-urlencoded", 1, true) ~= nil

                Test:False(IsForm, "the server received the type of a web form")
                Bytes.Equal(Test, Network.Payload(Reply.Json.data), Text, "the body that the server received")
            end,
        },
        {
            Name = "decompresses the reply",
            Level = "Strict",
            Expect = "Body has the plain text of a reply that the server sent with gzip",
            Fix = "Turn on automatic decompression: CURLOPT_ACCEPT_ENCODING with an empty string, or WINHTTP_OPTION_DECOMPRESSION. The raw data starts with the bytes 1F 8B",
            Run = function(Test: Test)
                local Reply = Network.Fetch(Test, "a request for a compressed reply", {
                    Path = "/gzip",
                    Method = "GET",
                })

                Test:Equal(Reply.Status, 200, "StatusCode")
                Test:False(string.sub(Reply.Body, 1, 2) == "\31\139", "Body is still compressed")

                local Json = EchoServers.Decode(Reply.Body)

                Test:True(Json ~= nil and Json.gzipped == true, "Body is the complete JSON text of the service")
            end,
        },
        {
            Name = "follows redirects",
            Level = "Strict",
            Expect = "two 302 replies lead to the last page",
            Fix = "Turn on redirects (CURLOPT_FOLLOWLOCATION, or keep the WinHTTP default). Many download links depend on this",
            Run = Network.CheckRedirects,
        },
        {
            Name = "a 307 redirect repeats the request",
            Level = "Strict",
            Expect = "after a 307 reply, the new address gets the same method and the same body",
            Fix = "After a 307 or 308, send the method and the body again. Only a 301, 302 or 303 can change a POST into a GET",
            Run = function(Test: Test)
                local Text: string = Test:Random()
                local Reply = Network.Fetch(Test, "a POST request with a 307 redirect", {
                    Path = "/redirect-to?url=/anything&status_code=307",
                    Method = "POST",
                    Type = "text/plain",
                    Body = Text,
                    Json = true,
                })

                Test:Equal(Reply.Json.method, "POST", "the method after a 307 redirect")
                Bytes.Equal(Test, Network.Payload(Reply.Json.data), Text, "the body after a 307 redirect")
            end,
        },
        {
            Name = "sends the Cookies field",
            Level = "Strict",
            Expect = "the server receives each entry of Cookies in the Cookie header",
            Fix = "Join the entries of the Cookies table as name=value with a semicolon and a space between them, and send them as one Cookie header (CURLOPT_COOKIE)",
            Run = function(Test: Test)
                local First: string, Second: string = Values.RandomName(), Values.RandomName()
                local One: string, Two: string = Test:Random(), Test:Random()
                local Reply = Network.Fetch(Test, "a request with cookies", {
                    Path = "/cookies",
                    Method = "GET",
                    Cookies = {
                        [First] = One,
                        [Second] = Two,
                    },
                })

                Test:Equal(Reply.Status, 200, "StatusCode")

                local Json = EchoServers.Decode(Reply.Body)
                local List: any = Json and (Json.cookies or Json)

                Test:True(type(List) == "table", "the reply is the cookie list of the service")
                Test:True(List[First] == One, "the server received the first cookie")
                Test:True(List[Second] == Two, "the server received the second cookie")
            end,
        },
        {
            Name = "two requests at the same time get their own replies",
            Level = "Strict",
            Expect = "each thread receives the reply to its own request",
            Fix = "Keep the reply buffer, the headers and the waiting thread in one object for each request. A static buffer or one global waiting thread mixes the replies",
            Run = function(Test: Test)
                local One: string, Two: string = Test:Random(), Test:Random()
                local Replies: { EchoServers.Reply } = Network.FetchAll(Test, "two requests at the same time", {
                    { Path = `/get?probe={One}`, Method = "GET", Json = true },
                    { Path = `/get?probe={Two}`, Method = "GET", Json = true },
                })

                Test:Equal(
                    EchoServers.First(Replies[1].Json.args.probe),
                    One,
                    "the marker in the reply to the first thread"
                )
                Test:Equal(
                    EchoServers.First(Replies[2].Json.args.probe),
                    Two,
                    "the marker in the reply to the second thread"
                )
            end,
        },
        {
            Name = "rejects missing options",
            Level = "Strict",
            Expect = "request(nil) raises an error",
            Fix = "Check the argument with luaL_checktype(L, 1, LUA_TTABLE) before you start the request",
            Run = function(Test: Test)
                Network.Live(Test)
                Network.MustRaise(Test, "request(nil)", nil)
            end,
        },
        {
            Name = "a server that does not exist is not a success",
            Level = "Strict",
            Expect = "an error, a text with the reason, or Success = false",
            Fix = "When the transfer fails, raise an error in the waiting thread or return Success = false. Never return Success = true without a status from a server",
            Run = function(Test: Test)
                Network.Live(Test)

                local Url: string = `https://{Test:Random()}.invalid/`
                local State: string, Reply = EchoServers.Attempt(30, function(): unknown
                    return Test.Target({
                        Url = Url,
                        Method = "GET",
                    })
                end)

                Test:Differs(State, "silent", "the state of the call after 30 seconds")

                if State == "raised" then
                    return
                end

                if type(Reply) == "string" and Reply ~= "" then
                    Test:Note(
                        "a failed request returns a text. An error is better, because scripts read the fields of a table"
                    )
                    return
                end

                Test:Equal(type(Reply), "table", "the type of the reply from a server that does not exist")
                Test:Equal(Reply.Success, false, "Success for a server that does not exist")
            end,
        },
        WebProof.Case("WebRequest"),
        {
            Name = "finds a header with another casing",
            Level = "Strict",
            Expect = "with the header content-type in small letters, the server gets the type of the script one time, and no second type",
            Fix = "Compare header names without the casing before you add your default headers. Else a script that writes content-type sends two of them, and many servers refuse that",
            Run = function(Test: Test)
                local Type: string = `text/{Test:Random()}`
                local Reply = Network.Fetch(Test, "a POST request with a header in small letters", {
                    Path = "/anything",
                    Method = "POST",
                    Headers = {
                        ["content-type"] = Type,
                    },
                    Body = "text",
                    Json = true,
                })
                local Found: { string } = {}

                for Name: unknown, Value: unknown in next, Reply.Json.headers do
                    if type(Name) == "string" and string.lower(Name) == "content-type" then
                        for _, v: unknown in next, (type(Value) == "table" and Value or { Value }) do
                            table.insert(Found, tostring(v))
                        end
                    end
                end

                Test:Equal(table.concat(Found, ", "), Type, "each Content-Type that the server received")
            end,
        },
        {
            Name = "leaves an encoded URL as it is",
            Level = "Strict",
            Expect = "a query with %2F, %20, %26 and %3D reaches the server with exactly these signs",
            Fix = "Pass the URL to the HTTP library without a change. If you encode it again, %20 becomes %2520, and the server gets another value",
            Run = function(Test: Test)
                Network.Fetch(Test, "a URL with encoded signs", {
                    Path = "/get?probe=a%2Fb%20c%26d%3De",
                    Method = "GET",
                    Json = true,
                    Check = function(Reply): string?
                        local Got: unknown = type(Reply.Json.args) == "table"
                            and EchoServers.First(Reply.Json.args.probe)

                        return Got ~= "a/b c&d=e" and `the query value {Test.Describe(Got)} instead of "a/b c&d=e"`
                            or nil
                    end,
                })
                Test:True(true, "whether the encoded signs arrive as they are")
            end,
        },
    }),
}

return Definition

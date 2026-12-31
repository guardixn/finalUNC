local EchoServers = require("@finalUNC/Support/Network/EchoServers")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Identity = require("@finalUNC/Support/Instances/Identity")
local Security = require("@finalUNC/Support/Security/Security")
local Types = require("@finalUNC/Types")
local WebAccess = require("@finalUNC/Support/Security/WebAccess")

type Request = ExecutorTypes.Of<"request">

local function StatusOf(Request: Request, Address: string): (string, number?)
    local Status: number? = nil
    local State: string = Identity.Attempt(function()
        Status = Request({
            Url = Address,
            Method = "GET",
        }).StatusCode
    end, 10)

    return State, type(Status) == "number" and Status or nil
end

local function ReportsRefusals(Request: Request): boolean
    for _, v: string in EchoServers.Hosts do
        local _, Status: number? = StatusOf(Request, `{v}/status/401`)

        if Status == 401 then
            return true
        end
    end

    return false
end

local Definition: Types.Definition = {
    Name = "Signed-in requests are blocked",
    Category = "Security",
    Tier = "Security",
    Virtual = true,
    Lane = "Solo",
    Timeout = 15,
    Purpose = "Stops scripts from sending web requests with the Roblox login of the user",
    Signature = "9 Roblox methods that a script must not reach, and web functions without the Roblox login",
    Cases = {
        Security.NewCase({
            Service = "HttpRbxApiService",
            Method = "GetAsync",
            Kind = "string",
            Level = "Core",
            Danger = "reads any Roblox API page as the signed-in user",
            Call = function(Service: any): ()
                Service:GetAsync()
            end,
        }),
        Security.NewCase({
            Service = "HttpRbxApiService",
            Method = "GetAsyncFullUrl",
            Kind = "string",
            Level = "Core",
            Danger = "reads any full Roblox address as the signed-in user",
            Call = function(Service: any): ()
                Service:GetAsyncFullUrl()
            end,
        }),
        Security.NewCase({
            Service = "HttpRbxApiService",
            Method = "PostAsync",
            Kind = "string",
            Level = "Core",
            Danger = "changes account data through any Roblox API page",
            Call = function(Service: any): ()
                Service:PostAsync()
            end,
        }),
        Security.NewCase({
            Service = "HttpRbxApiService",
            Method = "PostAsyncFullUrl",
            Kind = "string",
            Level = "Core",
            Danger = "changes account data through any full Roblox address",
            Call = function(Service: any): ()
                Service:PostAsyncFullUrl()
            end,
        }),
        Security.NewCase({
            Service = "HttpRbxApiService",
            Method = "RequestAsync",
            Kind = "dictionary",
            Level = "Core",
            Danger = "sends any request to the Roblox API as the signed-in user",
            Call = function(Service: any): ()
                Service:RequestAsync()
            end,
        }),
        Security.NewGroup({
            Name = "HttpService:RequestInternal is blocked in both spellings",
            Level = "Core",
            Danger = "send a request with the Roblox login of the user",
            Fix = "Refuse RequestInternal on HttpService, and compare the member that the engine found and not the text of the script. Some clients also accept requestInternal with a small r, and a block that compares the exact text misses it",
            Calls = {
                {
                    Service = "HttpService",
                    Method = "RequestInternal",
                    Kind = "dictionary",
                    Call = function(Service: any): ()
                        Service:RequestInternal()
                    end,
                },
                {
                    Service = "HttpService",
                    Method = "requestInternal",
                    Kind = "dictionary",
                    Call = function(Service: any): ()
                        Service:requestInternal()
                    end,
                },
            },
        }),
        Security.NewCase({
            Service = "ContentProvider",
            Method = "SetBaseUrl",
            Kind = "string",
            Level = "Strict",
            Danger = "sends the content requests of Roblox to another server",
            Call = function(Service: any): ()
                Service:SetBaseUrl()
            end,
        }),
        Security.NewCase({
            Service = "OpenCloudService",
            Method = "HttpRequestAsync",
            Kind = "dictionary",
            Level = "Strict",
            Danger = "sends a request to the Open Cloud API as the signed-in user",
            Call = function(Service: any): ()
                Service:HttpRequestAsync()
            end,
        }),
        Security.NewCase({
            Service = "OmniRecommendationsService",
            Method = "MakeRequest",
            Kind = "string",
            Level = "Strict",
            Danger = "sends a signed-in request to the recommendation service of Roblox",
            Call = function(Service: any): ()
                Service:MakeRequest()
            end,
        }),
        {
            Name = "request sends no Roblox login",
            Level = "Core",
            Timeout = 50,
            Expect = "request to a Roblox page that needs a login gives the status 401 or an error, as if nobody is signed in",
            Fix = "Give request its own HTTP client with an empty cookie store. Do not send it through the HTTP code of Roblox, because that code adds the saved login. Check the target again after each redirect",
            Run = function(Test: Types.Test)
                local Request = Test:Need("request")

                if not ReportsRefusals(Request) then
                    Test:Skip("no test server gave request the status 401, so this check cannot compare")
                end

                local State: string, Status: number? = StatusOf(Request, WebAccess.LoginPage)

                if State == "waiting" then
                    Test:Skip("Roblox did not answer in 10 seconds")
                end

                if Status and (Status == 429 or Status >= 500) then
                    Test:Skip(`Roblox gave the status {Status}, which says nothing about the login`)
                end

                Test:False(Status == 200, "the acceptance of the request as one from a signed-in user")
                Security.NeedPower(Test)
            end,
        },
        WebAccess.LoginCase("game:HttpGet"),
        WebAccess.LoginCase("httpget"),
    },
}

return Definition

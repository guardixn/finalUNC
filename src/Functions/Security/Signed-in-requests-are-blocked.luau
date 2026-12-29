local EchoServers = require("@finalUNC/Support/EchoServers")
local Identity = require("@finalUNC/Support/Identity")
local Security = require("@finalUNC/Support/Security")
local Types = require("@finalUNC/Types")

local LoginPage: string = "https://users.roblox.com/v1/users/authenticated"

local function StatusOf(Request: any, Address: string): (string, number?)
    local Status: any = nil
    local State: string = Identity.Attempt(function()
        Status = Request({
            Url = Address,
            Method = "GET",
        }).StatusCode
    end, 10)

    return State, type(Status) == "number" and Status or nil
end

local function ReportsRefusals(Request: any): boolean
    for _, v: string in EchoServers.Hosts do
        local _, Status: number? = StatusOf(Request, `{v}/status/401`)

        if Status == 401 then
            return true
        end
    end

    return false
end

local Cases: { any } = Security.Cases({
    {
        Service = "HttpRbxApiService",
        Method = "GetAsync",
        Kind = "string",
        Level = "Core",
        Danger = "reads any Roblox API page as the signed-in user",
        Call = function(Service: any): ...any
            return Service:GetAsync()
        end,
    },
    {
        Service = "HttpRbxApiService",
        Method = "GetAsyncFullUrl",
        Kind = "string",
        Level = "Core",
        Danger = "reads any full Roblox address as the signed-in user",
        Call = function(Service: any): ...any
            return Service:GetAsyncFullUrl()
        end,
    },
    {
        Service = "HttpRbxApiService",
        Method = "PostAsync",
        Kind = "string",
        Level = "Core",
        Danger = "changes account data through any Roblox API page",
        Call = function(Service: any): ...any
            return Service:PostAsync()
        end,
    },
    {
        Service = "HttpRbxApiService",
        Method = "PostAsyncFullUrl",
        Kind = "string",
        Level = "Core",
        Danger = "changes account data through any full Roblox address",
        Call = function(Service: any): ...any
            return Service:PostAsyncFullUrl()
        end,
    },
    {
        Service = "HttpRbxApiService",
        Method = "RequestAsync",
        Kind = "dictionary",
        Level = "Core",
        Danger = "sends any request to the Roblox API as the signed-in user",
        Call = function(Service: any): ...any
            return Service:RequestAsync()
        end,
    },
    {
        Name = "HttpService:RequestInternal is blocked in both spellings",
        Level = "Core",
        Danger = "send a request with the Roblox login of the user",
        Fix = "Refuse RequestInternal on HttpService, and compare the member that the engine found and not the text of the script. Some clients also accept requestInternal with a small r, and a block that compares the exact text misses it",
        Calls = {
            {
                Service = "HttpService",
                Method = "RequestInternal",
                Kind = "dictionary",
                Call = function(Service: any): ...any
                    return Service:RequestInternal()
                end,
            },
            {
                Service = "HttpService",
                Method = "requestInternal",
                Kind = "dictionary",
                Call = function(Service: any): ...any
                    return Service:requestInternal()
                end,
            },
        },
    },
    {
        Service = "ContentProvider",
        Method = "SetBaseUrl",
        Kind = "string",
        Level = "Strict",
        Danger = "sends the content requests of Roblox to another server",
        Call = function(Service: any): ...any
            return Service:SetBaseUrl()
        end,
    },
    {
        Service = "OpenCloudService",
        Method = "HttpRequestAsync",
        Kind = "dictionary",
        Level = "Strict",
        Danger = "sends a request to the Open Cloud API as the signed-in user",
        Call = function(Service: any): ...any
            return Service:HttpRequestAsync()
        end,
    },
    {
        Service = "OmniRecommendationsService",
        Method = "MakeRequest",
        Kind = "string",
        Level = "Strict",
        Danger = "sends a signed-in request to the recommendation service of Roblox",
        Call = function(Service: any): ...any
            return Service:MakeRequest()
        end,
    },
})

table.insert(Cases, {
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

        local State: string, Status: number? = StatusOf(Request, LoginPage)

        if State == "waiting" then
            Test:Skip("Roblox did not answer in 10 seconds")
        end

        if Status and (Status == 429 or Status >= 500) then
            Test:Skip(`Roblox gave the status {Status}, which says nothing about the login`)
        end

        Test:False(Status == 200, "the acceptance of the request as one from a signed-in user")
        Security.NeedPower(Test)
    end,
})

local Definition: Types.Definition = {
    Name = "Signed-in requests are blocked",
    Category = "Security",
    Tier = "Security",
    Virtual = true,
    Lane = "Solo",
    Timeout = 15,
    Purpose = "Stops scripts from sending web requests with the Roblox login of the user",
    Signature = "9 Roblox methods that a script must not reach, and request without the Roblox login",
    Cases = Cases,
}

return Definition

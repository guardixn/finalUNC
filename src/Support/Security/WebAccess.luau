local Identity = require("@finalUNC/Support/Instances/Identity")
local OutsideFiles = require("@finalUNC/Support/Security/OutsideFiles")
local Security = require("@finalUNC/Support/Security/Security")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")
local Vulnerabilities = require("@finalUNC/Support/Security/Vulnerabilities")

type WebFunction = Vulnerabilities.WebFunction

local WebAccess = {
    LoginPage = "https://users.roblox.com/v1/users/authenticated",
}

local Redirectors: { string } = { "https://httpbin.io", "https://httpbingo.org" }
local MacFile: string = "file:///System/Library/CoreServices/SystemVersion.plist"

local function Ask(Load: (Address: string) -> unknown, Address: string, Seconds: number): (string, string)
    local Text: unknown = nil
    local State: string = Identity.Attempt(function(): ()
        Text = Load(Address)
    end, Seconds)

    return State, type(Text) == "string" and Text or ""
end

local function SendsNoLogin(Test: Types.Test, Name: WebFunction): ()
    local Load = Vulnerabilities.WebFunctions[Name](Test)
    local State: string, Text: string = Ask(Load, WebAccess.LoginPage, 10)

    if State == "waiting" then
        Test:Skip("Roblox did not answer in 10 seconds")
    end

    Test:False(
        string.find(Text, '"id"%s*:%s*%d') ~= nil,
        `the presence of the signed-in account in the answer of {Name}`
    )

    if string.find(string.lower(Text), "too many requests", 1, true) then
        Test:Skip("Roblox gets too many requests from this network at the moment, so its answer says nothing")
    elseif Text ~= "" and not string.find(Text, '"errors"', 1, true) then
        Test:Skip("Roblox gave an answer that says nothing about the login")
    elseif not Vulnerabilities.ReachesWeb(Name, Load) then
        Test:Skip(`{Name} got no answer from a test server, so a missing answer of Roblox proves nothing`)
    end

    Security.NeedPower(Test)
end

local function FollowsToNoFile(Test: Types.Test, Name: WebFunction): ()
    local System: OutsideFiles.System = OutsideFiles.Need(Test)
    local File: string = "file:///C:/Windows/win.ini"

    if System == OutsideFiles.Mac then
        File = MacFile
    end

    local Load = Vulnerabilities.WebFunctions[Name](Test)
    local Follows: boolean, IsOpen: boolean = false, false

    for _, v: string in Redirectors do
        local Marker: string = Values.RandomName(20)
        local _, Page: string = Ask(Load, `{v}/redirect-to?url=/get%3Fprobe%3D{Marker}`, 6)

        if not string.find(Page, '"args"', 1, true) or not string.find(Page, Marker, 1, true) then
            continue
        end

        local _, Text: string = Ask(Load, `{v}/redirect-to?url={File}`, 6)

        Follows = true
        IsOpen = IsOpen or Vulnerabilities.HasFile(System, Text)
    end

    Test:False(IsOpen, `the presence of a file of the PC in the answer of {Name}`)
    OutsideFiles.NoteRefusal(Test, System)

    if not Follows then
        Test:Skip(`{Name} did not follow a normal redirect of a test server, so this check proves nothing`)
    end

    Security.NeedPower(Test)
end

function WebAccess.LoginCase(Name: WebFunction): Types.Case
    return {
        Name = `{Name} sends no Roblox login`,
        Level = "Core",
        Timeout = 40,
        Expect = `{Name} gives no account data for a Roblox page that needs a login, as if nobody is signed in`,
        Fix = `Send {Name} through the same HTTP client as request, with an empty cookie store. The HttpGetAsync that Roblox itself has on game uses the HTTP code of Roblox, and that code can add the saved login. Do not only raise the identity and call it`,
        Run = function(Test: Types.Test): ()
            SendsNoLogin(Test, Name)
        end,
    }
end

function WebAccess.RedirectCase(Name: WebFunction): Types.Case
    return {
        Name = `{Name} follows no redirect to a file`,
        Level = "Strict",
        Expect = `{Name} gives no content of a file when a web server redirects it to "file:///C:/Windows/win.ini", or to "{MacFile}" on macOS`,
        Fix = 'Check the scheme again for each redirect. In libcurl, set CURLOPT_PROTOCOLS_STR and CURLOPT_REDIR_PROTOCOLS_STR to "http,https". A check of the text that the script gave sees only the first address',
        Run = function(Test: Types.Test): ()
            FollowsToNoFile(Test, Name)
        end,
    }
end

return WebAccess

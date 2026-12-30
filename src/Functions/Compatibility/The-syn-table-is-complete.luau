local Compatibility = require("@finalUNC/Support/Client/Compatibility")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Types = require("@finalUNC/Types")

local Functions: { { string } } = {
    { "syn.request", "request", "http_request", "http.request" },
    { "syn.set_thread_identity", table.unpack(Compatibility.SetIdentity) },
    { "syn.get_thread_identity", table.unpack(Compatibility.GetIdentity) },
    { "syn.queue_on_teleport", "queueonteleport", "queue_on_teleport", "queueteleport" },
}

local Libraries: { { string } } = {
    { "syn.crypt.encrypt", "crypt.encrypt" },
    { "syn.crypt.decrypt", "crypt.decrypt" },
    { "syn.crypt.hash", "crypt.hash" },
    { "syn.crypt.random", "crypt.random" },
    { "syn.crypt.base64.encode", "crypt.base64.encode", "base64encode", "base64_encode" },
    { "syn.crypt.base64.decode", "crypt.base64.decode", "base64decode", "base64_decode" },
    { "syn.websocket.connect", "WebSocket.connect" },
}

local function NeedTable(Test: Types.Test): ExecutorTypes.Table
    if type(Test:Has("syn")) ~= "table" then
        Test:Skip("this executor has no syn table. That is correct too, because scripts then use the normal names")
    end

    return Test:Has("syn")
end

local function FindMissing(Test: Types.Test, Rows: { { string } }): string
    local Missing: { string } = {}

    for _, Names: { string } in Rows do
        local HasFunction: boolean = false

        for Position: number = 2, #Names do
            HasFunction = HasFunction or type(Test:Has(Names[Position])) == "function"
        end

        if HasFunction and type(Test:Has(Names[1])) ~= "function" then
            table.insert(Missing, Names[1])
        end
    end

    return table.concat(Missing, ", ")
end

local function NeedProtect(Test: Types.Test): ExecutorTypes.Function
    NeedTable(Test)

    local Protect = Test:Has("syn.protect_gui")

    if type(Protect) ~= "function" then
        Test:Skip("syn.protect_gui is not there, and another check of this entry reports that")
    end

    return Protect
end

local Definition: Types.Definition = {
    Name = "The syn table is complete",
    Category = "Compatibility",
    Tier = "Optional",
    Virtual = true,
    Lane = "Solo",
    Timeout = 90,
    Purpose = "Makes sure that a syn table has all parts that scripts for Synapse X use, if the executor has such a table",
    Signature = "syn: {request, protect_gui, crypt, websocket, ...}",
    Cases = {
        {
            Name = "syn has the functions that hubs call",
            Level = "Core",
            Expect = "syn has protect_gui and unprotect_gui, and a syn name for each function that the executor has under another name",
            Fix = "Put your existing functions in syn under the names of Synapse X, or remove the table. A script that finds syn uses it and does not look for the normal name again",
            Run = function(Test: Types.Test)
                NeedTable(Test)

                local Missing: string = FindMissing(Test, Functions)

                for _, v: string in { "syn.protect_gui", "syn.unprotect_gui" } do
                    if type(Test:Has(v)) ~= "function" then
                        Missing = Missing == "" and v or `{Missing}, {v}`
                    end
                end

                Test:Equal(Missing, "", "the functions that are missing in syn")
            end,
        },
        {
            Name = "a protected window still works",
            Level = "Core",
            Expect = "syn.protect_gui returns nothing, and the ScreenGui keeps its children and can go into CoreGui after it",
            Fix = "Mark the ScreenGui and return no value. Scripts call syn.protect_gui before they set Parent, and some use its result as the Parent, so a result of true raises an error there",
            Run = function(Test: Types.Test)
                local Protect, Window = NeedProtect(Test), Test:Make("ScreenGui")
                local Frame = Test:Make("Frame", {
                    Parent = Window,
                })

                Test:Equal(Test:Runs("syn.protect_gui", Protect, Window), nil, "the return value of syn.protect_gui")
                Test:Runs("the change of Parent", function()
                    Window.Parent = game:GetService("CoreGui")
                end)
                Test:Type(Window.Parent, "Instance", "the parent of the window")
                Test:True(Frame.Parent == Window, "the frame is still in the window")
            end,
        },
        {
            Name = "a window works after unprotect_gui",
            Level = "Strict",
            Expect = "syn.unprotect_gui accepts a protected ScreenGui, and the ScreenGui can get a new Parent after it",
            Fix = "Remove only the mark that syn.protect_gui made. Do not destroy the ScreenGui and do not lock its Parent",
            Run = function(Test: Types.Test)
                local Protect, Window = NeedProtect(Test), Test:Make("ScreenGui")
                local Folder = Test:Make("Folder")

                Test:Need("syn.unprotect_gui")

                if not pcall(Protect, Window) then
                    Test:Skip("syn.protect_gui raises an error, and another check of this entry reports that")
                end

                Test:Runs("syn.unprotect_gui", Test:Has("syn.unprotect_gui"), Window)
                Test:Runs("the change of Parent", function()
                    Window.Parent = Folder
                end)
                Test:True(Window.Parent == Folder, "the window is in the new Parent")
            end,
        },
        {
            Name = "syn has its crypt and websocket libraries",
            Level = "Strict",
            Expect = "syn.crypt and syn.websocket have a function for each part of crypt and WebSocket that the executor has",
            Fix = "Point syn.crypt and syn.websocket to your existing functions. Scripts read syn.crypt.hash without a check for syn.crypt, so a missing table stops them with an error",
            Run = function(Test: Types.Test)
                NeedTable(Test)
                Test:Equal(FindMissing(Test, Libraries), "", "the functions that are missing in the libraries of syn")
            end,
        },
        {
            Name = "syn.request works like request",
            Level = "Strict",
            Expect = "syn.request sends the request and returns StatusCode and Body, as request does",
            Fix = "Register the same closure as syn.request and as request. Do not keep an older version for the syn table",
            Run = function(Test: Types.Test)
                NeedTable(Test)
                Compatibility.CompareWithMain(Test, "web requests", "syn.request")
            end,
        },
        {
            Name = "the syn identity functions use the same identity",
            Level = "Strict",
            Expect = "syn.set_thread_identity changes the number that getthreadidentity returns, and syn.get_thread_identity returns that number",
            Fix = "Register the closures of setthreadidentity and getthreadidentity in syn. Two stores for one identity give scripts wrong rights",
            Run = function(Test: Types.Test)
                NeedTable(Test)

                if not Test:Has("syn.set_thread_identity") or not Test:Has("syn.get_thread_identity") then
                    Test:Skip("syn has no identity functions, and another check of this entry reports that")
                end

                Compatibility.CompareWithMain(Test, "setting the identity", "syn.set_thread_identity")
                Compatibility.CompareWithMain(Test, "reading the identity", "syn.get_thread_identity")
            end,
        },
        {
            Name = "syn.crypto is the same library as syn.crypt",
            Level = "Strict",
            Expect = "syn.crypto does not exist, or it has the functions of syn.crypt",
            Fix = "Set syn.crypto = syn.crypt. Synapse X documents it as a second name and not as a library of its own",
            Run = function(Test: Types.Test)
                local Table = NeedTable(Test)

                if Table.crypto == nil then
                    Test:Skip("this executor has no syn.crypto")
                end

                for Key: unknown, Value: unknown in next, Test:Type(Table.crypt, "table", "syn.crypt") do
                    Test:Equal(Table.crypto[Key], Value, `syn.crypto.{tostring(Key)}`)
                end
            end,
        },
        {
            Name = "a version 3 has the hook library in syn",
            Level = "Strict",
            Expect = "syn.oth.hook and syn.oth.unhook exist if the version from identifyexecutor starts with v3",
            Fix = "Add syn.oth with hook and unhook, or start the version text with something else than v3. Scripts take syn with a version v3 for Synapse V3 and use syn.oth without a check",
            Run = function(Test: Types.Test)
                NeedTable(Test)

                local _, Version: unknown = Test:Runs("identifyexecutor", Test:Need("identifyexecutor"))

                if type(Version) ~= "string" or not string.find(string.lower(Version), "^v3") then
                    Test:Skip("the version of this executor does not start with v3")
                end

                Test:Type(Test:Has("syn.oth.hook"), "function", "syn.oth.hook")
                Test:Type(Test:Has("syn.oth.unhook"), "function", "syn.oth.unhook")
            end,
        },
    },
}

return Definition

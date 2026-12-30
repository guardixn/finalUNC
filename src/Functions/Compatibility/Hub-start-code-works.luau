local Compatibility = require("@finalUNC/Support/Client/Compatibility")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

local Popular: { string } = {
    "getgenv",
    "writefile",
    "readfile",
    "makefolder",
    "isfolder",
    "isfile",
    "listfiles",
    "appendfile",
    "cloneref",
    "gethui",
    "setclipboard",
    "identifyexecutor",
    "request",
    "http_request",
    "checkcaller",
    "islclosure",
    "getgc",
    "getnilinstances",
    "decompile",
    "getcustomasset",
    "hookfunction",
    "newcclosure",
    "Drawing",
    "loadstring",
}

local FindNames: string = [[
local Lost = {}

for _, Name in ... do
    if getfenv()[Name] == nil then
        table.insert(Lost, Name)
    end
end

return Lost
]]

local OpenWindow: string = [[
local Name = ...
local cloneref = cloneref or function(Object) return Object end
local Players = cloneref(game:GetService("Players"))
local Holder = gethui and gethui() or cloneref(game:GetService("CoreGui"))
local Window, Frame = Instance.new("ScreenGui"), Instance.new("Frame")

Window.Name, Window.ResetOnSpawn = Name, false
Frame.Size, Frame.Parent = UDim2.fromOffset(200, 100), Window
Window.Parent = Holder

return Window, Frame, Players.LocalPlayer
]]

local SaveSettings: string = [[
local Folder, File, Settings = ...

if not isfolder(Folder) then
    makefolder(Folder)
end

writefile(File, game:GetService("HttpService"):JSONEncode(Settings))
]]

local LoadSettings: string = [[
local File = ...

return isfile(File) and game:GetService("HttpService"):JSONDecode(readfile(File)) or nil
]]

local Announce: string = [[
local Key, Value = ...

shared[Key] = function()
    return Value
end
_G[Key] = shared[Key]
]]

local FindRunning: string = [[
local Key = ...

return shared[Key], _G[Key]
]]

local function WorksDirectly(Test: Types.Test, What: string, Action: () -> boolean): ()
    local Success: boolean, Result: unknown = pcall(Action)

    if not Success or not Result then
        Test:Skip(`{What} does not work in a plain call either, and its own entry reports that`)
    end
end

local function NeedFiles(Test: Types.Test): string
    local Write, Read, Path: string = Test:Need("writefile"), Test:Need("readfile"), Test:Path(".txt")

    WorksDirectly(Test, "writing and reading a file", function(): boolean
        Write(Path, Path)

        return Read(Path) == Path
    end)

    return Path
end

local Definition: Types.Definition = {
    Name = "Hub start code works",
    Category = "Compatibility",
    Tier = "Extended",
    Virtual = true,
    Timeout = 20,
    Purpose = "Runs the first lines of a typical script hub, which loads a library, opens a window and reads its settings",
    Signature = "loadstring(game:HttpGet(Url))()",
    Cases = {
        {
            Name = "game is the parent of workspace",
            Level = "Core",
            Expect = "workspace.Parent is equal to game, and both are the Instance that game:GetService uses",
            Fix = "Give scripts the real DataModel as the global game. If you must wrap it, for example to add HttpGet, add the method in __index and __namecall of the Instance metatable instead",
            Run = function(Test: Types.Test)
                Test:Type(game, "Instance", "game")
                Test:True(workspace.Parent == game, "workspace.Parent is equal to game")
                Test:True(game:GetService("Workspace") == workspace, "the service Workspace is equal to workspace")
            end,
        },
        {
            Name = "a loaded library finds the executor functions",
            Level = "Core",
            Expect = "a script that a loaded script loads with loadstring finds each executor function as a plain global",
            Fix = "Let loadstring give the new closure the globals of the calling thread (L->gt). Do not start it with the globals of the game, and do not register functions only in the environment of the first chunk",
            Run = function(Test: Types.Test)
                local Names: { string } = {}

                for _, v: string in Popular do
                    if Test:Has(v) ~= nil then
                        table.insert(Names, v)
                    end
                end

                local Lost = Compatibility.RunLibrary(Test, "the loaded library", FindNames, Names)

                Test:Type(Lost, "table", "the result of the loaded library")
                Test:Equal(table.concat(Lost, ", "), "", "the functions that the loaded library does not find")
            end,
        },
        {
            Name = "a loaded library opens its window",
            Level = "Core",
            Expect = "the usual code for a window runs in a loaded library, and the ScreenGui with its Frame has a parent after it",
            Fix = "Run each loaded chunk with the identity of the script that loads it. The window code reads CoreGui or gethui, and both need the rights of the executor",
            Run = function(Test: Types.Test)
                WorksDirectly(Test, "the container for hidden windows", function(): boolean
                    local Window, GetHui: (() -> Instance)? = Test:Make("ScreenGui"), Test:Has("gethui")

                    if GetHui then
                        Window.Parent = GetHui()
                    else
                        Window.Parent = game:GetService("CoreGui")
                    end

                    return Values.TypeOf(Window.Parent) == "Instance"
                end)

                local Name: string = Values.RandomName()
                local Window, Frame, Player = Compatibility.RunLibrary(Test, "the window code", OpenWindow, Name)

                Test:Type(Window, "Instance", "the window")
                Test:Defer(function()
                    Window:Destroy()
                end)
                Test:Equal(Window.Name, Name, "the name of the window")
                Test:Type(Window.Parent, "Instance", "the parent of the window")
                Test:True(Frame.Parent == Window, "the frame is in the window")
                Test:True(Player == game:GetService("Players").LocalPlayer, "the library found the local player")
            end,
        },
        {
            Name = "settings are there at the next start",
            Level = "Core",
            Expect = "one loaded script saves a table as JSON in its own folder, and the next one reads the same table from it",
            Fix = "Write the file before writefile returns, and give each script the same workspace folder. A folder for each script or a write that ends later loses the settings of the user",
            Run = function(Test: Types.Test)
                Test:Need("isfile")
                Test:Need("isfolder")
                Test:Need("makefolder")
                NeedFiles(Test)

                local Folder: string = Test:Path()
                local File: string = `{Folder}/{Folder}-settings.json`
                local Settings: { [string]: unknown } = {
                    Theme = Test:Random(),
                    Speed = 16.5,
                    Enabled = false,
                    Keys = { "Q", "E" },
                }

                Test:Defer(function()
                    Test.Clear(File)
                end)
                Compatibility.RunLibrary(Test, "the code that saves the settings", SaveSettings, Folder, File, Settings)

                local Loaded = Compatibility.RunLibrary(Test, "the code that loads the settings", LoadSettings, File)

                Test:Same(Loaded, Settings, "the settings that the second script loaded")
            end,
        },
        {
            Name = "two scripts meet in shared and _G",
            Level = "Strict",
            Expect = "a function that one loaded script puts in shared and in _G is there for the next loaded script",
            Fix = "Make one _G table and one shared table for all scripts of the executor, and keep them until the game closes. A new table for each script hides a running hub from its second start",
            Run = function(Test: Types.Test)
                local Key: string, Value: string = Values.RandomName(), Values.RandomName()

                Test:Defer(function()
                    shared[Key], _G[Key] = nil, nil
                end)
                Compatibility.RunLibrary(Test, "the first script", Announce, Key, Value)

                local First, Second = Compatibility.RunLibrary(Test, "the second script", FindRunning, Key)

                Test:Type(First, "function", "the value in shared")
                Test:Type(Second, "function", "the value in _G")
                Test:Equal(First(), Value, "the result of the function in shared")
                Test:Equal(Second(), Value, "the result of the function in _G")
            end,
        },
        {
            Name = "a new thread can start with an executor function",
            Level = "Strict",
            Expect = "coroutine.wrap(readfile) and task.spawn(writefile) work without a Luau function around them",
            Fix = "Read the arguments and the globals from the lua_State that calls you, and do not need a Luau function below you on the call stack. Hubs pass executor functions directly to pcall, task.spawn and coroutine.wrap",
            Run = function(Test: Types.Test)
                local Path: string, Text: string = NeedFiles(Test), Test:Random()
                local Read = Test:Need("readfile")

                task.spawn(Test:Need("writefile"), Path, Text)
                Test:Until(function()
                    return Read(Path) == Text
                end)

                local Result = Test:Runs("coroutine.wrap(readfile)", coroutine.wrap(Read), Path)

                Test:Equal(Result, Text, "the text that task.spawn(writefile) wrote")
            end,
        },
    },
}

return Definition

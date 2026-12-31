local Compile = require("@finalUNC/Support/Closures/Compile")
local EchoServers = require("@finalUNC/Support/Network/EchoServers")
local Env = require("@finalUNC/Shared/Env")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Identity = require("@finalUNC/Support/Instances/Identity")
local Safe = require("@finalUNC/Shared/Safe")
local Security = require("@finalUNC/Support/Security/Security")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

local Compatibility = {}

export type Rights = {
    Identity: number?,
    IsRoblox: boolean,
}

type Feature = {
    Names: { string },
    Needs: ("getthreadidentity" | "setthreadidentity" | "getclipboard" | "writefile")?,
    Works: (Test: Types.Test, Action: ExecutorTypes.Function) -> boolean,
}

Compatibility.GetIdentity = { "getthreadidentity", "getidentity", "getthreadcontext", "get_thread_identity" }
Compatibility.SetIdentity =
    { "setthreadidentity", "setidentity", "setthreadcontext", "set_thread_identity", "syn_context_set" }

local function ReadsBack(Set: ExecutorTypes.Function, Get: ExecutorTypes.Function): boolean
    local Old: number?, Works: boolean = Identity.Read(), false

    task.spawn(pcall, function()
        Set(8)

        local High, HasRights: boolean = Get(), Identity.HasRights()

        Set(2)
        Works = High == 8 and HasRights == Identity.CanGetRights() and Get() == 2 and not Identity.HasRights()
    end)

    if Old and Identity.Read() ~= Old then
        Identity.Write(Old)
    end

    return Works
end

local Captured: { string } = { "a table that the sample captured" }

local function Sample(): (string, { string })
    return "a sample text", Captured
end

local function IsListed(List: any, Value: unknown): boolean
    return type(List) == "table" and Values.Has(List, Value)
end

local Features: { [string]: Feature } = {
    ["web requests"] = {
        Names = { "request", "http_request", "http.request", "httprequest", "fluxus.request" },
        Works = function(Test: Types.Test, Action: ExecutorTypes.Function): boolean
            local Marker: string = Test:Random()

            for _, v: string in EchoServers.Hosts do
                local Success: boolean, Reply: ExecutorTypes.Response = pcall(Action, {
                    Url = `{v}/get?probe={Marker}`,
                    Method = "GET",
                })

                if Success and Reply.StatusCode == 200 and string.find(Reply.Body, Marker, 1, true) then
                    return true
                end
            end

            return false
        end,
    },
    ["reading the identity"] = {
        Names = Compatibility.GetIdentity,
        Needs = "setthreadidentity",
        Works = function(_: Types.Test, Action: ExecutorTypes.Function): boolean
            return ReadsBack((Env.Find("setthreadidentity")), Action)
        end,
    },
    ["setting the identity"] = {
        Names = Compatibility.SetIdentity,
        Needs = "getthreadidentity",
        Works = function(_: Types.Test, Action: ExecutorTypes.Function): boolean
            return ReadsBack(Action, (Env.Find("getthreadidentity")))
        end,
    },
    ["the hidden interface"] = {
        Names = { "gethui", "get_hidden_gui", "get_hui" },
        Works = function(Test: Types.Test, Action: ExecutorTypes.Function): boolean
            local Container, Screen = Action(), Test:Make("ScreenGui")

            Screen.Parent = Container

            return Values.TypeOf(Container) == "Instance" and Screen.Parent == Container
        end,
    },
    ["the clipboard"] = {
        Names = { "setclipboard", "toclipboard", "set_clipboard", "Clipboard.set" },
        Needs = "getclipboard",
        Works = function(Test: Types.Test, Action: ExecutorTypes.Function): boolean
            local Get, Text: string = Test:Need("getclipboard"), Values.RandomName(20)

            Action(Text)

            return Test:Until(function()
                return Get() == Text
            end, 2)
        end,
    },
    ["the garbage collector list"] = {
        Names = { "getgc", "get_gc_objects" },
        Works = function(_: Types.Test, Action: ExecutorTypes.Function): boolean
            return IsListed(Action(), Sample)
        end,
    },
    ["the constants of a function"] = {
        Names = { "debug.getconstants", "getconstants", "getconsts" },
        Works = function(_: Types.Test, Action: ExecutorTypes.Function): boolean
            return IsListed(Action(Sample), "a sample text")
        end,
    },
    ["the upvalues of a function"] = {
        Names = { "debug.getupvalues", "getupvalues", "getupvals" },
        Works = function(_: Types.Test, Action: ExecutorTypes.Function): boolean
            return IsListed(Action(Sample), Captured)
        end,
    },
    ["the check for a Luau function"] = {
        Names = { "islclosure", "is_l_closure", "is_lclosure" },
        Works = function(_: Types.Test, Action: ExecutorTypes.Function): boolean
            return Action(Sample) == true and Action(print) == false
        end,
    },
    ["the connections of a signal"] = {
        Names = { "getconnections", "get_signal_cons", "get_connections" },
        Works = function(Test: Types.Test, Action: ExecutorTypes.Function): boolean
            local Event = Test:Make("BindableEvent")

            Event.Event:Connect(function(): () end)

            return #Action(Event.Event) == 1
        end,
    },
    ["custom assets"] = {
        Names = { "getcustomasset", "getsynasset" },
        Needs = "writefile",
        Works = function(Test: Types.Test, Action: ExecutorTypes.Function): boolean
            local Path: string = Test:Path(".txt")

            Env.Find("writefile")(Path, Path)

            return string.find(Action(Path), "^rbx%a+://.") ~= nil
        end,
    },
    ["a second reference to an Instance"] = {
        Names = { "cloneref", "clonereference" },
        Works = function(Test: Types.Test, Action: ExecutorTypes.Function): boolean
            local Object = Test:Make("Folder", {
                Name = Test:Random(),
            })

            local Clone: any, Known: { [unknown]: boolean } =
                Action(Object), {
                    [Object] = true,
                }

            return Values.TypeOf(Clone) == "Instance" and Clone.Name == Object.Name and not Known[Clone]
        end,
    },
    ["a copy of a function"] = {
        Names = { "clonefunction", "copyfunction", "clonefunc" },
        Works = function(_: Types.Test, Action: ExecutorTypes.Function): boolean
            local Copy = Action(Sample)

            return Copy ~= Sample and Copy() == "a sample text"
        end,
    },
    ["hooking a function"] = {
        Names = { "hookfunction", "hookfunc", "replaceclosure", "detour_function" },
        Works = function(Test: Types.Test, Action: ExecutorTypes.Function): boolean
            local First: string, Second: string = Test:Random(), Test:Random()
            local Functions: { [string]: () -> string } = {
                Target = function(): string
                    return First
                end,
            }

            local Original = Action(Functions.Target, function(): string
                return Second
            end)

            return Functions.Target() == Second and Original() == First
        end,
    },
    ["the check for an executor function"] = {
        Names = { "isexecutorclosure", "checkclosure", "isourclosure", "is_synapse_function" },
        Works = function(_: Types.Test, Action: ExecutorTypes.Function): boolean
            return Action(Sample) == true and Action(game.GetService) == false
        end,
    },
    ["reading a hidden property"] = {
        Names = { "gethiddenproperty", "get_hidden_property", "get_hidden_prop" },
        Works = function(Test: Types.Test, Action: ExecutorTypes.Function): boolean
            local Fire = Test:Make("Fire", {
                Size = Values.RandomNumber(6, 20),
            })

            return (Action(Fire, "size_xml")) == Fire.Size
        end,
    },
    ["writing a hidden property"] = {
        Names = { "sethiddenproperty", "set_hidden_property", "set_hidden_prop" },
        Works = function(Test: Types.Test, Action: ExecutorTypes.Function): boolean
            local Fire, Size: number = Test:Make("Fire"), Values.RandomNumber(6, 20)

            Action(Fire, "size_xml", Size)

            return Fire.Size == Size
        end,
    },
    ["Instances without a parent"] = {
        Names = { "getnilinstances", "get_nil_instances" },
        Works = function(Test: Types.Test, Action: ExecutorTypes.Function): boolean
            local Object = Test:Make("Folder", {
                Name = Test:Random(),
            })

            for _, v: Instance in Action() do
                if v.Name == Object.Name then
                    return true
                end
            end

            return false
        end,
    },
}

local function Passes(Test: Types.Test, Feature: Feature, Action: ExecutorTypes.Function): boolean
    local Success: boolean, Result: unknown = Safe.Within(20, function(): boolean
        return Feature.Works(Test, Action)
    end)

    return Success and Result == true
end

local function KeepClipboard(Test: Types.Test, Set: ExecutorTypes.Function): ()
    local Success: boolean, Text: any = Safe.Call(Test:Need("getclipboard"))

    if not Success or type(Text) ~= "string" or Text == "" then
        Test:Skip("the clipboard has no text that finalUNC can put back. Copy any text and run again")
    end

    Test:Defer(function(): ()
        Set(Text)
    end)
end

local function FindNames(Test: Types.Test, Names: { string }): { string }
    local Found: { string } = {}

    for _, v: string in Names do
        if Test:Has(v) ~= nil then
            table.insert(Found, v)
        end
    end

    return Found
end

local function FindOthers(Test: Types.Test, Names: { string }): { string }
    local Others: { string } = {}

    for Position: number = 2, #Names do
        if not rawequal(Test:Has(Names[Position]), Test:Has(Names[1])) then
            table.insert(Others, Names[Position])
        end
    end

    return Others
end

local function NeedFirst(Test: Types.Test, What: string, First: string): ()
    local Feature: Feature = Features[What]

    if Feature.Needs then
        Test:Need(Feature.Needs)
    end

    if What == "the clipboard" then
        KeepClipboard(Test, Test:Has(First))
    end

    if not Passes(Test, Feature, Test:Has(First)) then
        Test:Skip(`{First} does not work at this moment, so this check cannot compare the other names with it`)
    end
end

function Compatibility.CompareNames(Test: Types.Test, What: string, Names: { string }?): ()
    Security.NeedPower(Test)

    local Feature: Feature, Broken: { string } = Features[What], {}
    local Found: { string } = FindNames(Test, Names or Feature.Names)
    local First: string, Others: { string } = Found[1], FindOthers(Test, Found)

    if #Found == 0 then
        Test:Skip(`this executor has no function for {What}`)
    elseif #Found == 1 then
        Test:Skip(`this executor has only {First}, so there is no second name to compare`)
    end

    if #Others > 0 then
        NeedFirst(Test, What, First)
    end

    for _, v: string in Others do
        if not Passes(Test, Feature, Test:Has(v)) then
            table.insert(Broken, v)
        end
    end

    if #Broken > 0 and not Passes(Test, Feature, Test:Has(First)) then
        Test:Skip(`{First} stopped working during this check`)
    end

    Test:Equal(table.concat(Broken, ", "), "", `the names that do not work like {First}`)
end

function Compatibility.CompareWithMain(Test: Types.Test, What: string, Name: string): ()
    local Main: string = FindNames(Test, Features[What].Names)[1]
        or Test:Skip(`this executor has only {Name}, so there is no second name to compare`)

    Compatibility.CompareNames(Test, What, { Main, Name })
end

function Compatibility.RunLibrary(Test: Types.Test, What: string, Source: string, ...: unknown): ...any
    local Loader = Compile.Need(Test, "return loadstring and function(...) return loadstring(...) end")
    local Success: boolean, Load: any = Safe.Call(Loader)

    if not Success or type(Load) ~= "function" then
        Test:Skip("loadstring does not run source code with the globals of the script, and its own entry reports that")
    end

    local Library: ExecutorTypes.Function = Test:Type(
        Test:Runs("a call of loadstring in a loaded script", Load, Source),
        "function",
        "the library that a loaded script loads"
    )

    return Test:Runs(What, Library, ...)
end

function Compatibility.Rights(): Rights
    return {
        Identity = Identity.Read(),
        IsRoblox = Identity.HasRights(),
    }
end

return Compatibility

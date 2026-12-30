local Env = require("@finalUNC/Shared/Env")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Types = require("@finalUNC/Types")

type Function = ExecutorTypes.Function
type Filter = ExecutorTypes.Filter

type Name =
    "AllFilter.new"
    | "AnyFilter.new"
    | "ArgCountFilter.new"
    | "ArgumentFilter.new"
    | "NamecallFilter.new"
    | "TypeFilter.new"

type Sample = {
    Settings: { any },
    Matching: { any },
    Other: { any },
}

local Filters = {}

local Working: { [string]: boolean } = {}

local Samples: { [string]: Sample } = {
    ["ArgumentFilter.new"] = {
        Settings = { 1, "a" },
        Matching = { "a" },
        Other = { "b" },
    },
    ["ArgCountFilter.new"] = {
        Settings = { 1 },
        Matching = { "a" },
        Other = { "a", "b" },
    },
    ["TypeFilter.new"] = {
        Settings = { 1, "string" },
        Matching = { "a" },
        Other = { 5 },
    },
}

local function Answer(Label: string): Function
    return function(...: any): ...any
        return Label, ...
    end
end

local function RouteSample(Name: string, Sample: Sample): boolean
    local Filter: any = Env.Find(Name)(table.unpack(Sample.Settings))
    local Route: any = Env.Find("getfilter")(Filter, Answer("original"), Answer("hook"))

    return Route(table.unpack(Sample.Matching)) == "hook" and Route(table.unpack(Sample.Other)) == "original"
end

local function IsWorking(Name: string): boolean
    if Working[Name] == nil then
        local Success: boolean, Result: any = pcall(RouteSample, Name, Samples[Name])

        Working[Name] = Success and Result
    end

    return Working[Name]
end

local function CanRoute(): boolean
    for Name: string in Samples do
        if IsWorking(Name) then
            return true
        end
    end

    return false
end

function Filters.Make(Test: Types.Test, Name: Name, ...: any): Filter
    local New: Function = Test:Need(Name)
    local Success: boolean, Filter: any = pcall(New, ...)
    local HasSample: boolean = Samples[Name] ~= nil and Test:Find("getfilter") ~= nil
    local CanProve: boolean = HasSample and Test.Definition.Name ~= "getfilter"

    if not Success or CanProve and not IsWorking(Name) then
        Test:Skip(`this check also needs {Name} and getfilter to work together`)
    end

    return Filter
end

function Filters.Route(Test: Types.Test, Filter: Filter): Function
    local Join = Test:Need("getfilter")

    if not CanRoute() then
        Test:Skip("this check also needs a getfilter that works")
    end

    local Route = Test:Runs("getfilter with this filter", Join, Filter, Answer("original"), Answer("hook"))

    return Test:Type(Route, "function", "the return value of getfilter")
end

function Filters.Goes(Test: Types.Test, Route: Function, Want: string, What: string, ...: any): ()
    Test:Equal((Test:Runs(`a call with {What}`, Route, ...)), Want, `the function that runs for {What}`)
end

function Filters.RouteMethods(Test: Types.Test, Filter: Filter): any
    local Object: any = newproxy(true)

    getmetatable(Object).__namecall = Filters.Route(Test, Filter)

    return Object
end

function Filters.NeverMatches(Test: Types.Test, What: string, ...: any): ()
    local Success: boolean, Filter: any = pcall(Test.Target, ...)

    if not Success then
        Test:Rejects(What, Test.Target, ...)
        return
    end

    Filters.Goes(Test, Filters.Route(Test, Filter), "original", What, "value")
end

return Filters

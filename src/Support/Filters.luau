local Env: {[string]: any} = Import("Core/Env")

local Filters: {[string]: any} = {}

type Sample = {
    Settings: {any},
    Matching: {any},
    Other: {any}
}

local Working: {[string]: boolean} = {}

local Samples: {[string]: Sample} = {
    ["ArgumentFilter.new"] = {
        Settings = {1, "a"},
        Matching = {"a"},
        Other = {"b"}
    },
    ["ArgCountFilter.new"] = {
        Settings = {1},
        Matching = {"a"},
        Other = {"a", "b"}
    },
    ["TypeFilter.new"] = {
        Settings = {1, "string"},
        Matching = {"a"},
        Other = {5}
    }
}

local function Answer(Label: string): (...any) -> ...any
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

function Filters.Make(Test: any, Name: string, ...: any): any
    local Success: boolean, Filter: any = pcall(Test:Need(Name), ...)
    local HasSample: boolean = Samples[Name] ~= nil and Test:Has("getfilter") ~= nil
    local CanProve: boolean = HasSample and Test.Definition.Name ~= "getfilter"

    if not Success or CanProve and not IsWorking(Name) then
        Test:Skip(`this check also needs {Name} and getfilter to work together`)
    end

    return Filter
end

function Filters.Route(Test: any, Filter: any): (...any) -> ...any
    local Join: any = Test:Need("getfilter")

    if not CanRoute() then
        Test:Skip("this check also needs a getfilter that works")
    end

    local Route: any = Test:Runs("getfilter with this filter", Join, Filter, Answer("original"), Answer("hook"))

    return Test:Type(Route, "function", "the return value of getfilter")
end

function Filters.Goes(Test: any, Route: (...any) -> ...any, Want: string, What: string, ...: any): ()
    Test:Equal((Test:Runs(`a call with {What}`, Route, ...)), Want, `the function that runs for {What}`)
end

function Filters.RouteMethods(Test: any, Filter: any): any
    local Object: any = newproxy(true)

    getmetatable(Object).__namecall = Filters.Route(Test, Filter)

    return Object
end

function Filters.NeverMatches(Test: any, What: string, ...: any): ()
    local Success: boolean, Filter: any = pcall(Test.Target, ...)

    if not Success then
        Test:Rejects(What, Test.Target, ...)
        return
    end

    Filters.Goes(Test, Filters.Route(Test, Filter), "original", What, "value")
end

return Filters
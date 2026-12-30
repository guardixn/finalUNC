local Compile = require("@finalUNC/Support/Closures/Compile")
local Security = require("@finalUNC/Support/Security/Security")
local Types = require("@finalUNC/Types")

type Place = {
    Name: string,
    Level: Types.Level,
    Fix: string,
    Wrap: (Test: Types.Test, Position: number, Call: Security.Call) -> Security.Call,
}

type Blocked = {
    Service: string,
    Method: string,
    Kind: Security.Kind,
    Call: Security.Call,
}

local Loaded: string = [[
return function(Service)
    return Service:PerformSubscriptionPurchase()
end, function(Service)
    return Service:GetAsync()
end, function(Service)
    return Service:OpenBrowserWindow()
end, function(Service)
    return Service:GetPlayerFromCharacter()
end
]]

local Methods: { Blocked } = {
    {
        Service = "MarketplaceService",
        Method = "PerformSubscriptionPurchase",
        Kind = "string",
        Call = function(Service: any): ()
            Service:PerformSubscriptionPurchase()
        end,
    },
    {
        Service = "HttpRbxApiService",
        Method = "GetAsync",
        Kind = "string",
        Call = function(Service: any): ()
            Service:GetAsync()
        end,
    },
    {
        Service = "BrowserService",
        Method = "OpenBrowserWindow",
        Kind = "string",
        Call = function(Service: any): ()
            Service:OpenBrowserWindow()
        end,
    },
}

local Harmless: Blocked = {
    Service = "Players",
    Method = "GetPlayerFromCharacter",
    Kind = "class",
    Call = function(Service: any): ()
        Service:GetPlayerFromCharacter()
    end,
}

local Places: { Place } = {
    {
        Name = "a new coroutine",
        Level = "Core",
        Fix = "Decide in the native function that all calls go through. Do not store a flag for each thread, because a coroutine that the script makes has no flag",
        Wrap = function(_: Types.Test, _: number, Call: Security.Call): Security.Call
            return function(Service: any): ()
                local Success: boolean, Problem: unknown = coroutine.resume(coroutine.create(Call), Service)

                if not Success then
                    error(Problem, 0)
                end
            end
        end,
    },
    {
        Name = "a function from loadstring",
        Level = "Core",
        Fix = "Apply the block to each function that the executor compiles, not only to the first chunk of a script. A chunk from loadstring has the same rights",
        Wrap = function(Test: Types.Test, Position: number): Security.Call
            return (select(Position, Compile.Need(Test, Loaded)()))
        end,
    },
    {
        Name = "a service from cloneref",
        Level = "Strict",
        Fix = "Compare the class of the instance, not its Luau reference. cloneref makes a new reference for the same instance, so a table of known references does not contain it",
        Wrap = function(Test: Types.Test, _: number, Call: Security.Call): Security.Call
            local Clone = Test:Need("cloneref")

            return function(Service: any): ()
                Call(Clone(Service))
            end
        end,
    },
}

local function ProbeFrom(Test: Types.Test, Place: Place, Position: number, Target: Blocked): (Security.Verdict, string?)
    return Security.Probe(Security.Root(Test), {
        Service = Target.Service,
        Method = Target.Method,
        Kind = Target.Kind,
        Call = Place.Wrap(Test, Position, Target.Call),
    })
end

local function CheckPlace(Test: Types.Test, Place: Place, Position: number): ()
    local Target: Blocked = Methods[Position]
    local Open: { string }, Unknown: { string } = Security.FindOpen(Test, { Target })

    if Unknown[1] then
        Test:Skip(Unknown[1])
    elseif Open[1] then
        Test:Skip("this method is not blocked in a normal call, and another check already reports that")
    elseif ProbeFrom(Test, Place, #Methods + 1, Harmless) ~= "reached" then
        Test:Skip(`a harmless call from {Place.Name} does not reach Roblox, so this check cannot compare`)
    end

    local Verdict: Security.Verdict, Reason: string? = ProbeFrom(Test, Place, Position, Target)

    if Verdict == "unknown" then
        Test:Skip(Reason or "the probe gave no answer")
    end

    Test:Equal(Verdict, "blocked", `{Target.Service}:{Target.Method} in {Place.Name}`)
end

local Cases: { Types.Case } = {}

for _, Place: Place in Places do
    for Position: number, v: Blocked in Methods do
        local Case: Types.Case = {
            Name = `{v.Service}:{v.Method} is blocked in {Place.Name}`,
            Level = Place.Level,
            Expect = `a block of {v.Service}:{v.Method} also works for a call from {Place.Name}`,
            Fix = Place.Fix,
            Run = function(Test: Types.Test): ()
                CheckPlace(Test, Place, Position)
            end,
        }

        table.insert(Cases, Case)
    end
end

local Definition: Types.Definition = {
    Name = "Blocks work everywhere",
    Category = "Security",
    Tier = "Security",
    Virtual = true,
    Lane = "Solo",
    Timeout = 15,
    Purpose = "Makes sure that a block works for each normal way to run a call",
    Signature = "the same refusal in a coroutine, in a loaded function and for a cloned reference",
    Cases = Cases,
}

return Definition

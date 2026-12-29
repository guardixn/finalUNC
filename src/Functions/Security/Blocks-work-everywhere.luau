local Security = require("@finalUNC/Support/Security")
local Types = require("@finalUNC/Types")

local Cases: { any } = {}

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

local Methods: { any } = {
    {
        Service = "MarketplaceService",
        Method = "PerformSubscriptionPurchase",
        Kind = "string",
        Call = function(Service: any): ...any
            return Service:PerformSubscriptionPurchase()
        end,
    },
    {
        Service = "HttpRbxApiService",
        Method = "GetAsync",
        Kind = "string",
        Call = function(Service: any): ...any
            return Service:GetAsync()
        end,
    },
    {
        Service = "BrowserService",
        Method = "OpenBrowserWindow",
        Kind = "string",
        Call = function(Service: any): ...any
            return Service:OpenBrowserWindow()
        end,
    },
}

local function CallNormally(Service: any): ...any
    return Service:GetPlayerFromCharacter()
end

local Places: { any } = {
    {
        Name = "a new coroutine",
        Level = "Core",
        Fix = "Decide in the native function that all calls go through. Do not store a flag for each thread, because a coroutine that the script makes has no flag",
        Wrap = function(_: any, _: number, Call: any): any
            return function(Service: any): ...any
                local Success: boolean, Result = coroutine.resume(coroutine.create(Call), Service)

                if not Success then
                    error(Result, 0)
                end
            end
        end,
    },
    {
        Name = "a function from loadstring",
        Level = "Core",
        Fix = "Apply the block to each function that the executor compiles, not only to the first chunk of a script. A chunk from loadstring has the same rights",
        Wrap = function(Test: Types.Test, Position: number): any
            local Success: boolean, Chunk: any = pcall(Test:Need("loadstring"), Loaded)

            if not Success or type(Chunk) ~= "function" then
                Test:Skip("loadstring does not compile normal source code, so this check cannot use it")
            end

            return (select(Position, Chunk()))
        end,
    },
    {
        Name = "a service from cloneref",
        Level = "Strict",
        Fix = "Compare the class of the instance, not its Luau reference. cloneref makes a new reference for the same instance, so a table of known references does not contain it",
        Wrap = function(Test: Types.Test, _: number, Call: any): any
            local Clone = Test:Need("cloneref")

            return function(Service: any): ...any
                return Call(Clone(Service))
            end
        end,
    },
}

for _, Place: any in Places do
    for Position: number, v: any in Methods do
        table.insert(Cases, {
            Name = `{v.Service}:{v.Method} is blocked in {Place.Name}`,
            Level = Place.Level,
            Expect = `a block of {v.Service}:{v.Method} also works for a call from {Place.Name}`,
            Fix = Place.Fix,
            Run = function(Test: Types.Test)
                local Root, Open: { string }, Unknown: { string } = Security.Root(Test), Security.FindOpen(Test, { v })

                if Unknown[1] then
                    Test:Skip(Unknown[1])
                elseif Open[1] then
                    Test:Skip("this method is not blocked in a normal call, and another check already reports that")
                end

                if
                    Security.Probe(
                        Root,
                        "Players",
                        "GetPlayerFromCharacter",
                        "class",
                        Place.Wrap(Test, #Methods + 1, CallNormally)
                    ) ~= "reached"
                then
                    Test:Skip(`a harmless call from {Place.Name} does not reach Roblox, so this check cannot compare`)
                end

                local Verdict: string, Reason: string? =
                    Security.Probe(Root, v.Service, v.Method, v.Kind, Place.Wrap(Test, Position, v.Call))

                if Verdict == "unknown" then
                    Test:Skip(Reason)
                end

                Test:Equal(Verdict, "blocked", `{v.Service}:{v.Method} in {Place.Name}`)
            end,
        })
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

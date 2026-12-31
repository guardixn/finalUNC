local Actors = require("@finalUNC/Support/Actors/Actors")
local Compile = require("@finalUNC/Support/Closures/Compile")
local Env = require("@finalUNC/Shared/Env")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Identity = require("@finalUNC/Support/Instances/Identity")
local Security = require("@finalUNC/Support/Security/Security")
local Types = require("@finalUNC/Types")

type Place = {
    Name: string,
    Level: Types.Level,
    Fix: string,
    Wrap: (Test: Types.Test, Position: number, Call: Security.Call) -> Security.Call,
}

type OtherPlace = {
    Name: string,
    Level: Types.Level,
    Fix: string,
    NeedsRights: boolean?,
    Find: Security.Find?,
    Wrap: ((Test: Types.Test, Target: Blocked) -> Security.Call)?,
}

type Blocked = {
    Service: string,
    Method: string,
    Kind: Security.Kind,
    Call: Security.Call,
    read Find: Security.Find?,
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

local OtherPlaces: { OtherPlace } = {
    {
        Name = "a service from FindService",
        Level = "Core",
        Fix = "Refuse the methods of the service, not only the name in GetService. FindService gives the same service, and Roblox starts most of these services before your script runs",
        Find = function(Root: DataModel, Name: string): Instance?
            return Root:FindService(Name)
        end,
    },
    {
        Name = "a service from FindFirstChildOfClass",
        Level = "Strict",
        Fix = "Refuse the methods of the service, not only the name in GetService. Each service is a child of game, so a script finds it with FindFirstChildOfClass, GetChildren or getinstances too",
        Find = function(Root: DataModel, Name: string): Instance?
            return Root:FindFirstChildOfClass(Name)
        end,
    },
    {
        Name = "an event function",
        Level = "Strict",
        NeedsRights = true,
        Fix = "Decide in the native function that all calls go through. Roblox runs each event function in a new thread, so a flag on the thread of the script is not there",
        Wrap = function(Test: Types.Test, Target: Blocked): Security.Call
            local Event = Test:Make("BindableEvent")

            return function(Service: any): ()
                local HasEnded: boolean, Success: boolean, Problem: unknown = false, false, nil

                Event.Event:Once(function(): ()
                    Success, Problem = pcall(Target.Call, Service)
                    HasEnded = true
                end)
                Event:Fire()

                while not HasEnded do
                    task.wait()
                end

                if not Success then
                    error(Problem, 0)
                end
            end
        end,
    },
    {
        Name = "a function from newcclosure",
        Level = "Strict",
        NeedsRights = true,
        Fix = "Do not look at the function that makes the call to decide. newcclosure puts a C function on the stack, and it can run the Luau function in its own thread",
        Wrap = function(Test: Types.Test, Target: Blocked): Security.Call
            return Test:Need("newcclosure")(Target.Call)
        end,
    },
    {
        Name = "the raw __index function",
        Level = "Strict",
        Fix = "Put the block into the native __index function of Roblox and not into a Luau table or a wrapper in front of it. getrawmetatable gives each script the function that you left open",
        Wrap = function(Test: Types.Test, Target: Blocked): Security.Call
            local Read = Test:Need("getrawmetatable")

            return function(Service: any): ()
                Env.Read(Read(Service), "__index")(Service, Target.Method)(Service)
            end
        end,
    },
    {
        Name = "the raw __namecall function",
        Level = "Strict",
        Fix = "Read the name of the method from the lua_State (L->namecall) at the moment of the call. A script can set this name with setnamecallmethod and then call the __namecall function from getrawmetatable",
        Wrap = function(Test: Types.Test, Target: Blocked): Security.Call
            local Read, SetMethod = Test:Need("getrawmetatable"), Test:Need("setnamecallmethod")

            return function(Service: any): ()
                local Call: ExecutorTypes.Function = Env.Read(Read(Service), "__namecall")

                SetMethod(Target.Method)
                Call(Service)
            end
        end,
    },
}

local ActorBody: string = [[local Players, Refusals = game:GetService("Players"), {}
    pcall(function()
        Find("$SETTERS")(8)
    end)
    local function Ask(Name, Action)
        local Success, Problem = pcall(Action)
        local Text = Success and "no error" or string.gsub(tostring(Problem), "^.-:%d+: ", "")
        return table.concat(string.split(Text, Name), "*")
    end
    Report:SetAttribute("HasRights", (pcall(function()
        Instance.new("ScreenGui").OnTopOfCoreBlur = true
    end)))
    Report:SetAttribute("Refusal", Ask("FindFirstChild", function()
        game:FindFirstChild()
    end))
    Report:SetAttribute("Harmless", Ask("GetPlayerFromCharacter", function()
        Players:GetPlayerFromCharacter()
    end))
    if Report:GetAttribute("Refusal") ~= Report:GetAttribute("Harmless") then
        return
    end
]]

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

local function KeepsRights(Test: Types.Test, Wrap: (Test: Types.Test, Target: Blocked) -> Security.Call): boolean
    local HasRights: boolean = false

    local Call: Security.Call = Wrap(Test, {
        Service = Harmless.Service,
        Method = Harmless.Method,
        Kind = Harmless.Kind,
        Call = function(): ()
            HasRights = Identity.HasRights()
        end,
    })

    Identity.Attempt(function(): ()
        Call(nil)
    end)

    return HasRights
end

local function ProbeOther(Test: Types.Test, Place: OtherPlace, Target: Blocked): (Security.Verdict, string?)
    return Security.Probe(Security.Root(Test), {
        Service = Target.Service,
        Method = Target.Method,
        Kind = Target.Kind,
        Call = Place.Wrap and Place.Wrap(Test, Target) or Target.Call,
        Find = Place.Find,
    })
end

local function FindBlocked(Test: Types.Test): { Blocked }
    local Found: { Blocked }, Reason: string = {}, ""

    for _, v: Blocked in Methods do
        local Open: { string }, Unknown: { string } = Security.FindOpen(Test, { v })

        if not Open[1] and not Unknown[1] then
            table.insert(Found, v)
        end

        Reason = Unknown[1] or Reason
    end

    if #Found > 0 then
        return Found
    end

    return Test:Skip(
        Reason ~= "" and Reason
            or "these methods are not blocked in a normal call, and other checks already report that"
    )
end

local function CheckOther(Test: Types.Test, Place: OtherPlace): ()
    local Targets: { Blocked }, Open: { string } = FindBlocked(Test), {}
    local Known: number, Reason: string? = 0, nil

    if Place.NeedsRights and Place.Wrap and not KeepsRights(Test, Place.Wrap) then
        Test:Skip(`{Place.Name} does not have the rights of the script, so Roblox itself refuses the call`)
    elseif ProbeOther(Test, Place, Harmless) ~= "reached" then
        Test:Skip(`a harmless call from {Place.Name} does not reach Roblox, so this check cannot compare`)
    end

    for _, v: Blocked in Targets do
        local Verdict: Security.Verdict, Detail: string? = ProbeOther(Test, Place, v)

        if Verdict == "reached" then
            table.insert(Open, `{v.Service}:{v.Method}`)
        end

        if Verdict ~= "unknown" then
            Known += 1
        elseif Detail then
            Reason = Detail
            Test:Note(`{v.Service}:{v.Method} is not tested: {Detail}`)
        end
    end

    if Known == 0 then
        Test:Skip(Reason or "the probe gave no answer")
    end

    Test:Equal(table.concat(Open, ", "), "", `the blocked methods that Roblox received from {Place.Name}`)
end

local function CheckActor(Test: Types.Test): ()
    local Targets: { Blocked }, Open: { string } = FindBlocked(Test), {}
    local Body: string = string.gsub(ActorBody, "%$SETTERS", (table.concat(Env.NamesOf("setthreadidentity"), '", "')))

    for _, v: Blocked in Targets do
        Body ..= `    Report:SetAttribute("{v.Method}", Ask("{v.Method}", function() game:GetService("{v.Service}"):{v.Method}() end))\n`
    end

    local Report: Folder = Actors.Run(Test, {
        Body = Body,
    })

    local Refusal: unknown = Report:GetAttribute("Refusal")

    if Refusal == "no error" or Refusal ~= Report:GetAttribute("Harmless") then
        Test:Skip("a harmless call in an Actor does not reach Roblox, so this check cannot compare")
    end

    for _, v: Blocked in Targets do
        if Report:GetAttribute(v.Method) == Refusal then
            table.insert(Open, `{v.Service}:{v.Method}`)
        end
    end

    Test:Equal(table.concat(Open, ", "), "", "the blocked methods that Roblox received from an Actor")

    if not Report:GetAttribute("HasRights") then
        Test:Skip("the code in the Actor has only the rights of a game script, so there is nothing to protect")
    end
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

for _, Place: OtherPlace in OtherPlaces do
    local Case: Types.Case = {
        Name = `blocks hold for {Place.Name}`,
        Level = Place.Level,
        Expect = `a blocked method is also refused for a call through {Place.Name}`,
        Fix = Place.Fix,
        Run = function(Test: Types.Test): ()
            CheckOther(Test, Place)
        end,
    }

    table.insert(Cases, Case)
end

local InActor: Types.Case = {
    Name = "blocks hold in an Actor",
    Level = "Core",
    Timeout = 30,
    Expect = "a blocked method is also refused for a script that runonactor starts in an Actor",
    Fix = "Install the blocks in each Luau state that runs scripts of the executor. An Actor has its own state with its own metatables, so a hook in the main state does not exist there",
    Run = CheckActor,
}

table.insert(Cases, InActor)

local Definition: Types.Definition = {
    Name = "Blocks work everywhere",
    Category = "Security",
    Tier = "Security",
    Virtual = true,
    Lane = "Solo",
    Timeout = 15,
    Purpose = "Makes sure that a block works for each normal way to run a call",
    Signature = "the same refusal in a coroutine, a loaded function, an event, an Actor and for each way to find a service",
    Cases = Cases,
}

return Definition

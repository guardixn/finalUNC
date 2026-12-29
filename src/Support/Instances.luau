local Judge = require("@finalUNC/Support/Judge")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Core/Values")
local Witness = require("@finalUNC/Support/Witness")

local Instances = {}

function Instances.Service(Test: Types.Test, Name: string): any
    return Test:Type(game:GetService(Name), "Instance", `the service {Name} of game`)
end

function Instances.LocalPlayer(Test: Types.Test): any
    local Players = Instances.Service(Test, "Players")

    if not Test:Until(function()
        return Players.LocalPlayer
    end) then
        Test:Skip("there is no local player yet")
    end

    return Players.LocalPlayer
end

function Instances.Radius(Test: Types.Test): number?
    local Player = Instances.LocalPlayer(Test)
    local Success: boolean, Radius: any = pcall(function(): any
        return Player.SimulationRadius
    end)

    return Success and type(Radius) == "number" and Radius or nil
end

function Instances.CheckPlayer(Test: Types.Test, Value: any, What: string): ()
    Test:Type(Value, "Instance", What)
    Test:True(Value == Instances.LocalPlayer(Test), `{What} == Players.LocalPlayer`)
end

function Instances.Waits(Test: Types.Test, Log: { any }, Name: string): any
    local Found: any

    Test:Until(function()
        for _, v: any in Log do
            if v.Name == Name then
                Found = v
            end
        end

        return Found
    end)
    Test:True(Found ~= nil, `{Name} fired in 3 seconds`)

    return Found.Argument
end

function Instances.Clone(Test: Types.Test, Object: any): any
    local Copy = Object:Clone()

    Test:Defer(function()
        Copy:Destroy()
    end)

    return Copy
end

function Instances.Family(Test: Types.Test): (any, any, string)
    local Name: string = Test:Random()
    local Folder = Test:Make("Folder")
    local Child = Test:Make("Part", {
        Name = Name,
        Parent = Folder,
    })

    return Folder, Child, Name
end

function Instances.Stage(Test: Types.Test, Near: boolean?): any
    local Position: Vector3 = Vector3.new(0, 10000, 0)

    if Near then
        local Character = Instances.LocalPlayer(Test).Character
        local Place: CFrame = Character and Character:GetPivot() or workspace.CurrentCamera.CFrame

        Position = Place.Position + Vector3.new(0, 4, 0)
    end

    return Test:Make("Part", {
        Name = Test:Random(),
        Size = Vector3.new(1, 1, 1),
        Position = Position,
        Anchored = true,
        CanCollide = false,
        Transparency = 1,
        Parent = workspace,
    })
end

local function IsSecond(Test: Types.Test, Copy: any, Object: any): boolean
    if Values.TypeOf(Copy) ~= "Instance" or Copy == Object then
        return false
    end

    local Name: string = Test:Random()

    Copy.Name = Name

    return Object.Name == Name
end

function Instances.Second(Test: Types.Test, Object: any): any
    local Holder = Test:Make("ObjectValue", {
        Value = Object,
    })
    local Success: boolean, Copy: any = pcall(Test:Find("cloneref"), Object)

    if Success and IsSecond(Test, Copy, Object) then
        return Copy
    end

    pcall(Test:Find("cache.invalidate"), Object)
    Copy = Holder.Value

    if not IsSecond(Test, Copy, Object) then
        Test:Skip("this check needs a second reference, and neither cloneref nor cache.invalidate gives one")
    end

    return Copy
end

function Instances.NeedInvalidate(Test: Types.Test): (any) -> ()
    local Invalidate = Test:Need("cache.invalidate")
    local Folder, Child, Name: string = Instances.Family(Test)
    local Success: boolean = pcall(Invalidate, Child)

    if not Success or not IsSecond(Test, Folder:FindFirstChild(Name), Child) then
        Test:Skip("this check needs cache.invalidate, and that function does not work in this executor")
    end

    return Invalidate
end

function Instances.Listen(Test: Types.Test, Object: any, Names: { string }): { any }
    local Log: { any } = {}

    for _, v: string in Names do
        Test:Connect(Object[v], function(...: any)
            table.insert(Log, {
                Name = v,
                Argument = (...),
                Count = select("#", ...),
            })
        end)
    end

    return Log
end

function Instances.Settle(Test: Types.Test, Log: { any }, Count: number): string
    Test:Until(function()
        return #Log >= Count
    end)

    local Frames: number, Started: number = 0, os.clock()

    while #Log <= Count and (Frames < 4 or os.clock() - Started < 0.1) do
        Frames += 1
        task.wait()
    end

    return Instances.Names(Log)
end

function Instances.Names(Log: { any }): string
    local Names: { string } = {}

    for _, v: any in Log do
        table.insert(Names, v.Name)
    end

    return table.concat(Names, ", ")
end

function Instances.Waiter(Test: Types.Test, Signal: any): () -> any
    local Result: any
    local Thread: thread = task.spawn(function()
        Result = Signal:Wait()
    end)

    Test:Defer(function()
        if coroutine.status(Thread) == "suspended" then
            task.cancel(Thread)
        end
    end)

    return function(): any
        return Result
    end
end

function Instances.Writes(Test: Types.Test, Object: any, Only: { string }?): { string }
    local Log: { string } = {}

    Test:Connect(Object.Changed, function(Property: string)
        if not Only or table.find(Only, Property) then
            table.insert(Log, Property)
        end
    end)

    return Log
end

function Instances.Distance(Test: Types.Test, First: any, Second: any): () -> number
    local Smallest: number = math.huge

    local function Measure(): ()
        Smallest = math.min(Smallest, (First.Position - Second.Position).Magnitude)
    end

    Test:Connect(Instances.Service(Test, "RunService").PreSimulation, Measure)

    return function(): number
        Measure()

        return Smallest
    end
end

function Instances.CheckGameFunction(Test: Types.Test, Action: any, Script: string, Name: string, What: string): ()
    Test:Type(Action, "function", What)

    local Source: string, Found: string = Witness.Game(Test).debug.info(Action, "sn")

    Test:Equal(string.match(Source, "[^%.]+$"), Script, `the script of {What}`)
    Test:Equal(Found, Name, `the name of {What}`)
end

function Instances.CheckHidden(Test: Types.Test, List: any): ()
    local Names: { string }, Objects: { [string]: any } = {}, {}

    for _, v: any in Test:Type(List, "table", "the return value") do
        local Success: boolean, Name: any = pcall(function(): any
            return v.ClassName == "Folder" and v.Name
        end)

        if Success and type(Name) == "string" then
            table.insert(Names, Name)
            Objects[Name] = v
        end
    end

    local Name: string? = Judge.Find(Names, "Instance")

    Test:Differs(Name, nil, "the name of a Folder that only the script Vault of the lobby holds")
    Judge.CheckAnswer(Test, "Instance", Name, `the Folder {Name}`)
    Test:Equal(Objects[Name].Parent, nil, "the parent of that Folder")
end

local function IsObject(Value: any): boolean
    if typeof(Value) == "Instance" then
        return true
    end

    local Success: boolean, Result: any = pcall(function(): any
        return Value:IsA("Object")
    end)

    return Success and Result == true
end

function Instances.CountEntries(List: any): (number, number)
    local Total: number, Wrong: number = 0, 0

    for _, v: any in next, List do
        Total += 1

        if not IsObject(v) then
            Wrong += 1
        end
    end

    return Total, Wrong
end

return Instances

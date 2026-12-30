local Env = require("@finalUNC/Shared/Env")
local Judge = require("@finalUNC/Support/Proof/Judge")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")
local Witness = require("@finalUNC/Support/Proof/Witness")

export type Event = {
    Name: string,
    Argument: any,
    Count: number,
}
export type Log = { Event }

local Instances = {}

function Instances.Real<T>(Test: Types.Test, Object: T): T
    Test:Type(Object, "Instance", `the object {tostring(Object)} of the game`)

    return Object
end

function Instances.LocalPlayer(Test: Types.Test): Player
    local Players = Instances.Real(Test, game:GetService("Players"))
    local Player: Player? = nil

    Test:Until(function(): unknown
        Player = Players.LocalPlayer

        return Player
    end)

    return Player or Test:Skip("there is no local player yet")
end

function Instances.Radius(Test: Types.Test): number?
    local Radius: unknown = Env.Read(Instances.LocalPlayer(Test), "SimulationRadius")

    return type(Radius) == "number" and Radius or nil
end

function Instances.CheckPlayer(Test: Types.Test, Value: unknown, What: string): ()
    Test:Type(Value, "Instance", What)
    Test:True(Value == Instances.LocalPlayer(Test), `{What} == Players.LocalPlayer`)
end

function Instances.CheckGameThread(Test: Types.Test, Value: unknown, What: string): ()
    local Thread: thread = Test:Type(Value, "thread", What)

    Test:Differs(Thread, coroutine.running(), `{What}, compared with the thread that asks`)

    local Stack: { string } = Witness.Stack(Witness.Game(Test), Thread)

    if #Stack == 0 then
        Test:Skip("this thread runs nothing now, so nothing shows whose thread it is")
    end

    Test:True(Witness.StartsInGame(Stack), `{What} runs a game script (its stack: {table.concat(Stack, ", ")})`)
end

function Instances.Clone<T>(Test: Types.Test, Object: T & Instance): T
    local Copy = Object.Clone(Object)

    Test:Defer(function(): ()
        Copy:Destroy()
    end)

    return Copy
end

function Instances.Family(Test: Types.Test): (Folder, Part, string)
    local Name: string = Test:Random()
    local Folder = Test:Make("Folder")
    local Child = Test:Make("Part", {
        Name = Name,
        Parent = Folder,
    })

    return Folder, Child, Name
end

local function NewStage(Test: Types.Test, Position: Vector3): Part
    return Test:Make("Part", {
        Name = Test:Random(),
        Size = Vector3.one,
        Position = Position,
        Anchored = true,
        CanCollide = false,
        Transparency = 1,
        Parent = workspace,
    })
end

function Instances.FarStage(Test: Types.Test): Part
    return NewStage(Test, Vector3.new(0, 10000, 0))
end

function Instances.NearStage(Test: Types.Test): Part
    local Character: Model? = Instances.LocalPlayer(Test).Character
    local Place: CFrame = Character and Character:GetPivot() or workspace.CurrentCamera.CFrame

    return NewStage(Test, Place.Position + Vector3.new(0, 4, 0))
end

local function IsSecond(Test: Types.Test, Copy: any, Object: Instance): boolean
    if Values.TypeOf(Copy) ~= "Instance" or Copy == Object then
        return false
    end

    local Name: string = Test:Random()

    Copy.Name = Name

    return Object.Name == Name
end

function Instances.Second<T>(Test: Types.Test, Object: T & Instance): T
    local Holder = Test:Make("ObjectValue", {
        Value = Object,
    })
    local Success: boolean, Copy: any = pcall((Env.Find("cloneref")), Object)

    if Success and IsSecond(Test, Copy, Object) then
        return Copy
    end

    pcall((Env.Find("cache.invalidate")), Object)
    Copy = Holder.Value

    if not IsSecond(Test, Copy, Object) then
        Test:Skip("this check needs a second reference, and neither cloneref nor cache.invalidate gives one")
    end

    return Copy
end

function Instances.NeedInvalidate(Test: Types.Test): (Object: Instance) -> ()
    local Invalidate = Test:Need("cache.invalidate")
    local Folder, Child, Name: string = Instances.Family(Test)
    local Success: boolean = pcall(Invalidate, Child)

    if not Success or not IsSecond(Test, Folder:FindFirstChild(Name), Child) then
        Test:Skip("this check needs cache.invalidate, and that function does not work in this executor")
    end

    return Invalidate
end

function Instances.Listen(Test: Types.Test, Object: Instance, Names: { string }): Log
    local Log: Log = {}

    for _, v: string in Names do
        Test:Connect(Env.Read(Object, v), function(...: any): ()
            table.insert(Log, {
                Name = v,
                Argument = (...),
                Count = select("#", ...),
            })
        end)
    end

    return Log
end

function Instances.Names(Log: Log): string
    local Names: { string } = {}

    for Position: number, v: Event in Log do
        Names[Position] = v.Name
    end

    return table.concat(Names, ", ")
end

function Instances.WaitFor(Test: Types.Test, Log: Log, Name: string): any
    local Found: Event? = nil

    Test:Until(function(): unknown
        for _, v: Event in Log do
            Found = v.Name == Name and v or Found
        end

        return Found
    end)

    if not Found then
        return Test:Fail(`the event {Name}`, "one event in 3 seconds", "no event")
    end

    return Found.Argument
end

function Instances.Settle(Test: Types.Test, Log: Log, Count: number): string
    Test:Until(function(): boolean
        return #Log >= Count
    end)

    local Frames: number, Started: number = 0, os.clock()

    while #Log <= Count and (Frames < 4 or os.clock() - Started < 0.1) do
        Frames += 1
        task.wait()
    end

    return Instances.Names(Log)
end

function Instances.CheckWake(Test: Types.Test, Name: string, Signal: RBXScriptSignal<...any>, Fire: () -> ()): any
    local Result: any = nil
    local Thread: thread = task.spawn(function(): ()
        Result = Signal:Wait()
    end)

    Test:Defer(function(): ()
        if coroutine.status(Thread) == "suspended" then
            task.cancel(Thread)
        end
    end)
    Fire()
    Test:True(
        Test:Until(function(): boolean
            return Result ~= nil
        end),
        `{Name}:Wait() returned in 3 seconds`
    )

    return Result
end

function Instances.Writes(Test: Types.Test, Object: Instance, Only: { string }?): { string }
    local Properties: { string } = {}

    Test:Connect(Object.Changed, function(Property: string): ()
        if not Only or table.find(Only, Property) then
            table.insert(Properties, Property)
        end
    end)

    return Properties
end

function Instances.WatchGap(Test: Types.Test, First: BasePart, Second: BasePart): () -> number
    local Smallest: number = math.huge

    local function Measure(): ()
        local Distance: number = (First.Position - Second.Position).Magnitude

        Smallest = math.min(Smallest, Distance - (First.Size.Magnitude + Second.Size.Magnitude) / 2)
    end

    Test:Connect(game:GetService("RunService").PreSimulation, Measure)
    Test:Connect(game:GetService("RunService").PostSimulation, Measure)
    Test:Connect(First.Changed, Measure)
    Test:Connect(Second.Changed, Measure)

    return function(): number
        Measure()

        return Smallest
    end
end

function Instances.CheckGameFunction(Test: Types.Test, Action: unknown, Script: string, Name: string, What: string): ()
    local Source: string?, Found: string? = Witness.Game(Test).debug.info(Test:Type(Action, "function", What), "sn")

    Test:Equal(string.match(Source or "", "[^%.]+$"), Script, `the script of {What}`)
    Test:Equal(Found, Name, `the name of {What}`)
end

function Instances.CheckHidden(Test: Types.Test, List: unknown): ()
    local Names: { string }, Folders: { [string]: Instance } = {}, {}

    for _, v: any in Test:Type(List, "table", "the return value") do
        local Name: unknown = Env.Read(v, "ClassName") == "Folder" and Env.Read(v, "Name")

        if type(Name) == "string" then
            table.insert(Names, Name)
            Folders[Name] = v
        end
    end

    local Name: string = Judge.Find(Names, "Instance")
        or Test:Fail("the list", "a Folder that only the script Vault of the lobby holds", "a list without it")

    Judge.CheckAnswer(Test, "Instance", Name, `the Folder {Name}`)
    Test:Equal(Folders[Name].Parent, nil, "the parent of that Folder")
end

local function IsObject(Value: any): boolean
    if typeof(Value) == "Instance" then
        return true
    end

    local Success: boolean, Result: unknown = pcall(function(): unknown
        return Value:IsA("Object")
    end)

    return Success and Result == true
end

function Instances.CountEntries(List: { [any]: any }): (number, number)
    local Total: number, Wrong: number = 0, 0

    for _, v: any in next, List do
        Total += 1
        Wrong += IsObject(v) and 0 or 1
    end

    return Total, Wrong
end

return Instances

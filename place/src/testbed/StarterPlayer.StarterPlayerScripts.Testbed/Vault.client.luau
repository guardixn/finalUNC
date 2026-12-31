local ReplicatedStorage: ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService: UserInputService = game:GetService("UserInputService")

local Testbed: any = ReplicatedStorage:WaitForChild("Testbed")
local Objects: any = Testbed:WaitForChild("Objects")
local Signals: any = Objects:WaitForChild("Signals")
local Session: any = Testbed:WaitForChild("Remotes"):WaitForChild("Session")
local Module: any = Testbed:WaitForChild("Modules"):WaitForChild("Sealed")
local Sealed: any, Values: any = require(Module), Session:InvokeServer("Claim", "Vault")

if not Values then
    warn("Another script took the session values first, so the judge accepts no answer. Join again")
    return
end

local Key: string, Number: number, Text: string, Stack: string = Values.Key, Values.Number, Values.Upvalue, Values.Stack
local Plain: string = script.Name

local Private: StringValue = Instance.new("StringValue")
Private.Name = "TestbedPrivate"

local function Report(Task: string, Observed: any): ()
    task.spawn(Session.InvokeServer, Session, "Report", Key, Task, type(Observed) == "string" and Observed or nil)
end

local function Seal(Function: (...any) -> ...any): (...any) -> ...any
    return setfenv(Function, {})
end

local function Give(Secret: string): (any) -> ()
    return function(Box: any)
        if type(Box) == "table" then
            Box.Secret = Secret
        end
    end
end

local function Hide(): () -> (string, any)
    local Hidden: Folder = Instance.new("Folder")
    Hidden.Name = Values.Instance

    local Copy: any = Module:Clone()
    Copy.Name = "TestbedCopy"
    require(Copy).Secret = Values.Module

    local Secret: string = Values.Function
    local Box: {[string]: any} = {
        TestbedTable = Values.Table,
        Folder = Hidden,
        Module = Copy
    }

    local function TestbedKeeper(): (string, any)
        return Secret, Box
    end

    return TestbedKeeper
end

local Targets: {[string]: any} = {
    Function = Seal(function(): string
        return "plain"
    end),
    Constant = Seal(function(): string
        return "TestbedConstant"
    end),
    Upvalue = Seal(function(): string
        return Plain
    end),
    Outer = Seal(function(): () -> string
        return function(): string
            return "TestbedInner"
        end
    end),
    Frozen = table.freeze({
        Value = "plain"
    }),
    Locked = setmetatable({}, {
        __index = function(): string
            return "plain"
        end,
        __metatable = "locked"
    })
}

for Name: string, v: any in Targets do
    Sealed[Name] = v
end

Sealed.Upvalues = Seal(function(): boolean
    return Number == Text
end)
Sealed.Call = Seal(function(Function: () -> ()): number
    local Secret: string, Slot: string = Stack, Plain
    Function()
    Report("SetStack", Slot)

    return #Secret
end)

local Twins: {(any) -> string?} = {function(Given: any): string? return Given == Key and "TestbedTwinOne" or nil end, function(Given: any): string? return Given == Key and "TestbedTwinOne" or nil end, function(Given: any): string? return Given == Key and "TestbedTwinTwo" or nil end, function(Given: any): string? return Given == Key and "TestbedTwinTwo" or nil end, function(Given: any): string? return Given == Key and "TestbedTwinThree" or nil end, function(Given: any): string? return Given == Key and "TestbedTwinThree" or nil end, function(Given: any): string? return Given == Key and "TestbedTwinFour" or nil end, function(Given: any): string? return Given == Key and "TestbedTwinFour" or nil end, function(Given: any): string? return Given == Key and "TestbedTwinFive" or nil end, function(Given: any): string? return Given == Key and "TestbedTwinFive" or nil end, function(Given: any): string? return Given == Key and "TestbedTwinSix" or nil end, function(Given: any): string? return Given == Key and "TestbedTwinSix" or nil end}

Sealed.Twins = {}
for Number: string in string.gmatch(Values.Order or "", "%d+") do
    table.insert(Sealed.Twins, Seal(Twins[tonumber(Number) :: number]))
end

local Counts: {[string]: number} = {
    Listener = 0,
    First = 0,
    Second = 0
}

local function Add(Name: string): () -> ()
    return function()
        Counts[Name] += 1
    end
end

local function TakeCount(Name: string): number
    local Count: number = Counts[Name]
    Counts[Name] = 0

    return Count
end

local InputTasks: {[string]: string} = {
    F13 = "PressKeys",
    F14 = "PressKeys",
    F15 = "PressKeys",
    MouseButton1 = "PressButtons",
    MouseButton2 = "PressButtons"
}
local Heard: {[string]: {string}} = {
    PressKeys = {},
    PressButtons = {}
}
local Down: {[string]: boolean} = {}

local function GetName(Input: InputObject): string
    return Input.KeyCode == Enum.KeyCode.Unknown and Input.UserInputType.Name or Input.KeyCode.Name
end

local function InputBegan(Input: InputObject): ()
    Down[GetName(Input)] = true
end

local function InputEnded(Input: InputObject): ()
    local Name: string = GetName(Input)
    local List: {string}? = Heard[InputTasks[Name]]
    if List and Down[Name] and #List < 16 then
        table.insert(List, Name)
    end

    Down[Name] = nil
end

local function TakeInput(Task: string): string
    local Names: string = table.concat(Heard[Task], " ")
    table.clear(Heard[Task])

    return Names
end

local Actions: {[string]: () -> any} = {
    HookFunction = function()
        return Targets.Function()
    end,
    HookInner = function()
        return Targets.Outer()()
    end,
    HookIndex = function()
        return Private.Value
    end,
    HookNewIndex = function()
        Private.Value = "plain"

        return Private.Value
    end,
    HookNamecall = function()
        return Private:GetAttribute("Secret")
    end,
    SetUpvalue = function()
        return Targets.Upvalue()
    end,
    SetConstant = function()
        return Targets.Constant()
    end,
    SetGlobal = function()
        return TestbedGlobal
    end,
    WriteFrozen = function()
        return Targets.Frozen.Value
    end,
    ChangeMetatable = function()
        return next(Targets.Locked) == nil and Targets.Locked.Value
    end,
    FireListener = function()
        return tostring(TakeCount("Listener"))
    end,
    SplitConnections = function()
        local First: number, Second: number = TakeCount("First"), TakeCount("Second")

        return `{math.min(First, Second)} {math.max(First, Second)}`
    end,
    PressKeys = function()
        return TakeInput("PressKeys")
    end,
    PressButtons = function()
        return TakeInput("PressButtons")
    end
}

Objects:WaitForChild("Witness").OnInvoke = function(Task: string)
    if Actions[Task] then
        Report(Task, Actions[Task]())
    end
end
Objects:WaitForChild("Sealed").OnInvoke = Give(Values.Callback)
Signals:WaitForChild("Sealed").Event:Connect(Give(Values.Connection))
Signals:WaitForChild("Pair").Event:Connect(Add("First"))
Signals.Pair.Event:Connect(Add("Second"))
Objects:WaitForChild("Silent").ReturnPressedFromOnScreenKeyboard:Connect(Add("Listener"))
UserInputService.InputBegan:Connect(InputBegan)
UserInputService.InputEnded:Connect(InputEnded)

TestbedSecret = Values.Environment

local Thread: string, Keeper: any = Values.Thread, Hide()

table.clear(Values)
script:SetAttribute("Ran", true)

while Thread and Keeper do
    task.wait(1)
end
local Safe = require("@finalUNC/Shared/Safe")
local TestFiles = require("@finalUNC/Test/TestFiles")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Test = Types.TestBase
local CleanupLimit: number = 15
local Describe: (unknown) -> string = Values.Describe

local Lifetime = {}

function Lifetime.Defer(self: Test, Action: () -> ()): ()
    if self.Closed then
        Safe.Call(Action)
        return
    end

    self.Undo[#self.Undo + 1] = Action
end

function Lifetime.Connect(self: Test, Signal: any, Listener: (...any) -> ...any): any
    local Connection: any = Signal:Connect(Listener)

    self:Defer(function()
        pcall(function()
            Connection:Disconnect()
        end)
    end)

    return Connection
end

function Lifetime.Random(self: Test, Length: number?): string
    return Values.RandomText(Length or 12)
end

function Lifetime.Path(self: Test, Extension: string?): string
    local Path: string = TestFiles.NewName(Extension)

    self:Defer(function()
        TestFiles.Clear(Path)
    end)

    return Path
end

function Lifetime.Make(self: Test, ClassName: string, Properties: { [string]: any }?): any
    local Object: any, Parent: any = Instance.new(ClassName), nil
    local Kind: string = Values.TypeOf(Object)

    if Kind ~= "Instance" then
        self:Fail(
            `the object that Instance.new("{ClassName}") made`,
            "an Instance of Roblox",
            `a {Kind} that imitates one`
        )
    end

    self:Defer(function()
        Object:Destroy()
    end)

    for Key: string, Value: any in (Properties or {}) do
        if Key == "Parent" then
            Parent = Value
        else
            Object[Key] = Value
        end
    end

    if Parent then
        Object.Parent = Parent
    end

    return Object
end

function Lifetime.Until(self: Test, Condition: () -> unknown, Seconds: number?): boolean
    return Safe.Wait(Seconds or 3, Condition)
end

function Lifetime.Release(self: Test): { string }
    self.Closed = true

    local Problems: { string } = {}

    for Position: number = #self.Undo, 1, -1 do
        local Success: boolean, Result: unknown = Safe.Within(CleanupLimit, self.Undo[Position])

        if not Success then
            Problems[#Problems + 1] = type(Result) == "string" and Result or Describe(Result)
        end

        self.Undo[Position] = nil
    end

    return Problems
end

return Lifetime

local Env = require("@finalUNC/Core/Env")
local TestFiles = require("@finalUNC/Core/TestFiles")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Core/Values")

type Test = Types.TestBase

local Check = {}

local StopText: string = "finalUNC stopped this check"
local CleanupLimit: number = 15
local Describe: (unknown) -> string = Values.Describe

function Check.Fail(self: Test, What: string, Expected: string, Got: string): never
    if not self.Failure and not self.SkipReason then
        self.Failure = {
            What = What,
            Expected = Expected,
            Got = Got,
        }
    end

    error(StopText, 0)
end

function Check.Skip(self: Test, Reason: string): never
    if not self.Failure and not self.SkipReason then
        self.SkipReason = Reason
    end

    error(StopText, 0)
end

function Check.Unproven(self: Test, Reason: string): never
    self.NeedsLobby = not self.Failure and not self.SkipReason

    return self:Skip(Reason)
end

function Check.Note(self: Test, Text: string): ()
    self.Notes[#self.Notes + 1] = Text
end

function Check.Defer(self: Test, Action: () -> ()): ()
    if self.Closed then
        Env.Call(Action)
        return
    end

    self.Undo[#self.Undo + 1] = Action
end

function Check.Has(self: Test, Path: string): any
    return Env.Resolve(Path)
end

function Check.Find(self: Test, Name: string): any
    self.Uses[Name] = true

    return (Env.Find(Name))
end

function Check.Need(self: Test, Name: string): any
    self.Uses[Name] = true

    local Found: any = Env.Find(Name)

    if Found == nil then
        self:Skip(`this check also needs {Name}, which this executor does not have`)
    end

    return Found
end

function Check.Equal<T>(self: Test, Got: T, Want: unknown, What: string): T
    self.Asserts += 1

    if not Values.AreEqual(Got, Want) then
        local Expected: string, Actual: string = Describe(Want), Describe(Got)

        self:Fail(What, Expected, Expected == Actual and `{Actual}, but not the same one` or Actual)
    end

    return Got
end

function Check.Differs<T>(self: Test, Got: T, Other: unknown, What: string): T
    self.Asserts += 1

    if Values.AreEqual(Got, Other) then
        self:Fail(What, `anything except {Describe(Other)}`, Describe(Got))
    end

    return Got
end

function Check.True(self: Test, Got: unknown, What: string): ()
    self:Equal(Got, true, What)
end

function Check.False(self: Test, Got: unknown, What: string): ()
    self:Equal(Got, false, What)
end

function Check.Type(self: Test, Got: any, Want: string, What: string): any
    self.Asserts += 1

    local Kind: string = Values.TypeOf(Got)

    if Kind ~= Want then
        self:Fail(What, `a value of type {Want}`, `{Describe(Got)} (type {Kind})`)
    end

    return Got
end

function Check.OneOf<T>(self: Test, Got: T, Allowed: { unknown }, What: string): T
    self.Asserts += 1

    for _, v: unknown in Allowed do
        if Values.AreEqual(Got, v) then
            return Got
        end
    end

    local Names: { string } = {}

    for _, v: unknown in Allowed do
        table.insert(Names, Describe(v))
    end

    return self:Fail(What, `one of {table.concat(Names, ", ")}`, Describe(Got))
end

function Check.Near(self: Test, Got: unknown, Want: number, Tolerance: number, What: string): number
    self.Asserts += 1

    if type(Got) == "number" and math.abs(Got - Want) <= Tolerance then
        return Got
    end

    return self:Fail(What, `{Describe(Want)}, plus or minus {Describe(Tolerance)}`, Describe(Got))
end

function Check.Same<T>(self: Test, Got: T, Want: unknown, What: string): T
    self.Asserts += 1

    local Where: string?, A: unknown, B: unknown = Values.Difference(Got, Want)

    if Where then
        self:Fail(`{What} (at {Where})`, Describe(B), Describe(A))
    end

    return Got
end

function Check.Contains(self: Test, List: unknown, Value: unknown, What: string): any
    local Key: unknown = Values.Find(self:Type(List, "table", What), Value)

    if Key == nil then
        self:Fail(What, `a list that contains {Describe(Value)}`, `{Describe(List)} without it`)
    end

    return Key
end

function Check.Lacks(self: Test, List: unknown, Value: unknown, What: string): ()
    if Values.Find(self:Type(List, "table", What), Value) ~= nil then
        self:Fail(What, `a list without {Describe(Value)}`, `{Describe(List)} that contains it`)
    end
end

local function StopIfDecided(self: Test): ()
    if self.Failure or self.SkipReason then
        error(StopText, 0)
    end
end

local function ReadRejection(self: Test, What: string, Success: boolean, ...: any): any
    StopIfDecided(self)

    if Success then
        local HasResult: boolean = select("#", ...) > 0

        self:Fail(
            What,
            "an error",
            HasResult and `no error, and it returned {Describe((...))}` or "no error and no return value"
        )
    end

    return (...)
end

function Check.Rejects(self: Test, What: string, Action: (...any) -> ...any, ...: any): any
    self.Asserts += 1

    if not Env.IsCallable(Action) then
        self:Fail(What, "a function to call", Describe(Action))
    end

    return ReadRejection(self, What, pcall(Action, ...))
end

local function ReadResults(self: Test, What: string, Success: boolean, ...: any): ...any
    StopIfDecided(self)

    if not Success then
        self:Fail(What, "no error", `the error {Describe((...))}`)
    end

    return ...
end

function Check.Runs(self: Test, What: string, Action: (...any) -> ...any, ...: any): ...any
    self.Asserts += 1

    return ReadResults(self, What, pcall(Action, ...))
end

function Check.Try(self: Test, Action: (...any) -> ...any, ...: any): (boolean, ...any)
    self.Asserts += 1

    return pcall(Action, ...)
end

function Check.GivesNone(self: Test, What: string, Action: (...any) -> ...any, ...: any): ()
    local Success: boolean, Result: any = pcall(Action, ...)

    if not Success then
        Result = nil
    end

    StopIfDecided(self)
    self:Equal(Result, nil, `the result of {What} (an error is also correct)`)
end

function Check.Connect(self: Test, Signal: any, Listener: (...any) -> ...any): any
    local Connection: any = Signal:Connect(Listener)

    self:Defer(function()
        pcall(function()
            Connection:Disconnect()
        end)
    end)

    return Connection
end

function Check.Random(self: Test, Length: number?): string
    return Values.RandomText(Length or 12)
end

function Check.Path(self: Test, Extension: string?): string
    local Path: string = TestFiles.NewName(Extension)

    self:Defer(function()
        TestFiles.Clear(Path)
    end)

    return Path
end

function Check.Make(self: Test, ClassName: string, Properties: { [string]: any }?): any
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

function Check.Until(self: Test, Condition: () -> unknown, Seconds: number?): boolean
    return Env.Wait(Seconds or 3, Condition)
end

function Check.Release(self: Test): { string }
    self.Closed = true

    local Problems: { string } = {}

    for Position: number = #self.Undo, 1, -1 do
        local Success: boolean, Result: unknown = Env.Within(CleanupLimit, self.Undo[Position])

        if not Success then
            Problems[#Problems + 1] = type(Result) == "string" and Result or Describe(Result)
        end

        self.Undo[Position] = nil
    end

    return Problems
end

function Check.New(Definition: Types.Definition, Case: Types.Case, Target: any, Name: string?): Types.Test
    return {
        Target = Target,
        TargetName = Name or Definition.Name,
        Definition = Definition,
        Case = Case,
        Notes = {},
        Undo = {},
        Uses = {},
        Asserts = 0,
        Closed = false,

        Describe = Values.Describe,
        IsTemporary = TestFiles.IsTemporary,
        CanRemove = TestFiles.CanRemove,
        Clear = TestFiles.Clear,

        Equal = Check.Equal,
        Differs = Check.Differs,
        True = Check.True,
        False = Check.False,
        Type = Check.Type,
        OneOf = Check.OneOf,
        Near = Check.Near,
        Same = Check.Same,
        Contains = Check.Contains,
        Lacks = Check.Lacks,
        Rejects = Check.Rejects,
        Runs = Check.Runs,
        GivesNone = Check.GivesNone,
        Try = Check.Try,
        Fail = Check.Fail,

        Need = Check.Need,
        Find = Check.Find,
        Has = Check.Has,
        Skip = Check.Skip,
        Unproven = Check.Unproven,
        Note = Check.Note,

        Defer = Check.Defer,
        Connect = Check.Connect,
        Make = Check.Make,
        Path = Check.Path,
        Random = Check.Random,
        Until = Check.Until,
        Release = Check.Release,
    }
end

return Check

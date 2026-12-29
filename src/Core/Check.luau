local Env: {[string]: any} = Import("Core/Env")
local Values: {[string]: any} = Import("Core/Values")
local TestFiles: {[string]: any} = Import("Core/TestFiles")

local Check: {[string]: any} = {}

local StopText: string = "finalUNC stopped this check"
local CleanupLimit: number = 15
local Describe: (any) -> string = Values.Describe

Check.Describe = Values.Describe
Check.IsTemporary, Check.CanRemove, Check.Clear = TestFiles.IsTemporary, TestFiles.CanRemove, TestFiles.Clear

function Check.New(Definition: any, Case: any, Target: any, Name: string?): any
    return Env.NewObject(Check, {
        Target = Target,
        TargetName = Name or Definition.Name,
        Definition = Definition,
        Case = Case,
        Notes = {},
        Undo = {},
        Asserts = 0,
        Closed = false
    })
end

function Check:Fail(What: string, Expected: any, Got: any): never
    if not self.Failure and not self.SkipReason then
        self.Failure = {
            What = What,
            Expected = Expected,
            Got = Got
        }
    end

    error(StopText, 0)
end

function Check:Skip(Reason: string): never
    if not self.Failure and not self.SkipReason then
        self.SkipReason = Reason
    end

    error(StopText, 0)
end

function Check:Unproven(Reason: string): never
    self.NeedsLobby = not self.Failure and not self.SkipReason

    return self:Skip(Reason)
end

function Check:Note(Text: string): ()
    self.Notes[#self.Notes + 1] = Text
end

function Check:Defer(Action: () -> ()): ()
    if self.Closed then
        Env.Call(Action)
        return
    end

    self.Undo[#self.Undo + 1] = Action
end

function Check:Has(Path: string): any
    return Env.Resolve(Path)
end

function Check:Find(Name: string): any
    return (Env.Find(Name))
end

function Check:Need(Name: string): any
    local Found: any = Env.Find(Name)

    if Found == nil then
        self:Skip(`this check also needs {Name}, which this executor does not have`)
    end

    return Found
end

function Check:Equal(Got: any, Want: any, What: string): any
    self.Asserts += 1

    if not Values.AreEqual(Got, Want) then
        local Expected: string, Actual: string = Describe(Want), Describe(Got)

        self:Fail(What, Expected, Expected == Actual and `{Actual}, but not the same one` or Actual)
    end

    return Got
end

function Check:Differs(Got: any, Other: any, What: string): any
    self.Asserts += 1

    if Values.AreEqual(Got, Other) then
        self:Fail(What, `anything except {Describe(Other)}`, Describe(Got))
    end

    return Got
end

function Check:True(Got: any, What: string): ()
    self:Equal(Got, true, What)
end

function Check:False(Got: any, What: string): ()
    self:Equal(Got, false, What)
end

function Check:Type(Got: any, Want: string, What: string): any
    self.Asserts += 1

    local Kind: string = Values.TypeOf(Got)

    if Kind ~= Want then
        self:Fail(What, `a value of type {Want}`, `{Describe(Got)} (type {Kind})`)
    end

    return Got
end

function Check:OneOf(Got: any, Allowed: {any}, What: string): any
    self.Asserts += 1

    for _, v: any in Allowed do
        if Values.AreEqual(Got, v) then
            return Got
        end
    end

    local Names: {string} = {}

    for _, v: any in Allowed do
        table.insert(Names, Describe(v))
    end

    return self:Fail(What, `one of {table.concat(Names, ", ")}`, Describe(Got))
end

function Check:Near(Got: any, Want: number, Tolerance: number, What: string): any
    self.Asserts += 1

    if type(Got) ~= "number" or Got ~= Got or math.abs(Got - Want) > Tolerance then
        self:Fail(What, `{Describe(Want)}, plus or minus {Describe(Tolerance)}`, Describe(Got))
    end

    return Got
end

function Check:Same(Got: any, Want: any, What: string): any
    self.Asserts += 1

    local Where: string?, A: any, B: any = Values.Difference(Got, Want)

    if Where then
        self:Fail(`{What} (at {Where})`, Describe(B), Describe(A))
    end

    return Got
end

function Check:Contains(List: any, Value: any, What: string): any
    self:Type(List, "table", What)

    local Key: any = Values.Find(List, Value)

    if Key == nil then
        self:Fail(What, `a list that contains {Describe(Value)}`, `{Describe(List)} without it`)
    end

    return Key
end

function Check:Lacks(List: any, Value: any, What: string): ()
    self:Type(List, "table", What)

    if Values.Find(List, Value) ~= nil then
        self:Fail(What, `a list without {Describe(Value)}`, `{Describe(List)} that contains it`)
    end
end

local function StopIfDecided(self: any): ()
    if self.Failure or self.SkipReason then
        error(StopText, 0)
    end
end

local function ReadRejection(self: any, What: string, Success: boolean, ...: any): any
    StopIfDecided(self)

    if Success then
        local HasResult: boolean = select("#", ...) > 0

        self:Fail(What, "an error", HasResult and `no error, and it returned {Describe((...))}` or "no error and no return value")
    end

    return (...)
end

function Check:Rejects(What: string, Action: (...any) -> ...any, ...: any): any
    self.Asserts += 1

    if not Env.IsCallable(Action) then
        self:Fail(What, "a function to call", Describe(Action))
    end

    return ReadRejection(self, What, pcall(Action, ...))
end

local function ReadResults(self: any, What: string, Success: boolean, ...: any): ...any
    StopIfDecided(self)

    if not Success then
        self:Fail(What, "no error", `the error {Describe((...))}`)
    end

    return ...
end

function Check:Runs(What: string, Action: (...any) -> ...any, ...: any): ...any
    self.Asserts += 1

    return ReadResults(self, What, pcall(Action, ...))
end

function Check:Try(Action: (...any) -> ...any, ...: any): (boolean, ...any)
    self.Asserts += 1

    return pcall(Action, ...)
end

function Check:GivesNone(What: string, Action: (...any) -> ...any, ...: any): ()
    local Success: boolean, Result: any = pcall(Action, ...)

    if not Success then
        Result = nil
    end

    StopIfDecided(self)
    self:Equal(Result, nil, `the result of {What} (an error is also correct)`)
end

function Check:Connect(Signal: any, Listener: (...any) -> ...any): any
    local Connection: any = Signal:Connect(Listener)

    self:Defer(function()
        pcall(function()
            Connection:Disconnect()
        end)
    end)

    return Connection
end

function Check:Random(Length: number?): string
    return Values.RandomText(Length or 12)
end

function Check:Path(Extension: string?): string
    local Path: string = TestFiles.NewName(Extension)

    self:Defer(function()
        TestFiles.Clear(Path)
    end)

    return Path
end

function Check:Make(ClassName: string, Properties: {[string]: any}?): any
    local Object: any, Parent: any = Instance.new(ClassName), nil
    local Kind: string = Values.TypeOf(Object)

    if Kind ~= "Instance" then
        self:Fail(`the object that Instance.new("{ClassName}") made`, "an Instance of Roblox", `a {Kind} that imitates one`)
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

function Check:Until(Condition: () -> any, Seconds: number?): boolean
    return Env.Wait(Seconds or 3, Condition)
end

function Check:Release(): {string}
    self.Closed = true

    local Problems: {string} = {}

    for Position: number = #self.Undo, 1, -1 do
        local Success: boolean, Result: any = Env.Within(CleanupLimit, self.Undo[Position])

        if not Success then
            Problems[#Problems + 1] = type(Result) == "string" and Result or Describe(Result)
        end

        self.Undo[Position] = nil
    end

    return Problems
end

return Check
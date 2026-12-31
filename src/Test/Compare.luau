local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")
local Verdict = require("@finalUNC/Test/Verdict")

type Test = Types.TestBase
local Describe: (unknown) -> string = Values.Describe

local Compare = {}

function Compare.Equal<T>(self: Test, Got: T, Want: unknown, What: string): T
    self.Asserts += 1

    if not Values.AreEqual(Got, Want) then
        local Expected: string, Actual: string = Describe(Want), Describe(Got)

        self:Fail(What, Expected, Expected == Actual and `{Actual}, but not the same one` or Actual)
    end

    Verdict.Pass(self, What, Got)

    return Got
end

function Compare.Differs<T>(self: Test, Got: T, Other: unknown, What: string): T
    self.Asserts += 1

    if Values.AreEqual(Got, Other) then
        self:Fail(What, `anything except {Describe(Other)}`, Describe(Got))
    end

    Verdict.Pass(self, What, Got)

    return Got
end

function Compare.True(self: Test, Got: unknown, What: string): ()
    self:Equal(Got, true, What)
end

function Compare.False(self: Test, Got: unknown, What: string): ()
    self:Equal(Got, false, What)
end

function Compare.Type(self: Test, Got: any, Want: string, What: string): any
    self.Asserts += 1

    local Kind: string = Values.TypeOf(Got)

    if Kind ~= Want then
        self:Fail(What, `a value of type {Want}`, `{Describe(Got)} (type {Kind})`)
    end

    Verdict.Pass(self, `{What} is a {Want}`)

    return Got
end

function Compare.OneOf<T>(self: Test, Got: T, Allowed: { unknown }, What: string): T
    self.Asserts += 1

    for _, v: unknown in Allowed do
        if Values.AreEqual(Got, v) then
            Verdict.Pass(self, What, Got)
            return Got
        end
    end

    local Names: { string } = {}

    for _, v: unknown in Allowed do
        table.insert(Names, Describe(v))
    end

    return self:Fail(What, `one of {table.concat(Names, ", ")}`, Describe(Got))
end

function Compare.Near(self: Test, Got: unknown, Want: number, Tolerance: number, What: string): number
    self.Asserts += 1

    if type(Got) == "number" and math.abs(Got - Want) <= Tolerance then
        Verdict.Pass(self, What, Got)
        return Got
    end

    return self:Fail(What, `{Describe(Want)}, plus or minus {Describe(Tolerance)}`, Describe(Got))
end

function Compare.Same<T>(self: Test, Got: T, Want: unknown, What: string): T
    self.Asserts += 1

    local Where: string?, A: unknown, B: unknown = Values.Difference(Got, Want)

    if Where then
        self:Fail(`{What} (at {Where})`, Describe(B), Describe(A))
    end

    Verdict.Pass(self, What)

    return Got
end

function Compare.Contains(self: Test, List: unknown, Value: unknown, What: string): any
    local Key: unknown = Values.Find(self:Type(List, "table", What), Value)

    if Key == nil then
        self:Fail(What, `a list that contains {Describe(Value)}`, `{Describe(List)} without it`)
    end

    return Key
end

function Compare.Lacks(self: Test, List: unknown, Value: unknown, What: string): ()
    if Values.Find(self:Type(List, "table", What), Value) ~= nil then
        self:Fail(What, `a list without {Describe(Value)}`, `{Describe(List)} that contains it`)
    end
end

return Compare

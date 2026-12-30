local Env = require("@finalUNC/Shared/Env")
local Types = require("@finalUNC/Types")

type Test = Types.TestBase

local Lookup = {}

function Lookup.Has(self: Test, Path: string): any
    return Env.Resolve(Path)
end

function Lookup.Find(self: Test, Name: string): any
    self.Uses[Name] = true

    return (Env.Find(Name))
end

function Lookup.Need(self: Test, Name: string): any
    self.Uses[Name] = true

    local Found: any = Env.Find(Name)

    if Found == nil then
        self:Skip(`this check also needs {Name}, which this executor does not have`)
    end

    return Found
end

return Lookup

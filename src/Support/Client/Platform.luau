local Identity = require("@finalUNC/Support/Instances/Identity")
local Types = require("@finalUNC/Types")

local Platform = {}

function Platform.Read(): string?
    local Name: string? = nil

    Identity.Attempt(function(): ()
        Name = game:GetService("UserInputService"):GetPlatform().Name
    end)

    return Name
end

function Platform.IsMac(): boolean
    return Platform.Read() == "OSX"
end

function Platform.Need(Test: Types.TestBase, Names: { string }, Reason: string): ()
    local Name: string? = Platform.Read()

    if Name and not table.find(Names, Name) then
        Test:Skip(Reason)
    end
end

return Platform

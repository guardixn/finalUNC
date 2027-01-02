local InputCases = require("@finalUNC/Support/Input/InputCases")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"mouse1release">

local Definition: Types.Definition = {
    Name = "mouse1release",
    Category = "Input",
    Tier = "Standard",
    Device = "Computer",
    Lane = "Input",
    Timeout = 25,
    Purpose = "Lets the left mouse button go",
    Signature = "mouse1release(): ()",
    Cases = InputCases.ReleaseCases("mouse1"),
}

return Definition

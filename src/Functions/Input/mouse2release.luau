local InputCases = require("@finalUNC/Support/Input/InputCases")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"mouse2release">

local Definition: Types.Definition = {
    Name = "mouse2release",
    Category = "Input",
    Tier = "Standard",
    Device = "Computer",
    Lane = "Input",
    Timeout = 25,
    Purpose = "Lets the right mouse button go",
    Signature = "mouse2release(): ()",
    Cases = InputCases.ReleaseCases("mouse2"),
}

return Definition

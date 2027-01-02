local InputCases = require("@finalUNC/Support/Input/InputCases")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"keyrelease">

local Definition: Types.Definition = {
    Name = "keyrelease",
    Category = "Input",
    Tier = "Standard",
    Device = "Computer",
    Lane = "Input",
    Timeout = 25,
    Purpose = "Lets a key go that keypress holds down",
    Signature = "keyrelease(KeyCode: number): ()",
    Cases = InputCases.ReleaseCases("key"),
}

return Definition

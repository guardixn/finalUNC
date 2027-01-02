local InputCases = require("@finalUNC/Support/Input/InputCases")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"keyclick">

local Definition: Types.Definition = {
    Name = "keyclick",
    Category = "Input",
    Tier = "Standard",
    Device = "Computer",
    Aliases = { "keytap" },
    Lane = "Input",
    Timeout = 25,
    Purpose = "Presses a key and lets it go",
    Signature = "keyclick(KeyCode: number): ()",
    Cases = InputCases.ClickCases("key"),
}

return Definition

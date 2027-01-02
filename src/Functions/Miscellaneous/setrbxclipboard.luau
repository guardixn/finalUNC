local Clipboard = require("@finalUNC/Support/Input/Clipboard")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Test = Types.TestOf<"setrbxclipboard">

local function NewModel(): string
    return table.concat({
        '<roblox version="4"><Item class="Folder" referent="RBX0">',
        `<Properties><string name="Name">{Values.RandomName()}</string></Properties>`,
        "</Item></roblox>",
    })
end

local Definition: Types.Definition = {
    Name = "setrbxclipboard",
    Category = "Miscellaneous",
    Tier = "Standard",
    Device = "Computer",
    Aliases = { "set_rbx_clipboard" },
    Lane = "Input",
    Timeout = 25,
    Blind = "No function reads the clipboard of Roblox Studio. The check finds a function that fails, but it cannot prove that a paste in Studio works",
    Purpose = "Puts a Roblox model on the clipboard, so that the user can paste it in Roblox Studio",
    Signature = "setrbxclipboard(Data: string): ()",
    Cases = {
        {
            Name = "accepts a model",
            Level = "Core",
            Expect = "the text of an rbxmx file with one Folder raises no error, and the result is nothing or true",
            Fix = "Register the clipboard format of Roblox Studio with RegisterClipboardFormat, then store the bytes with SetClipboardData. A normal text (CF_UNICODETEXT) is not a model for Studio",
            Run = function(Test: Test)
                Clipboard.Need(Test)

                local Results = table.pack(Test:Runs("setrbxclipboard with a model", Test.Target, NewModel()))

                Test:True(Results[1] == nil or Results[1] == true, "the return value is nothing or true")
                Test:Skip(
                    "the call raised no error, but only a paste in Roblox Studio shows that the model is on the clipboard"
                )
            end,
        },
    },
}

return Definition

local Clipboard = require("@finalUNC/Support/Input/Clipboard")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"getclipboard">

local Definition: Types.Definition = {
    Name = "getclipboard",
    Category = "Miscellaneous",
    Tier = "Optional",
    Aliases = { "fromclipboard", "get_clipboard" },
    Lane = "Input",
    Timeout = 25,
    Purpose = "Returns the text that is on the clipboard of the computer",
    Signature = "getclipboard(): string?",
    Cases = {
        {
            Name = "returns the text on the clipboard",
            Level = "Core",
            Expect = "two texts from setclipboard come back, and Roblox reads the second one too, through UserInputService:GetPasteText or a paste into a TextBox",
            Fix = "Call OpenClipboard and GetClipboardData(CF_UNICODETEXT) for each call, then CloseClipboard. Do not return a stored copy of an old text. Return nil when the clipboard has no text",
            Run = Clipboard.CheckRoundTrip,
        },
        {
            Name = "reads letters of all languages",
            Level = "Strict",
            Expect = "accented, Cyrillic and Chinese letters and an emoji come back as the same UTF-8 bytes",
            Fix = "Read CF_UNICODETEXT and convert it with WideCharToMultiByte(CP_UTF8). CF_TEXT replaces letters that the code page of Windows does not have",
            Run = function(Test: Test)
                Clipboard.CheckCopy(
                    Test,
                    "\195\169 \208\191 \230\188\162 \240\159\152\128",
                    "the result has the same letters"
                )
            end,
        },
        {
            Name = "reads tabs and line breaks",
            Level = "Strict",
            Expect = "a text with a tab and a line break comes back, also when the line break is CR LF",
            Fix = "Return the text from GlobalLock without a filter for control characters",
            Run = function(Test: Test)
                Clipboard.CheckCopy(Test, "one\ttwo\nthree", "the result has the same tab and line break")
            end,
        },
        {
            Name = "reads a large text",
            Level = "Strict",
            Expect = "a text of 100000 bytes comes back complete",
            Fix = "Ask WideCharToMultiByte for the needed size first, and allocate that size. A buffer with a fixed size cuts the text",
            Run = function(Test: Test)
                Clipboard.CheckCopy(Test, string.rep(Test:Random(10), 10000), "the result has all 100000 bytes")
            end,
        },
    },
}

return Definition

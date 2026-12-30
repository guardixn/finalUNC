local Clipboard = require("@finalUNC/Support/Input/Clipboard")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Test = Types.TestOf<"setclipboard">

local Definition: Types.Definition = {
    Name = "setclipboard",
    Category = "Miscellaneous",
    Tier = "Standard",
    Aliases = { "toclipboard", "syn.write_clipboard" },
    Lane = "Input",
    Timeout = 25,
    Purpose = "Puts a text on the clipboard of the computer",
    Signature = "setclipboard(Text: string): ()",
    Cases = {
        {
            Name = "puts the text on the clipboard",
            Level = "Core",
            Expect = "getclipboard gives two texts back, and Roblox reads the second one too, through UserInputService:GetPasteText or a paste into a TextBox",
            Fix = "Call OpenClipboard, EmptyClipboard, SetClipboardData and CloseClipboard for each call. Without CloseClipboard, the next copy in every program fails. Try OpenClipboard again when another program holds the clipboard",
            Run = Clipboard.CheckRoundTrip,
        },
        {
            Name = "keeps letters of all languages",
            Level = "Strict",
            Expect = "accented, Cyrillic and Chinese letters and an emoji do not change",
            Fix = "Convert the UTF-8 text with MultiByteToWideChar(CP_UTF8) and store it as CF_UNICODETEXT. CF_TEXT uses the code page of Windows and loses these letters",
            Run = function(Test: Test)
                Clipboard.CheckCopy(
                    Test,
                    "\195\169 \208\191 \230\188\162 \240\159\152\128",
                    "the clipboard has the same letters"
                )
            end,
        },
        {
            Name = "keeps tabs and line breaks",
            Level = "Strict",
            Expect = "a text with a tab and a line break comes back, also when the line break is CR LF",
            Fix = "Copy the whole text with its length. Do not remove control characters",
            Run = function(Test: Test)
                Clipboard.CheckCopy(Test, "one\ttwo\nthree", "the clipboard has the same tab and line break")
            end,
        },
        {
            Name = "copies a large text",
            Level = "Strict",
            Expect = "a text of 100000 bytes comes back complete",
            Fix = "Allocate the memory with GlobalAlloc for the full UTF-16 length plus a zero character. A buffer with a fixed size cuts the text",
            Run = function(Test: Test)
                Clipboard.CheckCopy(Test, string.rep(Test:Random(10), 10000), "the clipboard has all 100000 bytes")
            end,
        },
        {
            Name = "handles a number",
            Level = "Strict",
            Expect = "a number raises an error, or its digits are on the clipboard",
            Fix = "Use luaL_checklstring to accept numbers, or luaL_tolstring to accept each value. Do not leave the clipboard empty without an error",
            Run = function(Test: Test)
                local Get, Set = Clipboard.Need(Test)
                local Before: string, Value: number = Test:Random(20), Values.RandomNumber()

                Test:True(
                    Clipboard.Copies(Test, Get, Set, Before, function(Text: string): boolean
                        return Text == Before
                    end),
                    "the clipboard has the text that was written first"
                )

                if not Test:Try(Set, Value) then
                    return
                end

                Test:True(
                    Test:Until(function(): boolean
                        return Get() == tostring(Value)
                    end, 2),
                    "the clipboard has the digits of the number"
                )
            end,
        },
    },
}

return Definition

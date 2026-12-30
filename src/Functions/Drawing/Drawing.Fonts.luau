local Drawing = require("@finalUNC/Support/Screen/Drawing")
local DrawnShapes = require("@finalUNC/Support/Screen/DrawnShapes")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Test = Types.TestOf<"Drawing.Fonts">

local Numbers: { [string]: number } = {
    UI = 0,
    System = 1,
    Plex = 2,
    Monospace = 3,
}

local Definition: Types.Definition = {
    Name = "Drawing.Fonts",
    Category = "Drawing",
    Tier = "Standard",
    Aliases = { "Drawing.Font" },
    Purpose = "Gives the font numbers for the Font property of a Text drawing",
    Signature = "Drawing.Fonts: {UI: number, System: number, Plex: number, Monospace: number}",
    Lane = "Drawing",
    IsValue = true,
    Cases = Proof.AfterEach(DrawnShapes.NeedProof, {
        {
            Name = "has the four font numbers",
            Level = "Core",
            Expect = "UI is 0, System is 1, Plex is 2 and Monospace is 3",
            Fix = "Set the four fields to 0, 1, 2 and 3. Scripts write these numbers directly, so a list that starts at 1 gives them the wrong font",
            Run = function(Test: Test)
                Test:OneOf(type(Test.Target), { "table", "userdata" }, "the type of Drawing.Fonts")

                for Name: string, Number: number in Numbers do
                    Test:Equal(Test.Target[Name], Number, `Drawing.Fonts.{Name}`)
                end
            end,
        },
        {
            Name = "a Text accepts each font",
            Level = "Core",
            Expect = "Font of a Text gives back each of the four numbers after it was written",
            Fix = "Let the Font setter accept 0 to 3 and store the number. A setter that limits the value to the fonts that did load gives back 0",
            Run = function(Test: Test)
                local Object = Drawing.New(Test, "Text")

                for Name: string in Numbers do
                    Object.Font = Test.Target[Name]
                    Test:Equal(Object.Font, Test.Target[Name], `Text.Font after a write of Drawing.Fonts.{Name}`)
                end
            end,
        },
        {
            Name = "Monospace gives each letter the same width",
            Level = "Strict",
            Timeout = 20,
            Expect = "WWWWWWWW and iiiiiiii have the same width in TextBounds with font 3",
            Fix = "Load a font such as Consolas or JetBrains Mono as number 3. Scripts use it for tables, and with another font the columns do not line up",
            Run = function(Test: Test)
                local Number: number = Test.Target.Monospace
                local Wide: number = Drawing.WidthOf(Test, Number, string.rep("W", 8))
                local Narrow: number = Drawing.WidthOf(Test, Number, string.rep("i", 8))

                Test:Near(Narrow, Wide, Wide * 0.05, "the width of iiiiiiii, compared with WWWWWWWW")
            end,
        },
        {
            Name = "each font can draw a Text",
            Level = "Strict",
            Timeout = 20,
            Expect = "a Text with each of the four fonts has a width above 0 in TextBounds",
            Fix = "Load a font file for each of the four numbers before the first frame. A number without a loaded font measures 0 and draws nothing",
            Run = function(Test: Test)
                for Name: string in Numbers do
                    local Object = Drawing.New(Test, "Text")

                    Object.Font = Test.Target[Name]
                    Object.Size = 16
                    Object.Text = Values.RandomName()

                    Test:True(
                        Drawing.Measure(Test, Object, function()
                            return Object.TextBounds.X > 0
                        end),
                        `TextBounds.X > 0 with Drawing.Fonts.{Name}`
                    )
                end
            end,
        },
        DrawnShapes.NewCase(),
    }),
}

return Definition

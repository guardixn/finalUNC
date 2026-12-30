local Drawing = require("@finalUNC/Support/Screen/Drawing")
local Env = require("@finalUNC/Shared/Env")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Question = require("@finalUNC/Support/Proof/Question")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Test = Types.TestOf<"DrawFont.Register">

local function Register(Test: Test, Glyphs: { { number } }?): ExecutorTypes.DrawFont
    local Font: ExecutorTypes.DrawFont? =
        Test:Runs("DrawFont.Register with a valid font", Test.Target, Drawing.Font(), {
            PixelSize = 18,
            Glyphs = Glyphs,
        })

    Test:OneOf(type(Font), { "table", "userdata" }, "the type of the font object")

    return Font or Test:Skip("there is no font object")
end

local NeedUser = Question.NeedUser("No script can see the letters, so only you can prove that this function works")

local Definition: Types.Definition = {
    Name = "DrawFont.Register",
    Category = "Drawing",
    Tier = "Optional",
    Purpose = "Loads a font from the bytes of a font file, for use in drawings",
    Signature = "DrawFont.Register(Data: string, Options: {PixelSize: number, Glyphs: {{number}}?}): DrawFont?",
    Blind = "A script cannot see the letters, so this function has a result only with the Prompt setting. Then you count the boxes that the font draws",
    Lane = "Drawing",
    Cases = Proof.AfterEach(NeedUser, {
        {
            Name = "makes a font from valid data",
            Level = "Core",
            Expect = "a small TrueType font gives a font object",
            Fix = "Pass the bytes and their length to the font loader. A font file contains zero bytes, so luaL_checkstring without the length cuts it",
            Run = function(Test: Test)
                Register(Test)
            end,
        },
        {
            Name = "gives nil for data that is not a font",
            Level = "Core",
            Expect = "plain text gives nil and raises no error",
            Fix = "Check the table directory of the file before you add it. ImGui can stop the process with an assert when the font data is invalid",
            Run = function(Test: Test)
                local Got = Test:Runs("DrawFont.Register with plain text", Test.Target, Values.RandomName(40), {
                    PixelSize = 18,
                })

                Test:Equal(Got, nil, "the return value for plain text")
            end,
        },
        {
            Name = "GetTextBounds measures text",
            Level = "Core",
            Expect = "GetTextBounds gives a Vector2, and 20 letters are wider than one letter",
            Fix = "Add the advance width of each glyph, scaled by Size / PixelSize, and return the sum as X",
            Run = function(Test: Test)
                local Font = Register(Test)
                local One = Font:GetTextBounds(18, "A")
                local Many = Font:GetTextBounds(18, string.rep("A", 20))

                Test:Type(One, "Vector2", "the size of one letter")
                Test:Type(Many, "Vector2", "the size of 20 letters")
                Test:True(One.X > 0, "the width of one letter > 0")
                Test:True(Many.X > One.X, "the width of 20 letters > the width of one letter")
            end,
        },
        {
            Name = "GetTextBounds follows the size",
            Level = "Strict",
            Expect = "the same letters are wider and higher at size 36 than at size 18",
            Fix = "Multiply the measured width and height by Size / PixelSize. The first argument is the size of the text, not the PixelSize of the font",
            Run = function(Test: Test)
                local Font = Register(Test)
                local Small, Large = Font:GetTextBounds(18, "AAAA"), Font:GetTextBounds(36, "AAAA")

                Test:True(Large.X > Small.X, "the width at size 36 > the width at size 18")
                Test:True(Large.Y > Small.Y, "the height at size 36 > the height at size 18")
            end,
        },
        {
            Name = "takes a list of glyphs",
            Level = "Strict",
            Expect = "Options.Glyphs with the code point of A gives a font that measures the letter A",
            Fix = "Read Glyphs as a list of lists of code points. Turn them into the glyph ranges of your font loader, which end with a 0",
            Run = function(Test: Test)
                local Font = Register(Test, { { 65 } })

                Test:True(Font:GetTextBounds(18, "A").X > 0, "the width of the letter A > 0")
            end,
        },
        {
            Name = "a missing PixelSize raises an error",
            Level = "Strict",
            Expect = "an options table without PixelSize raises an error",
            Fix = "Read PixelSize with lua_getfield and luaL_checknumber before you start to load. A size of 0 gives an empty font atlas",
            Run = function(Test: Test)
                Test:Rejects("DrawFont.Register without PixelSize", Test.Target, Drawing.Font(), {})
            end,
        },
        {
            Name = "a Text accepts the font",
            Level = "Strict",
            Timeout = 20,
            Expect = "a Text takes the font object in Font, and TextBounds then has a width above 0",
            Fix = "Let the Font setter accept a number and a DrawFont. Keep a reference to the font while a Text uses it",
            Run = function(Test: Test)
                local Font = Register(Test)
                local Object = Drawing.New(Test, "Text")

                Test:Runs("writing the font object to Text.Font", Env.NewIndex, Object, "Font", Font)

                Object.Size = 18
                Object.Text = "AAAA"

                Test:True(
                    Drawing.Measure(Test, Object, function()
                        return Object.TextBounds.X > 0
                    end),
                    "TextBounds.X > 0 with the new font"
                )
            end,
        },
        {
            Name = "you can see the letters of the font",
            Level = "Core",
            OptIn = "Prompt",
            Timeout = 80,
            Expect = "you count the boxes on the screen, because the letter A of this font is a white box",
            Fix = "Render the glyphs of the file into the font atlas and upload the new atlas texture. With the old texture, the text is invisible or has the letters of another font",
            Run = function(Test: Test)
                local Font, Object = Register(Test), Drawing.New(Test, "Text")
                local Amount: number, Choices: { string } =
                    Values.RandomNumber(3, 7), { "3", "4", "5", "6", "7", Question.None }

                if not pcall(Env.NewIndex, Object, "Font", Font) then
                    Test:Skip(
                        "a Text does not accept the font, so the font cannot be on the screen. See the check with this name"
                    )
                end

                local Text: string =
                    "How many white boxes do you see above this text? If you see letters or nothing, choose the last answer."
                local Asked = Question.Open(Test, Text, Choices, 40)

                Object.Text = string.rep("A ", Amount)
                Object.Size = 30
                Object.Position = Asked.Stage
                Object.Color = Color3.new(1, 1, 1)
                Object.Visible = true

                Test:Equal(Question.Wait(Test, Asked), tostring(Amount), "the number of boxes that you counted")
                Question.Remember(Test.Target, true)
            end,
        },
    }),
}

return Definition

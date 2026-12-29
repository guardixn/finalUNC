local Input = require("@finalUNC/Support/Input")
local Question = require("@finalUNC/Support/Question")
local Types = require("@finalUNC/Types")

local Clipboard = {}

local ControlKey: number, PasteKey: number = 0x11, 0x56
local LongestLetter: number = 4
local Proven: any = nil

function Clipboard.Need(Test: Types.Test): (any, any)
    local Get = Test:Need("getclipboard")
    local Set = Test:Need("setclipboard")
    local Marker: string = Test:Random(20)
    local Results = table.pack(pcall(Get, Marker))

    if Test.Definition.Name ~= "getclipboard" and (not Results[1] or Results.n == 1 or Results[2] == Marker) then
        Test:Skip("getclipboard does not work here, so nothing can show what is on the clipboard")
    end

    if not Results[1] then
        Test:Fail("a read of the clipboard", "text or nil", "an error")
    end

    if Results.n == 1 then
        Test:Fail("a read of the clipboard", "text or nil", "no return value")
    end

    if Results[2] == Marker then
        Test:Fail("a read of the clipboard", "the text of the clipboard", "the argument of the call")
    end

    if Results[2] == nil or Results[2] == "" then
        Test:Skip("the clipboard has no text, and an image could not be put back. Copy any text and run again")
    end

    if type(Results[2]) ~= "string" then
        Test:Fail("the type of the clipboard text", "string", typeof(Results[2]))
    end

    Test:Defer(function()
        Set(Results[2])
    end)

    return Get, Set
end

function Clipboard.Copies(Test: Types.Test, Get: any, Set: any, Value: any, Matches: (any) -> boolean): boolean
    for _ = 1, 2 do
        Test:Runs("the write to the clipboard", Set, Value)

        local Found: boolean = Test:Until(function()
            local Success: boolean, Text: any = pcall(Get)

            return Success and Matches(Text)
        end, 2)

        if Found then
            return true
        end
    end

    return false
end

local function AddTextBox(Test: Types.Test): any
    local Gui = Test:Make("ScreenGui", {
        Name = Test:Random(),
    })
    local Box = Test:Make("TextBox", {
        Size = UDim2.fromOffset(1, 1),
        BackgroundTransparency = 1,
        TextTransparency = 1,
        Text = "",
        Parent = Gui,
    })

    if not Question.Show(Gui, true) then
        Test:Skip("a paste needs a TextBox that the scripts of the game cannot read, and this executor has no gethui")
    end

    return Box
end

local function Paste(Session: any, Press: any, Release: any): string
    local Test: Types.Test, Box = Session.Test, AddTextBox(Session.Test)

    Test:Defer(function()
        pcall(Release, PasteKey)
        pcall(Release, ControlKey)
        Box:ReleaseFocus()
    end)
    Box:CaptureFocus()

    if not Test:Until(function()
        return Box:IsFocused()
    end, 1) then
        Test:Skip("a TextBox did not get the focus, so nothing could be pasted")
    end

    for _, v: { any } in { { Press, ControlKey }, { Press, PasteKey }, { Release, PasteKey }, { Release, ControlKey } } do
        Session:Send("a key of Control and V", v[1], v[2])
        task.wait()
    end

    Test:Until(function()
        return Box.Text ~= ""
    end, 1)

    local Text: string = Box.Text

    Box.Text = ""

    return Text
end

local function CheckPaste(Test: Types.Test, Text: string): ()
    local Press, Release = Test:Need("keypress"), Test:Need("keyrelease")

    Input.Run(Test, "Keys", {}, function(Session: any)
        local Pasted: string = Paste(Session, Press, Release)

        if #Pasted <= LongestLetter then
            Test:Skip(
                "Control and V from keypress paste nothing into a TextBox of Roblox, so nobody outside of the executor confirms the text"
            )
        end

        Test:True(Pasted == Text, "Control and V paste the text into a TextBox of Roblox")
    end)
end

function Clipboard.CheckCopy(Test: Types.Test, Text: string, What: string): ()
    local Get, Set = Clipboard.Need(Test)
    local Good: boolean = Clipboard.Copies(Test, Get, Set, Text, function(Value: any)
        return type(Value) == "string" and string.gsub(Value, "\r\n", "\n") == Text
    end)

    Test:True(Good, What)
end

function Clipboard.CheckRoundTrip(Test: Types.Test): ()
    local Text: string, Get, Set = "", Test:Need("getclipboard"), Test:Need("setclipboard")

    if Proven and Proven.Get == Get and Proven.Set == Set and Proven.Name ~= Test.Definition.Name then
        Proven = nil
        Test:True(true, "getclipboard gives the text that setclipboard wrote last")
        return
    end

    for _ = 1, 2 do
        Text = Test:Random(20)
        Clipboard.CheckCopy(Test, Text, "getclipboard gives the text that setclipboard wrote last")
    end

    CheckPaste(Test, Text)
    Proven = {
        Name = Test.Definition.Name,
        Get = Get,
        Set = Set,
    }
end

return Clipboard

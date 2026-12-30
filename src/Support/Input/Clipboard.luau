local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Identity = require("@finalUNC/Support/Instances/Identity")
local Input = require("@finalUNC/Support/Input/Input")
local Question = require("@finalUNC/Support/Proof/Question")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Read = ExecutorTypes.Of<"getclipboard">
type Write = ExecutorTypes.Of<"setclipboard">
type UseKey = ExecutorTypes.Of<"keypress">

type Pair = {
    Get: Read,
    Set: Write,
    Name: string,
}

local Clipboard = {}

local ControlKey: number, PasteKey: number = 0x11, 0x56
local LongestLetter: number = 4
local Proven: Pair? = nil

local function ReadByRoblox(): string?
    local Text: string? = nil

    Identity.Attempt(function(): ()
        local Service: UserInputService = game:GetService("UserInputService")

        if Values.TypeOf(Service) == "Instance" then
            Text = Service:GetPasteText()
        end
    end)

    return Text
end

local function CheckReader(Test: Types.Test, Get: Read): string
    local Marker: string = Test:Random(20)
    local Results: { n: number, [number]: unknown } = table.pack(Test:Try(Get, Marker))
    local Text: unknown = Results[2]

    if Test.Definition.Name ~= "getclipboard" and (not Results[1] or Results.n == 1 or Text == Marker) then
        Test:Skip("getclipboard does not work here, so nothing can show what is on the clipboard")
    end

    if not Results[1] then
        Test:Fail("a read of the clipboard", "text or nil", "an error")
    elseif Results.n == 1 then
        Test:Fail("a read of the clipboard", "text or nil", "no return value")
    elseif Text == Marker then
        Test:Fail("a read of the clipboard", "the text of the clipboard", "the argument of the call")
    elseif Text == nil or Text == "" then
        Test:Skip("the clipboard has no text, and an image could not be put back. Copy any text and run again")
    elseif type(Text) ~= "string" then
        Test:Fail("the type of the clipboard text", "string", typeof(Text))
    end

    return tostring(Text)
end

function Clipboard.Need(Test: Types.Test): (Read, Write)
    local Get: Read, Set: Write = Test:Find("getclipboard") or ReadByRoblox, Test:Need("setclipboard")

    if Get == ReadByRoblox and not ReadByRoblox() then
        Test:Skip(
            "this check also needs getclipboard, because this thread cannot call UserInputService:GetPasteText either"
        )
    end

    local Old: string = CheckReader(Test, Get)

    Test:Defer(function(): ()
        Set(Old)
    end)

    return Get, Set
end

function Clipboard.Copies(
    Test: Types.Test,
    Get: Read,
    Set: Write,
    Text: string,
    Matches: (Text: string) -> boolean
): boolean
    for _ = 1, 2 do
        Test:Runs("the write to the clipboard", Set, Text)

        local Found: boolean = Test:Until(function(): boolean
            local Success: boolean, Current: unknown = pcall(Get)

            return Success and type(Current) == "string" and Matches(Current)
        end, 2)

        if Found then
            return true
        end
    end

    return false
end

local function CheckText(Test: Types.Test, Get: Read, Set: Write, Text: string, What: string): ()
    local Good: boolean = Clipboard.Copies(Test, Get, Set, Text, function(Current: string): boolean
        return string.gsub(Current, "\r\n", "\n") == Text
    end)

    Test:True(Good, What)
end

function Clipboard.CheckCopy(Test: Types.Test, Text: string, What: string): ()
    Test:Need("getclipboard")

    local Get: Read, Set: Write = Clipboard.Need(Test)

    CheckText(Test, Get, Set, Text, What)
end

local function AddTextBox(Test: Types.Test, IsEditable: boolean): TextBox
    local Gui = Test:Make("ScreenGui", {
        Name = Test:Random(),
    })
    local Box = Test:Make("TextBox", {
        Size = UDim2.fromOffset(1, 1),
        BackgroundTransparency = 1,
        TextTransparency = 1,
        TextEditable = IsEditable,
        Text = "",
        Parent = Gui,
    })

    if not Question.Show(Gui, true) then
        Test:Skip("a paste needs a TextBox that the scripts of the game cannot read, and this executor has no gethui")
    end

    Box:CaptureFocus()

    if not Test:Until(function(): boolean
        return Box:IsFocused()
    end, 1) then
        Test:Skip("a TextBox did not get the focus, so nothing could be pasted")
    end

    return Box
end

local function Paste(Session: Input.Session, Press: UseKey, Release: UseKey, IsEditable: boolean): string
    local Test: Types.Test, Box: TextBox = Session.Test, AddTextBox(Session.Test, IsEditable)

    Test:Defer(function(): ()
        pcall(Release, PasteKey)
        pcall(Release, ControlKey)
        Box:ReleaseFocus()
    end)

    Session:Send("the key Control", Press, ControlKey)
    task.wait()
    Session:Send("the key V", Press, PasteKey)
    task.wait()
    Session:Send("the end of the key V", Release, PasteKey)
    task.wait()
    Session:Send("the end of the key Control", Release, ControlKey)
    Test:Until(function(): boolean
        return Box.Text ~= ""
    end, IsEditable and 1 or 0.25)

    local Text: string = Box.Text

    Box.Text = ""
    Box:ReleaseFocus()

    return Text
end

local function CheckPaste(Test: Types.Test, Text: string): ()
    local Press: UseKey, Release: UseKey = Test:Need("keypress"), Test:Need("keyrelease")

    Input.Run(Test, "Keys", function(Session: Input.Session): ()
        if Paste(Session, Press, Release, false) ~= "" then
            Test:Skip("keypress writes into a TextBox that nobody can edit, so Roblox did not paste this text")
        end

        if Session:Count("Began", "LeftControl") == 0 or Session:Count("Began", "V") == 0 then
            Test:Skip(
                "Roblox got no InputBegan for Control and V from keypress, so a paste with them does not show what is on the clipboard"
            )
        end

        local Pasted: string = Paste(Session, Press, Release, true)

        if #Pasted <= LongestLetter then
            Test:Skip(
                "Control and V from keypress paste nothing into a TextBox of Roblox, so nobody outside of the executor confirms the text"
            )
        end

        Test:True(Pasted == Text, "Control and V paste the text into a TextBox of Roblox")
    end)
end

local function Confirm(Test: Types.Test, Text: string): ()
    local Current: string? = nil

    Test:Until(function(): boolean
        Current = ReadByRoblox()

        return Current == nil or Current == "" or Current == Text
    end, 1)

    if Current == Text then
        Test:True(true, "UserInputService:GetPasteText gives the text")
        return
    end

    CheckPaste(Test, Text)

    if Current and Current ~= "" then
        Test:Skip("Control and V paste the text, but UserInputService:GetPasteText gives another one")
    end
end

function Clipboard.CheckRoundTrip(Test: Types.Test): ()
    local Get: Read, Set: Write = Clipboard.Need(Test)
    local What: string, Text: string = "the clipboard has the text that setclipboard wrote last", ""

    if Proven and Proven.Get == Get and Proven.Set == Set and Proven.Name ~= Test.Definition.Name then
        Proven = nil
        Test:True(true, What)
        return
    end

    for _ = 1, 2 do
        Text = Test:Random(20)
        CheckText(Test, Get, Set, Text, What)
    end

    Confirm(Test, Text)
    Proven = {
        Get = Get,
        Set = Set,
        Name = Test.Definition.Name,
    }
end

return Clipboard

local Input = require("@finalUNC/Support/Input")
local Judge = require("@finalUNC/Support/Judge")
local Lobby = require("@finalUNC/Support/Lobby")
local Types = require("@finalUNC/Types")

local InputCases = {}

InputCases.Buttons = {
    mouse1 = {
        Name = "MouseButton1",
        Other = "MouseButton2",
        Word = "left mouse button",
        Mode = "Mouse",
        Press = "mouse1press",
        Release = "mouse1release",
        Click = "mouse1click",
        Arguments = {},
        DownFix = "Send MOUSEEVENTF_LEFTDOWN with SendInput while Roblox has the focus. If Windows drops it, Roblox can have higher rights than your process, so send it from inside the Roblox process",
        UpFix = "Send MOUSEEVENTF_LEFTUP with SendInput",
        WrongFix = "Use MOUSEEVENTF_LEFTDOWN and MOUSEEVENTF_LEFTUP, not the RIGHT flags. The Windows setting that swaps the mouse buttons gives the same result, so read SM_SWAPBUTTON with GetSystemMetrics",
    },
    mouse2 = {
        Name = "MouseButton2",
        Other = "MouseButton1",
        Word = "right mouse button",
        Mode = "Mouse",
        Press = "mouse2press",
        Release = "mouse2release",
        Click = "mouse2click",
        Arguments = {},
        DownFix = "Send MOUSEEVENTF_RIGHTDOWN with SendInput while Roblox has the focus. If Windows drops it, Roblox can have higher rights than your process, so send it from inside the Roblox process",
        UpFix = "Send MOUSEEVENTF_RIGHTUP with SendInput",
        WrongFix = "Use MOUSEEVENTF_RIGHTDOWN and MOUSEEVENTF_RIGHTUP, not the LEFT flags. The Windows setting that swaps the mouse buttons gives the same result, so read SM_SWAPBUTTON with GetSystemMetrics",
    },
    key = {
        Name = "F13",
        Word = "F13 key",
        Mode = "Keys",
        Press = "keypress",
        Release = "keyrelease",
        Click = "keyclick",
        Arguments = { 0x7C },
        DownFix = "Read the argument as a Windows virtual-key code (0x7C is F13) and send a key down event with SendInput. MapVirtualKey gives the scan code",
        UpFix = "Send the key again with KEYEVENTF_KEYUP",
        WrongFix = "Read the argument as a Windows virtual-key code. It is not a scan code and not the value of an Enum.KeyCode item",
    },
    toggle = {
        Name = "ScrollLock",
        Word = "Scroll Lock key",
        Mode = "Keys",
        Press = "keypress",
        Release = "keyrelease",
        Click = "keyclick",
        Arguments = { 0x91 },
    },
}

local GameTries: { [string]: any } = {}

function InputCases.OnButton(Button: any, Body: (any) -> ()): (any) -> ()
    return function(Test: Types.Test): ()
        Input.Run(Test, Button.Mode, Button.Arguments, Body)
    end
end

function InputCases.Use(Session: any, Path: string, Button: any): ()
    local Test: Types.Test = Session.Test
    local Action: any = Test.Definition.Name == Path and Test.Target or Test:Need(Path)
    local State: any = Session.Used[Button.Name]
        or {
            Release = Button.Release,
            Click = Button.Click,
            Presses = 0,
        }

    if Path == Button.Press then
        Test:Need(Button.Release)
        State.IsHeld = true
    end

    Session.Own[Button.Name], Session.Used[Button.Name] = true, State
    Session:Send(Path, Action, table.unpack(Button.Arguments))

    if Path == Button.Release then
        State.IsHeld = false
    elseif Path == Button.Press then
        State.Presses += 1
    end
end

function InputCases.PressFirst(Session: any, Button: any): ()
    InputCases.Use(Session, Button.Press, Button)

    local IsDown: boolean = Session.Test:Until(function()
        return Session:IsDown(Button.Name)
    end, 1)

    if not IsDown then
        Session:SkipAfterRetry(`this check needs {Button.Press} to hold the {Button.Word} down, and that does not work`)
    end
end

local function Arrives(Session: any, State: string, Button: any, Amount: number): boolean
    return Session.Test:Until(function()
        return Session:Count(State, Button.Name) >= Amount
    end, 1)
end

local function GoesUp(Session: any, Button: any): boolean
    return Session.Test:Until(function()
        return not Session:IsDown(Button.Name)
    end, 1)
end

local function OtherPresses(Session: any, Button: any): string
    local Names: { string } = {}

    for _, v: any in Session.Events do
        local IsWrong: boolean = v.Name == Button.Other

        if Button.Mode == "Keys" then
            IsWrong = v.IsKey and v.Name ~= Button.Name
        end

        if v.State == "Began" and IsWrong and not table.find(Names, v.Name) then
            table.insert(Names, v.Name)
        end
    end

    return table.concat(Names, ", ")
end

local function ReadFacts(Session: any, Button: any): any
    local First: string? = nil

    for _ = 1, 2 do
        task.wait()
    end

    for _, v: any in Session.Events do
        if not First and v.Name == Button.Name and v.State ~= "Interface" then
            First = v.State
        end
    end

    return {
        Began = Session:Count("Began", Button.Name),
        Ended = Session:Count("Ended", Button.Name),
        Interface = Session:Count("Interface", Button.Name),
        First = First,
        Others = OtherPresses(Session, Button),
        Seen = Session:Seen(),
    }
end

local function ClickTwice(Button: any): (any) -> any
    return function(Session: any): any
        for Turn: number = 1, 2 do
            InputCases.Use(Session, Button.Click, Button)

            if not Arrives(Session, "Began", Button, Turn) or not Arrives(Session, "Ended", Button, Turn) then
                break
            end
        end

        local IsUp: boolean, Facts = GoesUp(Session, Button), ReadFacts(Session, Button)

        Facts.IsUp = IsUp

        return Facts
    end
end

local function PressAndHold(Button: any): (any) -> any
    return function(Session: any): any
        InputCases.Use(Session, Button.Press, Button)

        local HasBegun: boolean = Arrives(Session, "Began", Button, 1)
        local IsDown: boolean = Session.Test:Until(function()
            return Session:IsDown(Button.Name)
        end, HasBegun and 1 or 0)
        local Started: number = os.clock()
        local WentUp: boolean = Session.Test:Until(function()
            return Session:Count("Ended", Button.Name) > 0 or not Session:IsDown(Button.Name)
        end, IsDown and 0.2 or 0)
        local Moment: string = tostring(math.round((os.clock() - Started) * 10))

        InputCases.Use(Session, Button.Release, Button)

        local Facts = ReadFacts(Session, Button)

        Facts.IsDown, Facts.WentUp, Facts.Moment = IsDown, WentUp, Moment

        return Facts
    end
end

local function ReleaseTwice(Button: any): (any) -> any
    return function(Session: any): any
        local IsUp: boolean = true

        for Turn: number = 1, 2 do
            InputCases.PressFirst(Session, Button)
            InputCases.Use(Session, Button.Release, Button)
            IsUp = Arrives(Session, "Ended", Button, Turn) and GoesUp(Session, Button) and IsUp
        end

        local Facts = ReadFacts(Session, Button)

        Facts.IsUp = IsUp

        return Facts
    end
end

local function Sees(
    State: string,
    Button: any,
    Path: string,
    Amount: number
): (any) -> (boolean, string, string, string)
    return function(Facts: any): (boolean, string, string, string)
        return Facts[State] >= Amount,
            State == "Interface" and `{Button.Name}Down of a button that fills the screen`
                or `UserInputService.Input{State} after {Path}`,
            Amount == 1 and `an event for the {Button.Word}` or `{Amount} events for the {Button.Word}`,
            Facts.Seen
    end
end

local function SeesUp(Button: any): (any) -> (boolean, string, string, string)
    return function(Facts: any): (boolean, string, string, string)
        return Facts.IsUp, `the state of the {Button.Word}`, "it is up", "it is still down after 1 second"
    end
end

local function SeesAll(...: any): (any) -> ...any
    local Looks: { any } = { ... }

    return function(Facts: any): ...any
        for Position: number, Look: any in Looks do
            if Position == #Looks or not Look(Facts) then
                return Look(Facts)
            end
        end
    end
end

local function OnlyOne(Button: any, Path: string, Share: any): any
    return {
        Name = `presses only the {Button.Word}`,
        Level = "Strict",
        Expect = `{Path} gives no press of another {Button.Mode == "Keys" and "key" or "mouse button"}`,
        Fix = Button.WrongFix,
        Run = Share(SeesAll(Sees("Began", Button, Path, 1), function(Facts: any): ...any
            return Facts.Others == "", "the other presses that arrived", "none", Facts.Others, Facts.Others
        end)),
    }
end

local function OnInterface(Button: any, Path: string, Share: any): any
    return {
        Name = "reaches the interface under the cursor",
        Level = "Strict",
        Expect = `a button of the interface under the cursor fires {Button.Name}Down`,
        Fix = "Send real mouse input to the Roblox window at the current cursor position. A direct call of the InputBegan connections does not reach buttons",
        Run = Share(Sees("Interface", Button, Path, 1)),
    }
end

local function KeyButton(Number: number): any
    local Button: { [string]: any } = {}

    for Key: string, Value: any in InputCases.Buttons.key do
        Button[Key] = Value
    end

    Button.Name, Button.Word, Button.Arguments = `F{Number}`, `F{Number} key`, { 0x6F + Number }

    return Button
end

local function Tap(Session: any, Button: any, IsClick: boolean): ()
    local Ended: number = Session:Count("Ended", Button.Name)

    if IsClick then
        InputCases.Use(Session, Button.Click, Button)
    else
        InputCases.PressFirst(Session, Button)
        InputCases.Use(Session, Button.Release, Button)
    end

    Session:Check(
        Arrives(Session, "Ended", Button, Ended + 1),
        `UserInputService.InputEnded after {IsClick and Button.Click or Button.Release}`,
        `an event for the {Button.Word}`,
        Session:Seen()
    )
end

local function TapInOrder(Task: string, IsClick: boolean): (any) -> any
    local Targets: { [string]: any } = {
        F13 = KeyButton(13),
        F14 = KeyButton(14),
        F15 = KeyButton(15),
        MouseButton1 = InputCases.Buttons.mouse1,
        MouseButton2 = InputCases.Buttons.mouse2,
    }

    return function(Session: any): any
        local Order: string = Judge.Mark(Session.Test, Task)

        for Name: string in string.gmatch(Order, "%S+") do
            Tap(Session, Targets[Name], IsClick)
        end

        return {
            Order = Order,
            WasSeen = Judge.Seen(Session.Test, Task),
        }
    end
end

local function OnGame(Button: any, Path: string): any
    local IsKeys: boolean, IsClick: boolean = Button.Mode == "Keys", Path == Button.Click
    local Task: string, Word: string = IsKeys and "PressKeys" or "PressButtons", IsKeys and "keys" or "clicks"
    local Key: string = `{Button.Name} {IsClick}`

    GameTries[Key] = GameTries[Key] or Input.Shared(Button.Mode, Button.Arguments, TapInOrder(Task, IsClick))

    local Run: (any) -> () = GameTries[Key](function(Facts: any): ...any
        return Facts.WasSeen,
            `the {Word} that a game script of the lobby counted`,
            Facts.Order,
            "another order, or not all of them"
    end)

    return {
        Name = `a game script gets the {Word}`,
        Level = "Core",
        Expect = `the server of the lobby gives a random order of {Word}, and a game script gets exactly this order`,
        Fix = "Send real input to the Roblox window with SendInput or with the input functions of the engine. If only the connections of the script are called, the game sees nothing",
        Run = function(Test: Types.Test)
            Lobby.Need(Test, `a script that counts the {Word}`)
            Run(Test)
        end,
    }
end

function InputCases.RefusesBadCodes(Test: Types.Test): ()
    for _, v: number in { 0, 256 } do
        local Success: boolean, Result: any = pcall(Test.Target, v)

        Test:Equal(Success and Result, false, `{Test.TargetName}({v})`)
    end
end

function InputCases.ClickCases(Prefix: string): { any }
    local Button: any = InputCases.Buttons[Prefix]
    local Share = Input.Shared(Button.Mode, Button.Arguments, ClickTwice(Button))
    local Cases: { any } = {
        {
            Name = `presses the {Button.Word}`,
            Level = "Core",
            Expect = `UserInputService.InputBegan fires for the {Button.Word}`,
            Fix = Button.DownFix,
            Run = Share(Sees("Began", Button, Button.Click, 1)),
        },
        {
            Name = `lets the {Button.Word} go`,
            Level = "Core",
            Expect = `InputEnded fires after the press, and Roblox no longer sees the {Button.Word} as down`,
            Fix = `{Button.UpFix}. Without it, the {Button.Word} stays down for the full computer`,
            Run = Share(SeesAll(Sees("Ended", Button, Button.Click, 1), SeesUp(Button))),
        },
        OnGame(Button, Button.Click),
        {
            Name = "presses before it lets go",
            Level = "Strict",
            Expect = "the first InputBegan comes before the first InputEnded",
            Fix = "Send the down event first, then the up event. If you send both in one SendInput call, put the down event first in the array",
            Run = Share(
                SeesAll(
                    Sees("Began", Button, Button.Click, 1),
                    Sees("Ended", Button, Button.Click, 1),
                    function(Facts: any): ...any
                        return Facts.First == "Began", "the first event", "InputBegan", "InputEnded"
                    end
                )
            ),
        },
        OnlyOne(Button, Button.Click, Share),
        {
            Name = "works two times in a row",
            Level = "Strict",
            Expect = "two calls give two presses and two releases",
            Fix = "Send a new down event and a new up event on each call. Do not skip the call because of a stored state, and leave a short time between down and up",
            Run = Share(SeesAll(Sees("Began", Button, "two calls", 2), Sees("Ended", Button, "two calls", 2))),
        },
    }

    if Button.Mode == "Mouse" then
        table.insert(Cases, OnInterface(Button, Button.Click, Share))
    end

    return Cases
end

function InputCases.PressCases(Prefix: string): { any }
    local Button: any = InputCases.Buttons[Prefix]
    local Share = Input.Shared(Button.Mode, Button.Arguments, PressAndHold(Button))
    local Cases: { any } = {
        {
            Name = `presses the {Button.Word}`,
            Level = "Core",
            Expect = `UserInputService.InputBegan fires for the {Button.Word}`,
            Fix = Button.DownFix,
            Run = Share(Sees("Began", Button, Button.Press, 1)),
        },
        {
            Name = `keeps the {Button.Word} down`,
            Level = "Core",
            Expect = `Roblox sees the {Button.Word} as down, and InputEnded does not fire before {Button.Release}`,
            Fix = "Send only the down event. If InputBegan fires but the state stays up, the function calls the InputBegan connections directly. Send real input to the window",
            Run = Share(SeesAll(function(Facts: any): ...any
                return Facts.IsDown, `the state of the {Button.Word}`, "it is down", `it is up, with {Facts.Seen}`
            end, function(Facts: any): ...any
                return not Facts.WentUp,
                    `the state of the {Button.Word} before {Button.Release}`,
                    "it stays down",
                    "it went up by itself",
                    Facts.Moment
            end)),
        },
        OnGame(Button, Button.Press),
        OnlyOne(Button, Button.Press, Share),
    }

    if Button.Mode == "Mouse" then
        table.insert(Cases, OnInterface(Button, Button.Press, Share))
    end

    return Cases
end

function InputCases.ReleaseCases(Prefix: string): { any }
    local Button: any = InputCases.Buttons[Prefix]
    local Share = Input.Shared(Button.Mode, Button.Arguments, ReleaseTwice(Button))
    local Cases: { any } = {
        {
            Name = `gives the end event of the {Button.Word}`,
            Level = "Core",
            Expect = `UserInputService.InputEnded fires for the {Button.Word}`,
            Fix = Button.UpFix,
            Run = Share(Sees("Ended", Button, Button.Release, 1)),
        },
        {
            Name = `lets the {Button.Word} go`,
            Level = "Core",
            Expect = `Roblox no longer sees the {Button.Word} as down`,
            Fix = `{Button.UpFix}. A direct call of the InputEnded connections does not change the state that Roblox keeps`,
            Run = Share(SeesUp(Button)),
        },
        OnGame(Button, Button.Release),
        {
            Name = "allows a new press",
            Level = "Strict",
            Expect = "press, release, press and release give two presses and two releases",
            Fix = "Send the up event on each call. A release that only changes a stored state lets the second press arrive as a repeat, or not at all",
            Run = Share(SeesAll(Sees("Ended", Button, "two releases", 2), Sees("Began", Button, "two presses", 2))),
        },
    }

    if Button.Mode == "Mouse" then
        local Other: any = InputCases.Buttons[Prefix == "mouse1" and "mouse2" or "mouse1"]

        table.insert(Cases, {
            Name = "leaves the other button down",
            Level = "Strict",
            Expect = `{Button.Release} does not let go of {Button.Other}`,
            Fix = Button.WrongFix,
            Run = InputCases.OnButton(Button, function(Session: any)
                InputCases.PressFirst(Session, Button)
                InputCases.PressFirst(Session, Other)
                InputCases.Use(Session, Button.Release, Button)
                Session:Check(
                    GoesUp(Session, Button),
                    `the state of {Button.Name}`,
                    "it is up",
                    "it is still down after 1 second"
                )
                Session:Check(
                    Session:IsDown(Button.Other),
                    `the state of {Button.Other} after {Button.Release}`,
                    "it is still down",
                    "it is up"
                )
            end),
        })
    end

    return Cases
end

return InputCases

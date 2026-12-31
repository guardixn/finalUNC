local Input = require("@finalUNC/Support/Input/Input")
local InputSession = require("@finalUNC/Support/Input/InputSession")
local Judge = require("@finalUNC/Support/Proof/Judge")
local Lobby = require("@finalUNC/Support/Proof/Lobby")
local Types = require("@finalUNC/Types")

type Session = Input.Session
type Run = (Test: Types.Test) -> ()
type Look = (Found: Facts) -> Input.Finding
type Share = (Look: Look) -> Run
type Task = "PressKeys" | "PressButtons"

type Press = "keypress" | "mouse1press" | "mouse2press"
type Release = "keyrelease" | "mouse1release" | "mouse2release"
type Click = "keyclick" | "mouse1click" | "mouse2click"

export type Button = {
    Name: string,
    Other: string?,
    Word: string,
    Mode: Input.Mode,
    Press: Press,
    Release: Release,
    Click: Click,
    Arguments: { number },
    DownFix: string,
    UpFix: string,
    WrongFix: string,
}

type Facts = {
    Amounts: { [string]: number },
    First: string?,
    Others: string,
    Seen: string,
    IsUp: boolean,
    IsDown: boolean,
    WentUp: boolean,
    Moment: string,
    Distance: number,
}

type Order = {
    Text: string,
    WasSeen: boolean,
}

local InputCases = {}

local function NewKey(Name: string, Word: string, Code: number): Button
    return {
        Name = Name,
        Word = `{Word} key`,
        Mode = "Keys",
        Press = "keypress",
        Release = "keyrelease",
        Click = "keyclick",
        Arguments = { Code },
        DownFix = "Read the argument as a Windows virtual-key code (0x7C is F13) and send a key down event with SendInput. MapVirtualKey gives the scan code",
        UpFix = "Send the key again with KEYEVENTF_KEYUP",
        WrongFix = "Read the argument as a Windows virtual-key code. It is not a scan code and not the value of an Enum.KeyCode item",
    }
end

local Left: Button = {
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
}

local Right: Button = {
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
}

InputCases.Buttons = {
    mouse1 = Left,
    mouse2 = Right,
    key = NewKey("F13", "F13", 0x7C),
    toggle = NewKey("ScrollLock", "Scroll Lock", 0x91),
}

local Targets: { [string]: Button } = {
    F13 = InputCases.Buttons.key,
    F14 = NewKey("F14", "F14", 0x7D),
    F15 = NewKey("F15", "F15", 0x7E),
    MouseButton1 = Left,
    MouseButton2 = Right,
}

local GameTries: { [string]: (Look: (Found: Order) -> Input.Finding) -> Run } = {}

function InputCases.OnButton(Button: Button, Body: (Session: Session) -> ()): Run
    return function(Test: Types.Test): ()
        Input.Run(Test, Button.Mode, Body)
    end
end

function InputCases.Use(Session: Session, Path: Press | Release | Click, Button: Button): ()
    local Test: Types.Test = Session.Test
    local Action = Test.Definition.Name == Path and Test.Target or Test:Need(Path)
    local State: InputSession.Held = Session.Used[Button.Name]
        or {
            Release = Button.Release,
            Click = Button.Click,
            Arguments = Button.Arguments,
            Presses = 0,
            IsHeld = false,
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

function InputCases.PressFirst(Session: Session, Button: Button): ()
    InputCases.Use(Session, Button.Press, Button)

    local IsDown: boolean = Session.Test:Until(function(): boolean
        return Session:IsDown(Button.Name)
    end, 1)

    if not IsDown then
        Session:SkipAfterRetry(`this check needs {Button.Press} to hold the {Button.Word} down, and that does not work`)
    end
end

local function Arrives(Session: Session, State: "Began" | "Ended", Button: Button, Amount: number): boolean
    return Session.Test:Until(function(): boolean
        return Session:Count(State, Button.Name) >= Amount
    end, 1)
end

local function OtherPresses(Session: Session, Button: Button): string
    local Names: { string } = {}

    for _, v: InputSession.Event in Session.Events do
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

local function FirstEvent(Session: Session, Button: Button): string?
    for _, v: InputSession.Event in Session.Events do
        if v.Name == Button.Name and v.State ~= "Interface" then
            return v.State
        end
    end

    return nil
end

local function FarthestEvent(Session: Session, Button: Button): number
    local Distance: number = 0

    for _, v: InputSession.Event in Session.Events do
        if v.Name == Button.Name then
            Distance = math.max(Distance, v.Distance)
        end
    end

    return Distance
end

local function ReadFacts(Session: Session, Button: Button): Facts
    local Amounts: { [string]: number } = {}

    for _ = 1, 2 do
        task.wait()
    end

    for _, v: string in { "Began", "Ended", "Interface" } do
        Amounts[v] = Session:Count(v, Button.Name)
    end

    return {
        Amounts = Amounts,
        First = FirstEvent(Session, Button),
        Others = OtherPresses(Session, Button),
        Seen = Session:Seen(),
        IsUp = not Session:IsDown(Button.Name),
        IsDown = false,
        WentUp = false,
        Moment = "",
        Distance = FarthestEvent(Session, Button),
    }
end

local function ClickTwice(Button: Button): (Session: Session) -> Facts
    return function(Session: Session): Facts
        for Turn: number = 1, 2 do
            InputCases.Use(Session, Button.Click, Button)

            if not Arrives(Session, "Began", Button, Turn) or not Arrives(Session, "Ended", Button, Turn) then
                break
            end
        end

        Session:GoesUp(Button.Name, 1)

        return ReadFacts(Session, Button)
    end
end

local function PressAndHold(Button: Button): (Session: Session) -> Facts
    return function(Session: Session): Facts
        InputCases.Use(Session, Button.Press, Button)

        local HasBegun: boolean = Arrives(Session, "Began", Button, 1)
        local IsDown: boolean = Session.Test:Until(function(): boolean
            return Session:IsDown(Button.Name)
        end, HasBegun and 1 or 0)
        local Started: number = os.clock()
        local WentUp: boolean = Session.Test:Until(function(): boolean
            return Session:Count("Ended", Button.Name) > 0 or not Session:IsDown(Button.Name)
        end, IsDown and 0.2 or 0)
        local Moment: string = tostring(math.round((os.clock() - Started) * 10))

        InputCases.Use(Session, Button.Release, Button)

        local Facts: Facts = ReadFacts(Session, Button)

        Facts.IsDown, Facts.WentUp, Facts.Moment = IsDown, WentUp, Moment

        return Facts
    end
end

local function ReleaseTwice(Button: Button): (Session: Session) -> Facts
    return function(Session: Session): Facts
        local IsUp: boolean = true

        for Turn: number = 1, 2 do
            InputCases.PressFirst(Session, Button)
            InputCases.Use(Session, Button.Release, Button)
            IsUp = Arrives(Session, "Ended", Button, Turn) and Session:GoesUp(Button.Name, 1) and IsUp
        end

        local Facts: Facts = ReadFacts(Session, Button)

        Facts.IsUp = IsUp

        return Facts
    end
end

local function Sees(State: "Began" | "Ended" | "Interface", Button: Button, Path: string, Amount: number): Look
    local What: string = `UserInputService.Input{State} after {Path}`

    if State == "Interface" then
        What = `{Button.Name}Down of a button that fills the screen`
    end

    return function(Facts: Facts): Input.Finding
        return {
            Passed = Facts.Amounts[State] >= Amount,
            What = What,
            Expected = Amount == 1 and `an event for the {Button.Word}` or `{Amount} events for the {Button.Word}`,
            Got = Facts.Seen,
        }
    end
end

local function SeesUp(Button: Button): Look
    return function(Facts: Facts): Input.Finding
        return {
            Passed = Facts.IsUp,
            What = `the state of the {Button.Word}`,
            Expected = "it is up",
            Got = "it is still down after 1 second",
        }
    end
end

local function SeesDown(Button: Button): Look
    return function(Facts: Facts): Input.Finding
        return {
            Passed = Facts.IsDown,
            What = `the state of the {Button.Word}`,
            Expected = "it is down",
            Got = `it is up, with {Facts.Seen}`,
        }
    end
end

local function StaysDown(Button: Button): Look
    return function(Facts: Facts): Input.Finding
        return {
            Passed = not Facts.WentUp,
            What = `the state of the {Button.Word} before {Button.Release}`,
            Expected = "it stays down",
            Got = "it went up by itself",
            Sample = Facts.Moment,
        }
    end
end

local function BeginsFirst(Facts: Facts): Input.Finding
    return {
        Passed = Facts.First == "Began",
        What = "the first event",
        Expected = "InputBegan",
        Got = "InputEnded",
    }
end

local function HasNoOther(Facts: Facts): Input.Finding
    return {
        Passed = Facts.Others == "",
        What = "the other presses that arrived",
        Expected = "none",
        Got = Facts.Others,
        Sample = Facts.Others,
    }
end

local function SeesAll(Looks: { Look }): Look
    return function(Facts: Facts): Input.Finding
        for Position: number = 1, #Looks - 1 do
            local Finding: Input.Finding = Looks[Position](Facts)

            if not Finding.Passed then
                return Finding
            end
        end

        return Looks[#Looks](Facts)
    end
end

local function OnlyOne(Button: Button, Path: string, Share: Share): Types.Case
    return {
        Name = `presses only the {Button.Word}`,
        Level = "Strict",
        Expect = `{Path} gives no press of another {Button.Mode == "Keys" and "key" or "mouse button"}`,
        Fix = Button.WrongFix,
        Run = Share(SeesAll({ Sees("Began", Button, Path, 1), HasNoOther })),
    }
end

local function IsAtCursor(Facts: Facts): Input.Finding
    return {
        Passed = Facts.Distance <= 4,
        What = "the position of the click",
        Expected = "the position of the cursor",
        Got = `a place {math.round(Facts.Distance)} pixels away`,
    }
end

local function OnInterface(Button: Button, Path: string, Share: Share): Types.Case
    return {
        Name = "reaches the interface under the cursor",
        Level = "Strict",
        Expect = `a button of the interface under the cursor fires {Button.Name}Down`,
        Fix = "Send real mouse input to the Roblox window at the current cursor position. A direct call of the InputBegan connections does not reach buttons",
        Run = Share(SeesAll({ Sees("Interface", Button, Path, 1), IsAtCursor })),
    }
end

local function Tap(Session: Session, Button: Button, IsClick: boolean): ()
    local Ended: number = Session:Count("Ended", Button.Name)

    if IsClick then
        InputCases.Use(Session, Button.Click, Button)
    else
        InputCases.PressFirst(Session, Button)
        InputCases.Use(Session, Button.Release, Button)
    end

    local Path: string = IsClick and Button.Click or Button.Release
    local HasEnded: boolean = Arrives(Session, "Ended", Button, Ended + 1)

    if not HasEnded and IsClick and Path ~= Session.Test.Definition.Name then
        Session:SkipAfterRetry(`this check also needs {Path}, and that does not work`)
    end

    Session:Check({
        Passed = HasEnded,
        What = `UserInputService.InputEnded after {Path}`,
        Expected = `an event for the {Button.Word}`,
        Got = Session:Seen(),
    })
end

local function TapInOrder(Task: Task, IsClick: boolean): (Session: Session) -> Order
    return function(Session: Session): Order
        local Order: string = Judge.Mark(Session.Test, Task)

        for _ = 1, 9 do
            if Task == "PressKeys" or string.find(Order, Left.Name) and string.find(Order, Right.Name) then
                break
            end

            Order = Judge.Mark(Session.Test, Task)
        end

        for Name: string in string.gmatch(Order, "%S+") do
            Tap(Session, Targets[Name], IsClick)
        end

        return {
            Text = Order,
            WasSeen = Judge.Seen(Session.Test, Task),
        }
    end
end

local function OnGame(Button: Button, Path: string): Types.Case
    local IsClick: boolean, Task: Task, Word: string = Path == Button.Click, "PressButtons", "clicks"

    if Button.Mode == "Keys" then
        Task, Word = "PressKeys", "keys"
    end

    local Key: string = `{Task} {IsClick}`

    GameTries[Key] = GameTries[Key] or Input.Shared(Button.Mode, TapInOrder(Task, IsClick))

    local Run: Run = GameTries[Key](function(Order: Order): Input.Finding
        return {
            Passed = Order.WasSeen,
            What = `the {Word} that a game script of the lobby counted`,
            Expected = Order.Text,
            Got = "another order, or not all of them",
        }
    end)

    return {
        Name = `a game script gets the {Word}`,
        Level = "Core",
        Expect = `the server of the lobby gives a random order of {Word}, and a game script gets exactly this order`,
        Fix = "Send real input to the Roblox window with SendInput or with the input functions of the engine. If only the connections of the script are called, the game sees nothing",
        Run = function(Test: Types.Test): ()
            Lobby.Need(Test, `a script that counts the {Word}`)
            Run(Test)
        end,
    }
end

local function LeavesOther(Button: Button, Other: Button): Types.Case
    return {
        Name = "leaves the other button down",
        Level = "Strict",
        Expect = `{Button.Release} does not let go of {Other.Name}`,
        Fix = Button.WrongFix,
        Run = InputCases.OnButton(Button, function(Session: Session): ()
            InputCases.PressFirst(Session, Button)
            InputCases.PressFirst(Session, Other)
            InputCases.Use(Session, Button.Release, Button)
            Session:Check({
                Passed = Session:GoesUp(Button.Name, 1),
                What = `the state of {Button.Name}`,
                Expected = "it is up",
                Got = "it is still down after 1 second",
            })
            Session:Check({
                Passed = Session:IsDown(Other.Name),
                What = `the state of {Other.Name} after {Button.Release}`,
                Expected = "it is still down",
                Got = "it is up",
            })
        end),
    }
end

function InputCases.RefusesBadCodes(Test: Types.Test): ()
    for _, v: number in { 0, 256 } do
        local Success: boolean, Result: unknown = pcall(Test.Target, v)

        Test:Equal(Success and Result, false, `{Test.TargetName}({v})`)
    end
end

function InputCases.ClickCases(Prefix: "key" | "mouse1" | "mouse2"): { Types.Case }
    local Button: Button = InputCases.Buttons[Prefix]
    local Share: Share = Input.Shared(Button.Mode, ClickTwice(Button))
    local Cases: { Types.Case } = {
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
            Run = Share(SeesAll({ Sees("Ended", Button, Button.Click, 1), SeesUp(Button) })),
        },
        OnGame(Button, Button.Click),
        {
            Name = "presses before it lets go",
            Level = "Strict",
            Expect = "the first InputBegan comes before the first InputEnded",
            Fix = "Send the down event first, then the up event. If you send both in one SendInput call, put the down event first in the array",
            Run = Share(SeesAll({
                Sees("Began", Button, Button.Click, 1),
                Sees("Ended", Button, Button.Click, 1),
                BeginsFirst,
            })),
        },
        OnlyOne(Button, Button.Click, Share),
        {
            Name = "works two times in a row",
            Level = "Strict",
            Expect = "two calls give two presses and two releases",
            Fix = "Send a new down event and a new up event on each call. Do not skip the call because of a stored state, and leave a short time between down and up",
            Run = Share(SeesAll({ Sees("Began", Button, "two calls", 2), Sees("Ended", Button, "two calls", 2) })),
        },
    }

    if Button.Mode == "Mouse" then
        table.insert(Cases, OnInterface(Button, Button.Click, Share))
    end

    return Cases
end

function InputCases.PressCases(Prefix: "key" | "mouse1" | "mouse2"): { Types.Case }
    local Button: Button = InputCases.Buttons[Prefix]
    local Share: Share = Input.Shared(Button.Mode, PressAndHold(Button))
    local Cases: { Types.Case } = {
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
            Run = Share(SeesAll({ SeesDown(Button), StaysDown(Button) })),
        },
        OnGame(Button, Button.Press),
        OnlyOne(Button, Button.Press, Share),
    }

    if Button.Mode == "Mouse" then
        table.insert(Cases, OnInterface(Button, Button.Press, Share))
    end

    return Cases
end

function InputCases.ReleaseCases(Prefix: "key" | "mouse1" | "mouse2"): { Types.Case }
    local Button: Button = InputCases.Buttons[Prefix]
    local Share: Share = Input.Shared(Button.Mode, ReleaseTwice(Button))
    local Cases: { Types.Case } = {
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
            Run = Share(SeesAll({ Sees("Ended", Button, "two releases", 2), Sees("Began", Button, "two presses", 2) })),
        },
    }

    if Button.Mode == "Mouse" then
        table.insert(Cases, LeavesOther(Button, Prefix == "mouse1" and Right or Left))
    end

    return Cases
end

return InputCases

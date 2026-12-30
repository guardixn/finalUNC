local Input = require("@finalUNC/Support/Input/Input")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"mousescroll">

type Turned = {
    Total: number,
    Up: number,
    Down: number,
    Seen: string,
}

type Turns = {
    Up: Turned,
    Down: Turned,
    Far: Turned,
}

local Balance: number = 0

local function TurnBack(Session: Input.Session): ()
    local Events: number = Session:Count("Turned", "MouseWheel")

    if Balance == 0 or not Session:IsReady() then
        return
    end

    pcall(Session.Test.Target, -Balance)
    Session.Test:Until(function(): boolean
        return Session:Count("Turned", "MouseWheel") > Events
    end, 0.5)
end

local function Turn(Session: Input.Session, Amount: number): Turned
    local Events: number, First: number = Session:Count("Turned", "MouseWheel"), #Session.Events + 1
    local Result: Turned = {
        Total = 0,
        Up = 0,
        Down = 0,
        Seen = "",
    }

    Session:Send("mousescroll", Session.Test.Target, Amount)
    Balance += Amount
    Session.Test:Until(function(): boolean
        return Session:Count("Turned", "MouseWheel") > Events and os.clock() - Session.LastInput > 0.1
    end, 1)

    for Position: number = First, #Session.Events do
        local Turned: number = Session.Events[Position].Amount

        Result.Total += Turned
        Result.Up += Turned > 0 and 1 or 0
        Result.Down += Turned < 0 and 1 or 0
    end

    Result.Seen = Session:Seen()

    return Result
end

local Share = Input.Shared("Mouse", function(Session: Input.Session): Turns
    if not Session.Own.MouseWheel then
        Session.Own.MouseWheel, Balance = true, 0
        Session.Test:Defer(function(): ()
            TurnBack(Session)
        end)
    end

    return {
        Up = Turn(Session, 120),
        Down = Turn(Session, -120),
        Far = Turn(Session, 240),
    }
end)

local function ExpectDirection(Turned: Turned, Amount: number): Input.Finding
    if Turned.Up + Turned.Down == 0 then
        return {
            Passed = false,
            What = `UserInputService.InputChanged after mousescroll({Amount})`,
            Expected = "a MouseWheel event",
            Got = Turned.Seen,
        }
    end

    return {
        Passed = Turned.Total * Amount > 0,
        What = "the direction of the wheel",
        Expected = Amount > 0 and "up" or "down",
        Got = Turned.Total == 0 and "no direction" or Turned.Total > 0 and "up" or "down",
    }
end

local Definition: Types.Definition = {
    Name = "mousescroll",
    Category = "Input",
    Tier = "Standard",
    Lane = "Input",
    Timeout = 25,
    Purpose = "Turns the mouse wheel at the current cursor position",
    Signature = "mousescroll(Delta: number): ()",
    Cases = {
        {
            Name = "a positive number scrolls up",
            Level = "Core",
            Expect = "InputChanged fires for MouseWheel, and Position.Z is positive",
            Fix = "Send MOUSEEVENTF_WHEEL with SendInput and put the argument in mouseData. MOUSEEVENTF_HWHEEL is the horizontal wheel, which Roblox does not report here",
            Run = Share(function(Turns: Turns): Input.Finding
                return ExpectDirection(Turns.Up, 120)
            end),
        },
        {
            Name = "a negative number scrolls down",
            Level = "Core",
            Expect = "InputChanged fires for MouseWheel, and Position.Z is negative",
            Fix = "Convert the number to int32 first, then store it in the DWORD mouseData. A direct conversion of a negative number to an unsigned type loses the sign",
            Run = Share(function(Turns: Turns): Input.Finding
                return ExpectDirection(Turns.Down, -120)
            end),
        },
        {
            Name = "scrolls in only one direction",
            Level = "Strict",
            Expect = "no event has the opposite direction",
            Fix = "Send one wheel event with the full value. Do not send a second event to reset the wheel, because a wheel has no position",
            Run = Share(function(Turns: Turns): Input.Finding
                local Right: number, Wrong: number = Turns.Up.Up + Turns.Down.Down, Turns.Up.Down + Turns.Down.Up

                return {
                    Passed = Wrong == 0 and Right > 0,
                    What = "the wheel events of one scroll up and one scroll down",
                    Expected = "events only in the correct direction",
                    Got = `{Right} correct and {Wrong} wrong events`,
                }
            end),
        },
        {
            Name = "a larger number does not scroll less",
            Level = "Strict",
            Expect = "mousescroll(240) turns the wheel at least as far as mousescroll(120)",
            Fix = "Pass the full number on. 120 is one step of the wheel in Windows, so 240 is two steps",
            Run = Share(function(Turns: Turns): Input.Finding
                local Small: number, Large: number = Turns.Up.Total, Turns.Far.Total

                return {
                    Passed = Small > 0 and Large >= Small,
                    What = "the wheel movement for 240",
                    Expected = "at least the movement for 120, and more than zero",
                    Got = string.format("%.3g for 240 and %.3g for 120", Large, Small),
                }
            end),
        },
    },
}

return Definition

local Input = require("@finalUNC/Support/Input")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"mousescroll">

local function TurnBack(Session: any): ()
    local Turns: number = Session:Count("Turned", "MouseWheel")

    if Session.Turned == 0 or not Session:IsReady() then
        return
    end

    pcall(Session.Test.Target, -Session.Turned)
    Session.Test:Until(function()
        return Session:Count("Turned", "MouseWheel") > Turns
    end, 0.5)
end

local function Turn(Session: any, Amount: number): any
    local Turns: number, First: number = Session:Count("Turned", "MouseWheel"), #Session.Events + 1
    local Result: { [string]: any } = {
        Total = 0,
        Up = 0,
        Down = 0,
    }

    Session:Send("mousescroll", Session.Test.Target, Amount)
    Session.Turned += Amount
    Session.Test:Until(function()
        return Session:Count("Turned", "MouseWheel") > Turns and os.clock() - Session.LastInput > 0.1
    end, 1)

    for Position: number = First, #Session.Events do
        local v: any = Session.Events[Position]

        if v.State == "Turned" then
            Result.Total += v.Amount
            Result.Up += v.Amount > 0 and 1 or 0
            Result.Down += v.Amount < 0 and 1 or 0
        end
    end

    Result.Seen = Session:Seen()

    return Result
end

local Share = Input.Shared("Mouse", {}, function(Session: any): any
    if not Session.Turned then
        Session.Own.MouseWheel, Session.Turned = true, 0
        Session.Test:Defer(function()
            TurnBack(Session)
        end)
    end

    return {
        Up = Turn(Session, 120),
        Down = Turn(Session, -120),
        Far = Turn(Session, 240),
    }
end)

local function CheckDirection(Name: string, Amount: number): (any) -> ()
    return Share(function(Turns: any): ...any
        local Result: any = Turns[Name]

        if Result.Up + Result.Down == 0 then
            return false, `UserInputService.InputChanged after mousescroll({Amount})`, "a MouseWheel event", Result.Seen
        end

        return Result.Total * Amount > 0,
            "the direction of the wheel",
            string.lower(Name),
            Result.Total == 0 and "no direction" or Result.Total > 0 and "up" or "down"
    end)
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
            Run = CheckDirection("Up", 120),
        },
        {
            Name = "a negative number scrolls down",
            Level = "Core",
            Expect = "InputChanged fires for MouseWheel, and Position.Z is negative",
            Fix = "Convert the number to int32 first, then store it in the DWORD mouseData. A direct conversion of a negative number to an unsigned type loses the sign",
            Run = CheckDirection("Down", -120),
        },
        {
            Name = "scrolls in only one direction",
            Level = "Strict",
            Expect = "no event has the opposite direction",
            Fix = "Send one wheel event with the full value. Do not send a second event to reset the wheel, because a wheel has no position",
            Run = Share(function(Turns: any): ...any
                local Right: number, Wrong: number = Turns.Up.Up + Turns.Down.Down, Turns.Up.Down + Turns.Down.Up

                return Wrong == 0 and Right > 0,
                    "the wheel events of one scroll up and one scroll down",
                    "events only in the correct direction",
                    `{Right} correct and {Wrong} wrong events`
            end),
        },
        {
            Name = "a larger number does not scroll less",
            Level = "Strict",
            Expect = "mousescroll(240) turns the wheel at least as far as mousescroll(120)",
            Fix = "Pass the full number on. 120 is one step of the wheel in Windows, so 240 is two steps",
            Run = Share(function(Turns: any): ...any
                local Small: number, Large: number = Turns.Up.Total, Turns.Far.Total

                return Small > 0 and Large >= Small,
                    "the wheel movement for 240",
                    "at least the movement for 120, and more than zero",
                    string.format("%.3g for 240 and %.3g for 120", Large, Small)
            end),
        },
    },
}

return Definition

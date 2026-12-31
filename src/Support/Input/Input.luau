local InputSession = require("@finalUNC/Support/Input/InputSession")
local Types = require("@finalUNC/Types")

export type Session = InputSession.Session
export type Mode = InputSession.Mode
export type Finding = InputSession.Finding

type Run = (Test: Types.Test) -> ()

type Dead<Facts> = {
    Target: unknown,
    Until: number,
    Reason: string?,
    Facts: Facts?,
}

local Input = {}

local GaveUp: boolean = false
local MemorySeconds: number = 2
local Moved: string = "the mouse or the keyboard moved during each try, so leave them alone and run this again"

function Input.Run(Test: Types.Test, Mode: Mode, Body: (Session: Session) -> ()): ()
    local Session: Session = InputSession.New(Test, Mode)
    local Deadline: number, HasRetried: boolean = os.clock() + (GaveUp and 2 or 10), false
    local Start: Vector2 = Session:Location()
    local HasStart: boolean = Mode ~= "Keys" and Session:IsInside(0)

    if HasStart then
        Test:Defer(function(): ()
            Session:RestoreCursor(Start)
        end)
    end

    Test:Defer(function(): ()
        Session:LetGo()
    end)

    repeat
        Session:Prepare()

        local Success: boolean, Problem: unknown = pcall(Body, Session)

        if Success then
            GaveUp = false
            Session.IsCalm = not HasRetried and Session:SawOnlyOwnInput()
            return
        end

        if Problem ~= InputSession.Again then
            error(Problem, 0)
        end

        HasRetried = true

        if HasStart and not Session:IsInside(40) then
            Session:RestoreCursor(Start)
        end
    until os.clock() >= Deadline

    GaveUp = true
    Test:Skip(Moved)
end

-- All checks of a function use the same input. When nothing arrived, the next check would only wait for the same nothing
local function Repeat<Facts>(Test: Types.Test, Dead: Dead<Facts>, Look: (Found: Facts) -> Finding): ()
    if Dead.Reason then
        Test:Skip(Dead.Reason)
    end

    local Finding: Finding? = Dead.Facts ~= nil and Look(Dead.Facts) or nil

    if Finding and not Finding.Passed then
        Test:Fail(Finding.What, Finding.Expected, Finding.Got)
    end
end

function Input.Shared<Facts>(Mode: Mode, Perform: (Session: Session) -> Facts): (Look: (Found: Facts) -> Finding) -> Run
    local Facts: Facts?, Users: { [Types.Case]: Types.Test } = nil, {}
    local Dead: Dead<Facts>?, Misses: number = nil, 0

    return function(Look: (Found: Facts) -> Finding): Run
        return function(Test: Types.Test): ()
            local Known: Facts? = Facts

            if Dead and Dead.Target == Test.Target and os.clock() < Dead.Until then
                Repeat(Test, Dead, Look)
            end

            if Known ~= nil and (Users[Test.Case] or Test) == Test then
                local Finding: Finding = Look(Known)

                if Finding.Passed then
                    Users[Test.Case] = Test
                    Test:True(true, Finding.What)
                    return
                end
            end

            local Silent: Facts? = nil
            local Success: boolean, Problem: unknown = pcall(function(): ()
                Input.Run(Test, Mode, function(Session: Session): ()
                    local Found: Facts = Perform(Session)

                    Silent = #Session.Events == 0 and Found or nil
                    Session:Check(Look(Found))
                    Facts, Users = Found, {
                        [Test.Case] = Test,
                    }
                end)
            end)

            if Success then
                Dead, Misses = nil, 0
                return
            end

            if Test.Failure and Silent ~= nil and Mode ~= "Move" then
                Misses += 1
            end

            if Test.SkipReason and Test.SkipReason ~= Moved and Test.SkipReason ~= InputSession.Busy or Misses > 1 then
                Dead = {
                    Target = Test.Target,
                    Until = os.clock() + MemorySeconds,
                    Reason = Test.SkipReason,
                    Facts = Silent,
                }
            end

            error(Problem, 0)
        end
    end
end

return Input

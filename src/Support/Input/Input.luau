local InputSession = require("@finalUNC/Support/Input/InputSession")
local Types = require("@finalUNC/Types")

export type Session = InputSession.Session
export type Mode = InputSession.Mode
export type Finding = InputSession.Finding

type Run = (Test: Types.Test) -> ()

local Input = {}

local GaveUp: boolean = false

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
    Test:Skip("the mouse or the keyboard moved during each try, so leave them alone and run this again")
end

function Input.Shared<Facts>(Mode: Mode, Perform: (Session: Session) -> Facts): (Look: (Found: Facts) -> Finding) -> Run
    local Facts: Facts?, Users: { [Types.Case]: Types.Test } = nil, {}

    return function(Look: (Found: Facts) -> Finding): Run
        return function(Test: Types.Test): ()
            local Known: Facts? = Facts

            if Known ~= nil and (Users[Test.Case] or Test) == Test then
                local Finding: Finding = Look(Known)

                if Finding.Passed then
                    Users[Test.Case] = Test
                    Test:True(true, Finding.What)
                    return
                end
            end

            Input.Run(Test, Mode, function(Session: Session): ()
                local Found: Facts = Perform(Session)

                Session:Check(Look(Found))
                Facts, Users = Found, {
                    [Test.Case] = Test,
                }
            end)
        end
    end
end

return Input

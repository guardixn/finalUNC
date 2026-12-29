local InputSession = require("@finalUNC/Support/InputSession")
local Types = require("@finalUNC/Types")

local Input = {}

function Input.Run(Test: Types.Test, Mode: string, Arguments: { any }, Body: (any) -> ()): ()
    local Session = InputSession.New(Test, Mode, Arguments)
    local Deadline: number, HasRetried: boolean = os.clock() + 10, false
    local Start = Session:Location()
    local HasStart: boolean = Mode ~= "Keys" and Session:IsInside(0)

    if HasStart then
        Test:Defer(function()
            Session:RestoreCursor(Start)
        end)
    end

    Test:Defer(function()
        Session:LetGo()
    end)

    repeat
        Session:Prepare()

        local Success: boolean, Problem: any = pcall(Body, Session)

        if Success then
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

    Test:Skip("the mouse or the keyboard moved during each try, so leave them alone and run this again")
end

function Input.Shared(Mode: string, Arguments: { any }, Perform: (any) -> any): (any) -> (any) -> ()
    local Facts: any, Users: { [any]: any } = nil, {}

    return function(Look: (any) -> (boolean, string, string?, string?, string?)): (any) -> ()
        return function(Test: Types.Test): ()
            local Passed: boolean, What: string = false, ""

            if Facts and (Users[Test.Case] or Test) == Test then
                Passed, What = Look(Facts)
            end

            if Passed then
                Users[Test.Case] = Test
                Test:True(true, What)
                return
            end

            Input.Run(Test, Mode, Arguments, function(Session: any): ()
                local Found = Perform(Session)

                Session:Check(Look(Found))
                Facts, Users = Found, {
                    [Test.Case] = Test,
                }
            end)
        end
    end
end

return Input

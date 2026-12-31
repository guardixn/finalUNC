local Types = require("@finalUNC/Types")

type Prove = (Test: Types.Test) -> ()

local Proof = {}

local function Wrap(Cases: { Types.Case }, GetRun: (Run: Prove) -> Prove): { Types.Case }
    for _, v: Types.Case in Cases do
        v.Run = GetRun(v.Run)
    end

    return Cases
end

function Proof.BeforeEach(Prove: Prove, Cases: { Types.Case }): { Types.Case }
    return Wrap(Cases, function(Run: Prove): Prove
        return function(Test: Types.Test): ()
            Prove(Test)
            Run(Test)
        end
    end)
end

function Proof.AfterEach(Prove: Prove, Cases: { Types.Case }): { Types.Case }
    return Wrap(Cases, function(Run: Prove): Prove
        return function(Test: Types.Test): ()
            Run(Test)
            Prove(Test)
        end
    end)
end

-- For functions whose effect no script can see. A pass would only say that the call raised no error
function Proof.Unseen(Reason: string): Prove
    return function(Test: Types.Test): ()
        Test:Skip(Reason)
    end
end

function Proof.Shared<T>(Perform: (Test: Types.Test) -> T): (Test: Types.Test) -> T
    local IsBusy: boolean, Result: T? = false, nil
    local Users: { [Types.Case]: Types.Test } = {}

    return function(Test: Types.Test): T
        Test:Until(function(): boolean
            return not IsBusy
        end, 20)

        if (Users[Test.Case] or Test) ~= Test then
            Result, Users = nil, {}
        end

        local Known: T? = Result

        if Known == nil then
            IsBusy = true
            Test:Defer(function(): ()
                IsBusy = false
            end)

            local New: T = Perform(Test)

            IsBusy, Result = false, New
            Users[Test.Case] = Test

            return New
        end

        Users[Test.Case] = Test

        return Known
    end
end

function Proof.Once(FindDoubt: (Test: Types.Test) -> string?): Prove
    local Read = Proof.Shared(function(Test: Types.Test): { Doubt: string? }
        return {
            Doubt = FindDoubt(Test),
        }
    end)

    return function(Test: Types.Test): ()
        local Doubt: string? = Read(Test).Doubt

        if Doubt then
            Test:Skip(Doubt)
        end
    end
end

return Proof

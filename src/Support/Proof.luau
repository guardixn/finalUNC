local Proof: {[string]: any} = {}

local function Wrap(Cases: {any}, GetRun: ((any) -> ()) -> ((any) -> ())): {any}
    for _, v: any in Cases do
        v.Run = GetRun(v.Run)
    end

    return Cases
end

function Proof.BeforeEach(Prove: (any) -> (), Cases: {any}): {any}
    return Wrap(Cases, function(Run: (any) -> ()): (any) -> ()
        return function(Test: any): ()
            Prove(Test)
            Run(Test)
        end
    end)
end

function Proof.AfterEach(Prove: (any) -> (), Cases: {any}): {any}
    return Wrap(Cases, function(Run: (any) -> ()): (any) -> ()
        return function(Test: any): ()
            Run(Test)
            Prove(Test)
        end
    end)
end

function Proof.Shared(Perform: (any) -> any): (any) -> any
    local IsBusy: boolean, Result: any = false, nil
    local Users: {[any]: any} = {}

    return function(Test: any): any
        Test:Until(function(): boolean
            return not IsBusy
        end, 20)

        if (Users[Test.Case] or Test) ~= Test then
            Result, Users = nil, {}
        end

        if Result == nil then
            IsBusy = true
            Test:Defer(function(): ()
                IsBusy = false
            end)
            Result = Perform(Test)
            IsBusy = false
        end

        Users[Test.Case] = Test

        return Result
    end
end

function Proof.Once(FindDoubt: (any) -> string?): (any) -> ()
    local Read: (any) -> any = Proof.Shared(function(Test: any): any
        return {
            Doubt = FindDoubt(Test)
        }
    end)

    return function(Test: any): ()
        local Doubt: string? = Read(Test).Doubt

        if Doubt then
            Test:Skip(Doubt)
        end
    end
end

return Proof
local Types = require("@finalUNC/Types")

local Memory = {}

local LastFill: number = 0

local function NewSentinel(): { [any]: boolean }
    local Sentinel: { [any]: boolean } = setmetatable({}, {
        __mode = "k",
    })

    Sentinel[{}] = true

    return Sentinel
end

local function Allocate(Seconds: number): ()
    local Started: number = os.clock()

    repeat
        for _ = 1, 100 do
            table.create(64, 0)
        end
    until os.clock() - Started > Seconds
end

local function AllocateOnce(Seconds: number): ()
    if os.clock() - LastFill < 0.002 then
        return
    end

    Allocate(Seconds)
    LastFill = os.clock()
end

function Memory.Collect(Test: Types.Test): ()
    local Deadline: number, Delta: number = os.clock() + 5, 0

    for _ = 1, 2 do
        local Sentinel: { [any]: boolean } = NewSentinel()

        while next(Sentinel) do
            if os.clock() > Deadline then
                Test:Skip("the garbage collector did not finish two cycles in 5 seconds")
            end

            AllocateOnce(math.clamp(Delta * 0.6, 0.008, 0.03))
            Delta = task.wait()
        end
    end
end

function Memory.RepeatWhileCollecting(Test: Types.Test, Step: (number) -> ()): number
    local Turn: number, Cycles: number = 0, 0

    while Cycles < 3 or Turn < 20 do
        local Sentinel: { [any]: boolean } = NewSentinel()

        local IsCollected: boolean = Test:Until(function(): boolean
            for _ = 1, 8 do
                Turn += 1
                Step(Turn)
                Allocate(0.001)
            end

            return next(Sentinel) == nil
        end, 15)

        if not IsCollected then
            Test:Skip("the garbage collector did not finish a cycle in 15 seconds")
        end

        Cycles += 1
    end

    return Turn
end

return Memory

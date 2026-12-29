--!strict
export type Governor = {
    Level: number,
    Ceiling: number,
    Limit: number,
    Bad: number,
    Calm: number,
    Patience: number,
    SinceRise: number,
    FirstLevel: number,
    FirstFrame: number
}

local Limit: number = 1 / 52
local Heavy: number = 1.7
local ShortPatience: number = 20
local LongPatience: number = 600
local RiseTrial: number = 30
local FreeLoad: number = 0.7
local SlowCost: number = 3
local LeastGain: number = 0.95
local LimitSlack: number = 1.15

local Governor = {}

function Governor.New(Level: number, Ceiling: number): Governor
    return {
        Level = Level,
        Ceiling = Ceiling,
        Limit = Limit,
        Bad = 0,
        Calm = 0,
        Patience = ShortPatience,
        SinceRise = math.huge,
        FirstLevel = Level,
        FirstFrame = 0
    }
end

local function Lower(State: Governor, Frame: number): ()
    State.Bad = 0
    if State.Level == 1 then
        if State.FirstFrame > 0 and Frame > State.FirstFrame * LeastGain then
            State.Limit = Frame * LimitSlack
            State.Level = math.min(State.FirstLevel, State.Ceiling)
            State.FirstFrame = 0
        end

        return
    end

    if State.FirstFrame == 0 then
        State.FirstLevel, State.FirstFrame = State.Level, Frame
    end

    if State.SinceRise < RiseTrial then
        State.Patience = math.min(State.Patience * 2, LongPatience)
    end

    State.Calm, State.SinceRise = 0, math.huge
    State.Level = math.max(State.Level - (Frame > State.Limit * Heavy and 2 or 1), 1)
end

function Governor.Judge(State: Governor, Frame: number, Length: number, Load: number): number
    State.SinceRise += Length
    if Frame > State.Limit then
        State.Calm = math.max(State.Calm - Length * SlowCost, 0)
        State.Bad += 1
        if State.Bad > 1 or Frame > State.Limit * Heavy then
            Lower(State, Frame)
        end

        return State.Level
    end

    State.Bad, State.FirstFrame = 0, 0
    State.Calm += Length
    if State.Level < State.Ceiling and State.Calm >= State.Patience and Load < FreeLoad then
        State.Calm, State.SinceRise = 0, 0
        State.Level += 1
    end

    return State.Level
end

return Governor
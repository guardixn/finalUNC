local Instances = require("@finalUNC/Support/Instances/Instances")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Test = Types.TestOf<"setsimulationradius">

local LargestRadius: number = 1000

local function Keep(Test: Types.Test): ()
    local Old: number = Instances.Radius(Test) or LargestRadius

    Test:Defer(function(): ()
        Test.Target(Old, LargestRadius)
    end)
end

local NeedEffect = Proof.Once(function(Test: Types.Test): string?
    local New: number = Values.RandomNumber(100, 900)

    if not Instances.Radius(Test) then
        return "the thread of this check cannot read Player.SimulationRadius, so nothing shows if the function works"
    end

    Keep(Test)
    pcall(Test.Target, New, LargestRadius)

    if Instances.Radius(Test) ~= New then
        return "the radius of the player did not change. Some executors keep only the name of this function, and their docs say so. So this is not a failure, and it is not a pass"
    end

    return nil
end)

local function Call(Test: Test, What: string, ...: number): ()
    local Results = table.pack(Test:Runs(`setsimulationradius with {What}`, Test.Target, ...))

    Test:Equal(Results.n, 0, `the number of return values with {What}`)
end

local Definition: Types.Definition = {
    Name = "setsimulationradius",
    Category = "Instances",
    Tier = "Extended",
    Aliases = { "set_simulation_radius" },
    Lane = "Simulation",
    Purpose = "Asks for a new physics simulation radius for the local player. Some executors keep only the name",
    Signature = "setsimulationradius(Radius: number, MaxRadius: number?): ()",
    Blind = "The docs of Volt, Athena and Saiko say that this function does nothing. So the checks give no point and no failure if the radius of the player stays the same",
    Cases = Proof.AfterEach(NeedEffect, {
        {
            Name = "accepts one radius and two radii",
            Level = "Core",
            Expect = "(500) and (500, 1000) raise no error and return nothing. A pass counts only if a random radius is in Player.SimulationRadius right after a call",
            Fix = "Read argument 1 with luaL_checknumber and argument 2 with luaL_optnumber. Write the members SimulationRadius and MaximumSimulationRadius of the local Player",
            Run = function(Test: Test)
                Keep(Test)
                Call(Test, "a radius and a maximum", 500, LargestRadius)
                Call(Test, "a radius", 500)
            end,
        },
        {
            Name = "accepts math.huge",
            Level = "Core",
            Expect = "math.huge raises no error, because many scripts pass it in each frame, and the radius is not negative after it",
            Fix = "Keep the value a float. A cast of infinity to an integer is undefined in C++ and can give a negative radius",
            Run = function(Test: Test)
                Keep(Test)
                Call(Test, "math.huge", math.huge)
                Call(Test, "math.huge for both values", math.huge, math.huge)

                local Radius: number = Instances.Radius(Test) or 0

                Test:True(Radius >= 0, `the radius {Radius} after the calls is 0 or more`)
            end,
        },
    }),
}

return Definition

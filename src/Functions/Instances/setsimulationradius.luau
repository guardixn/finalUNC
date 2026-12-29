local Instances = require("@finalUNC/Support/Instances")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"setsimulationradius">

local LargestRadius: number = 1000

local function Keep(Test: Test): ()
    local Old: number = Instances.Radius(Test) or LargestRadius

    Test:Defer(function()
        Test.Target(Old)
    end)
end

local function Call(Test: Test, What: string, ...: any): ()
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
    Blind = "The docs of Volt, Athena and Saiko say that this function does nothing, so an empty function is a valid result",
    Cases = {
        {
            Name = "accepts one radius and two radii",
            Level = "Core",
            Expect = "(500) and (500, 1000) raise no error and return nothing. A note says if the radius changed",
            Fix = "Read argument 1 with luaL_checknumber and argument 2 with luaL_optnumber. Write the members SimulationRadius and MaximumSimulationRadius of the local Player, or do nothing",
            Run = function(Test: Test)
                Instances.LocalPlayer(Test)
                Keep(Test)
                Call(Test, "a radius and a maximum", 500, 1000)
                Call(Test, "a radius", 500)

                local Radius: number? = Instances.Radius(Test)

                if Radius then
                    Test:Note(Radius == 500 and "The radius changed" or `The radius is still {Radius}`)
                else
                    Test:Note("The thread of this check cannot read Player.SimulationRadius")
                end
            end,
        },
        {
            Name = "accepts math.huge",
            Level = "Core",
            Expect = "math.huge raises no error, because many scripts pass it in each frame",
            Fix = "Keep the value a float. A cast of infinity to an integer is undefined in C++ and can give a negative radius",
            Run = function(Test: Test)
                Instances.LocalPlayer(Test)
                Keep(Test)
                Call(Test, "math.huge", math.huge)
                Call(Test, "math.huge for both values", math.huge, math.huge)

                local Radius: number? = Instances.Radius(Test)

                if Radius then
                    Test:True(Radius >= 0, `the radius {Radius} after the calls is 0 or more`)
                end
            end,
        },
    },
}

return Definition

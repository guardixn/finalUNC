local Instances: {[string]: any} = Import("Support/Instances")
local Values: {[string]: any} = Import("Core/Values")

return {
    Name = "getsimulationradius",
    Category = "Instances",
    Tier = "Extended",
    Aliases = {"get_simulation_radius"},
    Lane = "Simulation",
    Purpose = "Returns the physics simulation radius of the local player",
    Signature = "getsimulationradius(): number",
    Cases = {
        {
            Name = "gives the radius of the engine",
            Level = "Core",
            Expect = "a random number that this check wrote to the property Player.SimulationRadius just before the call. A thread with the capability LocalUser can do that",
            Fix = "Read the float member SimulationRadius of the local Player on each call. Do not return the last number that setsimulationradius got, and do not return MaximumSimulationRadius",
            Run = function(Test: any)
                Test:Type(Test:Runs("getsimulationradius", Test.Target), "number", "the radius")

                local Old: number?, New: number = Instances.Radius(Test), Values.RandomNumber(100, 900)

                if not Old then
                    Test:Skip("the thread of this check cannot read Player.SimulationRadius, so nothing shows if the number is right")
                end

                Test:Defer(function()
                    Instances.LocalPlayer(Test).SimulationRadius = Old
                end)
                Instances.LocalPlayer(Test).SimulationRadius = New
                Test:Near(Test.Target(), New, 0.01, "the radius, compared with the new value of Player.SimulationRadius")
            end
        },
        {
            Name = "is never negative",
            Level = "Strict",
            Expect = "a number that is 0 or more, and not NaN",
            Fix = "Push the member as a float with lua_pushnumber. A cast to an integer can give a negative number for math.huge",
            Run = function(Test: any)
                local Radius: any = Test:Type(Test:Runs("getsimulationradius", Test.Target), "number", "the radius")

                Test:True(Radius >= 0, `the radius {Radius} is 0 or more`)
            end
        }
    }
}
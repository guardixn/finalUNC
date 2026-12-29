--!strict
local Actors = require(script.Parent.Actors)

local Half: number = math.pi / 2
local TrainGap: number = 2.7

local function Hop(Elapsed: number, Speed: number, Phase: number): number
    return math.abs(math.sin(Elapsed * Speed + Phase))
end

local function Fly(Offset: number, Lift: number): Actors.Path
    return function(Elapsed: number)
        local X: number = 5 - Elapsed * 0.56 % 27 + Offset
        local Y: number = 1.9 + Lift + math.sin(Elapsed * 1.6 - Offset * 0.5) * 0.2 + math.sin(X * 0.16) * 0.8

        return CFrame.new(X, Y, 0)
            * CFrame.Angles(0, Half, 0)
            * CFrame.Angles(math.sin(Elapsed * 2.2 + Offset) * 0.08, 0, 0)
    end
end

local function March(Number: number, Scale: number): Actors.Path
    return function(Elapsed: number)
        local X: number = (9 + Number * 2.7 - Elapsed * 0.9) % 21 - 12
        local Turn: CFrame = CFrame.Angles(0, 0.7, math.sin(Elapsed * 5 + Number) * 0.09)

        return CFrame.new(X, -2.6 + Scale * 2 + Hop(Elapsed, 5, Number) * 0.3, 0) * Turn
    end
end

local function Ride(Number: number, Lift: number): Actors.Path
    return function(Elapsed: number)
        local X: number = (10 - Elapsed * 4.6 + Number * TrainGap) % 24 - 12

        return CFrame.new(X, -1.6 + Lift + math.sin(Elapsed * 14 + Number) * 0.04, 0) * CFrame.Angles(0, Half - 0.35, 0)
    end
end

local function Dance(X: number, Y: number, Phase: number): Actors.Path
    return function(Elapsed: number)
        local Beat: number = Elapsed * 3.4 + Phase

        return CFrame.new(X, Y + math.abs(math.sin(Beat)) * 0.5, 0)
            * CFrame.Angles(0, math.sin(Beat * 0.5) * 0.5, math.sin(Beat) * 0.16)
    end
end

local function Throw(Side: number): Actors.Path
    return function(Elapsed: number)
        local Beat: number = Elapsed / 2.6 + Side * 0.25
        local Way: number = math.min(Beat % 1 * 1.6, 1)
        if Way >= 1 or Beat < 0 then
            return CFrame.new(0, -300, 0)
        end

        return CFrame.new(-1.6 + (0.5 - Way) * Side * 6.6, -0.4 + math.sin(Way * math.pi) * 2.4, -0.4)
    end
end

local function Fight(Side: number): Actors.Path
    return function(Elapsed: number)
        local Push: number = math.max(math.sin((Elapsed / 2.6 + Side * 0.25) * math.pi * 2), 0) * 0.24

        return CFrame.new(-1.6 + Side * 4.2, -0.9, 0) * CFrame.Angles(0, Side * 1.1, Side * Push)
    end
end

local Plays: {[string]: Actors.Play} = {
    Sleigh = {
        Moon = true,
        Actors = {
            {Prop = "Sleigh", Scale = 0.6, Path = Fly(6.4, 0)},
            {Prop = "Deer", Scale = 0.4, Path = Fly(3.7, 0.2)},
            {Prop = "Deer", Scale = 0.4, Path = Fly(2, 0.32)},
            {Prop = "Deer", Scale = 0.4, Path = Fly(0.3, 0.44)}
        }
    },
    Balloon = {
        Actors = {
            {
                Prop = "Balloon",
                Scale = 1.35,
                Path = function(Elapsed: number)
                    return CFrame.new(-0.4 - Elapsed * 0.11, 1.1 + math.sin(Elapsed * 0.6) * 0.3, 2)
                        * CFrame.Angles(0, Elapsed * 0.12, math.sin(Elapsed * 0.8) * 0.04)
                end
            }
        }
    },
    Parade = {
        Actors = {
            {Prop = "YardSnowman", Scale = 0.66, Path = March(0, 0.66)},
            {Prop = "YardSnowman", Scale = 0.54, Path = March(1, 0.54)},
            {Prop = "YardSnowman", Scale = 0.6, Path = March(2, 0.6)},
            {Prop = "YardSnowman", Scale = 0.46, Path = March(3, 0.46)},
            {Prop = "YardSnowman", Scale = 0.3, Path = March(4.2, 0.3)}
        }
    },
    Deer = {
        Actors = {
            {
                Prop = "Deer",
                Scale = 1.3,
                Path = function(Elapsed: number)
                    local Way: number = math.clamp(Elapsed / 9, 0, 1)
                    local X: number = -9.5 + Way * (2 - Way) * 6
                    local Nod: number = Way < 1 and Hop(Elapsed, 3, 0) * 0.12 or 0

                    return CFrame.new(X, -0.9 + Nod, 0)
                        * CFrame.Angles(0, -1.2 + Way * 0.9 + math.sin(Elapsed * 0.5) * 0.14, 0)
                end
            }
        }
    },
    Train = {
        Actors = {
            {Prop = "Train", Scale = 0.7, Path = Ride(0, 0)},
            {Prop = "Parcel", Scale = 0.44, Path = Ride(1, -0.4)},
            {Prop = "Duck", Scale = 0.44, Path = Ride(1.9, -0.4)},
            {Prop = "CookieJar", Scale = 0.44, Path = Ride(2.8, -0.4)},
            {Prop = "Cat", Scale = 0.44, Path = Ride(3.7, -0.4)}
        }
    },
    Dance = {
        Actors = {
            {Prop = "Clock", Scale = 0.8, Path = Dance(-1.4, -0.4, 0)},
            {Prop = "Alarm", Scale = 0.6, Path = Dance(-4.6, -0.8, 1.2)},
            {Prop = "Socks", Scale = 0.56, Path = Dance(-7.4, -0.8, 2.2)}
        }
    },
    Snowballs = {
        Actors = {
            {Prop = "YardSnowman", Scale = 0.7, Path = Fight(-1)},
            {Prop = "YardSnowman", Scale = 0.52, Path = Fight(1)},
            {Prop = "Ball", Scale = 0.2, Path = Throw(1)},
            {Prop = "Ball", Scale = 0.2, Path = Throw(-1)}
        }
    }
}

return Plays
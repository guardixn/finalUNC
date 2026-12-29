local Definitions = require("@finalUNC/Definitions")
local Env = require("@finalUNC/Core/Env")
local Flight = require("@finalUNC/Core/Flight")
local Session = require("@finalUNC/Core/Session")
local Settings = require("@finalUNC/Core/Settings")
local Teleport = require("@finalUNC/Support/Teleport")
local TestFiles = require("@finalUNC/Core/TestFiles")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Core/Values")

local Main = {
    Definitions = Definitions,
}

local Print: (...any) -> (), Warn: (...any) -> () = print, warn

local function DescribeCrash(Names: { string }): string
    if #Names == 1 then
        return `the last run stopped during {Names[1]}. That function can crash Roblox, unless you closed the game yourself`
    end

    return `the last run stopped while these functions ran: {table.concat(Names, ", ")}. One of them can crash Roblox, unless you closed the game yourself. Set Debug = true to run them one at a time`
end

local function StartTeleport(): ()
    local Success: boolean, Started: boolean, Reason: string = pcall(Teleport.Launch)

    if not Success then
        Warn(`finalUNC could not start the teleport check: {tostring(Started)}`)
    elseif not Started then
        Print(`finalUNC did not teleport: {tostring(Reason)}`)
    end
end

local function Run(): ()
    Env.Learn(Definitions)

    local Options: Types.Options, Problems: { string } = Settings.Read()
    local Jobs: { Types.Job } = Settings.Select(Options, Definitions, Problems)

    if Options.Seed == 0 then
        Options.Seed = Values.RandomNumber(1, 999999)
    end

    Values.Reseed(Options.Seed)

    local Current: Session.Session = Session.New(Options, Jobs)

    if Options.Window then
        Current:OpenWindow()
    end

    local Crashed: { string } = Flight.Start()

    if #Crashed > 0 then
        table.insert(Problems, DescribeCrash(Crashed))
    end

    TestFiles.ClearAll()

    for _, v: string in Problems do
        Current:Notice(v)
    end

    Current:Run(Jobs)

    if Options.Teleport then
        StartTeleport()
    end
end

function Main.Start(): ()
    if Session.IsRunning() then
        Warn("finalUNC is already running. Wait until it finishes.")
        return
    end

    shared.finalUNCRunning = os.clock()

    local Success: boolean, Problem: unknown, Stack: string = Env.Try(Run)

    shared.finalUNCRunning = nil

    if not Success then
        Warn(
            `finalUNC stopped with an internal error: {tostring(
                Problem or "xpcall does not call the function that it gets"
            )}\n{Stack}`
        )
    end
end

return Main

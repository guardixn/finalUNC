local Definitions = require("@finalUNC/Definitions")
local Env = require("@finalUNC/Shared/Env")
local Flight = require("@finalUNC/Session/Flight")
local Progress = require("@finalUNC/Session/Progress")
local Safe = require("@finalUNC/Shared/Safe")
local Selection = require("@finalUNC/Settings/Selection")
local Session = require("@finalUNC/Session")
local SessionTypes = require("@finalUNC/Session/Types")
local Settings = require("@finalUNC/Settings")
local TestFiles = require("@finalUNC/Test/TestFiles")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

local Main = {
    Definitions = Definitions,
}

local Warn: (...any) -> () = warn

local function DescribeCrash(Names: { string }): string
    if #Names == 1 then
        return `the last run stopped during {Names[1]}. That function can crash Roblox, unless you closed the game yourself`
    end

    return `the last run stopped while these functions ran: {table.concat(Names, ", ")}. One of them can crash Roblox, unless you closed the game yourself. Set Debug = true to run them one at a time`
end

local function Run(): ()
    Env.Learn(Definitions)

    local Options: Types.Options, Problems: { string } = Settings.Read()
    local Jobs: { Types.Job } = Selection.Pick(Options, Definitions, Problems)

    if Options.Seed == 0 then
        Options.Seed = Values.RandomNumber(1, 999999)
    end

    Values.Reseed(Options.Seed)

    local Current: SessionTypes.Session = Session.New(Options, Jobs, Definitions)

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
        Current:Teleport()
    end
end

function Main.Start(): ()
    if Progress.IsRunning() then
        Warn("finalUNC is already running. Wait until it finishes.")
        return
    end

    shared.finalUNCRunning = os.clock()

    local Success: boolean, Problem: unknown, Stack: string = Safe.Try(Run)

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

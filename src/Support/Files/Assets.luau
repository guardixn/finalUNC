local Bytes = require("@finalUNC/Support/Files/Bytes")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")
local Witness = require("@finalUNC/Support/Proof/Witness")

type Read = ExecutorTypes.Of<"readfile">
type Write = ExecutorTypes.Of<"writefile">
type GetAsset = ExecutorTypes.Of<"getcustomasset">

type Store = (Data: string, Extension: string) -> unknown

type SoundFormat = {
    Extension: string,
    Make: (Frames: number) -> string,
}

local Assets = {}

local OwnImage: string, OwnSound: string = "rbxasset://textures/face.png", "rbxasset://sounds/action_jump.mp3"
local FrameSeconds: number = 0.024
local SoundsForProof: number, FewestFrames: number, FrameStep: number = 3, 40, 120
local SilentFrame: string = `\255\251\20\196{string.rep("\0", 92)}`
local WaveFrame: string = string.rep("\0", 384)

Assets.Red = Bytes.FromHex([[
    89504e470d0a1a0a0000000d4948445200000008000000080806000000c40fbe8b000000124944415478da
    63f8cfc0f01f1f6618190a00c2d77f81d50332fd0000000049454e44ae426082
]])

Assets.Blue = Bytes.FromHex([[
    89504e470d0a1a0a0000000d4948445200000008000000080806000000c40fbe8b000000114944415478da
    636060f8ff1f3f1e110a0043577f81e6b4ea250000000049454e44ae426082
]])

function Assets.IsContent(Id: unknown): boolean
    return type(Id) == "string" and (string.find(Id, "^rbxasset://.") or string.find(Id, "^rbxtemp://.")) ~= nil
end

local function IsDrawn(Test: Types.Test, Id: unknown): boolean
    local Player = game:GetService("Players").LocalPlayer
    local Screens: PlayerGui? = Player and Player:FindFirstChildOfClass("PlayerGui")

    if not Screens then
        Test:Skip("this game has no PlayerGui, so Roblox draws no image")
    end

    local Screen = Test:Make("ScreenGui", {
        Parent = Screens,
    })
    local Label = Test:Make("ImageLabel", {
        Size = UDim2.fromOffset(8, 8),
        BackgroundTransparency = 1,
        Image = Id,
        Parent = Screen,
    })

    return Test:Until(function(): boolean
        return Label.IsLoaded
    end, 3)
end

function Assets.CheckImage(Test: Types.Test, Id: unknown): ()
    Test:Type(Id, "string", "the return value")

    if not IsDrawn(Test, OwnImage) then
        Test:Skip(`this client does not draw its own image {OwnImage}, so nothing shows if it can load another one`)
    end

    Test:True(IsDrawn(Test, Id), "IsLoaded of an ImageLabel with the returned content ID")
end

local Sounds: { SoundFormat } = {
    {
        Extension = ".mp3",
        Make = function(Frames: number): string
            return string.rep(SilentFrame, Frames)
        end,
    },
    {
        Extension = ".wav",
        Make = function(Frames: number): string
            local Data: string = string.rep(WaveFrame, Frames)
            local Settings: string = string.pack("<I4I2I2I4I4I2I2", 16, 1, 1, 8000, 16000, 2, 16)

            return string.pack("<c4I4c8", "RIFF", #Data + 36, "WAVEfmt ")
                .. Settings
                .. string.pack("<c4s4", "data", Data)
        end,
    },
}

local function ReadLength(Test: Types.Test, Id: unknown): number
    local Sound = Test:Make("Sound", {
        SoundId = Id,
        Parent = game:GetService("SoundService"),
    })

    Test:Until(function(): boolean
        return Sound.TimeLength > 0
    end, 2)

    return Sound.TimeLength
end

local function FindFormatProblem(Test: Types.Test, Format: SoundFormat, Store: Store): string?
    for Position: number = 0, SoundsForProof - 1 do
        local First: number = FewestFrames + Position * FrameStep
        local Frames: number = Values.RandomNumber(First, First + FrameStep - 1)
        local Id: unknown = Store(Format.Make(Frames), Format.Extension)
        local Length: number, Want: number = Assets.IsContent(Id) and ReadLength(Test, Id) or 0, Frames * FrameSeconds

        if math.abs(Length - Want) >= FrameSeconds / 2 then
            return string.format("%.3f seconds for a file of %.3f seconds (%s)", Length, Want, Format.Extension)
        end
    end

    return nil
end

local function FindSoundProblem(Test: Types.Test, Store: Store): string?
    local Problem: string? = nil

    for _, v: SoundFormat in Sounds do
        local FormatProblem: string? = FindFormatProblem(Test, v, Store)

        if not FormatProblem then
            return nil
        end

        Problem = Problem or FormatProblem
    end

    return Problem
end

local function CanReadSounds(Test: Types.Test): boolean
    return ReadLength(Test, OwnSound) > 0
end

function Assets.CheckSound(Test: Types.Test, Store: Store): ()
    if not CanReadSounds(Test) then
        Test:Skip(`this client does not load its own sound {OwnSound}, so nothing shows if it can load another one`)
    end

    local Correct: string = "the length of the sound in the file"

    Test:Equal(FindSoundProblem(Test, Store) or Correct, Correct, "TimeLength of a Sound with the returned content ID")
end

local function FindDoubt(Test: Types.Test, Write: Write, GetAsset: GetAsset): string?
    local Problem: string? = FindSoundProblem(Test, function(Data: string, Extension: string): unknown
        local Path: string = Test:Path(Extension)

        pcall(Write, Path, Data)

        local Success: boolean, Id: unknown = pcall(GetAsset, Path)

        return Success and Id or ""
    end)

    return Problem
        and "Roblox does not load a file from writefile and getcustomasset, so nothing proves that files are on the disk. Look at the results of getcustomasset and writefile first"
end

local function IsNativeReader(Test: Types.Test, Write: Write, Read: Read): boolean
    local Path: string, Data: string = Test:Path(".txt"), Values.RandomName(30)

    for _ = 1, 2 do
        if pcall(Read, Path) then
            return false
        end
    end

    pcall(Write, Path, Data)

    local Success: boolean, Text: unknown = pcall(Read, Path)

    return Success and Text == Data and Witness.IsNative(Witness.Game(Test), Read)
end

Assets.NeedDisk = Proof.Once(function(Test: Types.Test): string?
    local Write, Read, GetAsset = Test:Find("writefile"), Test:Find("readfile"), Test:Find("getcustomasset")

    if Write and GetAsset and CanReadSounds(Test) then
        return FindDoubt(Test, Write, GetAsset)
    elseif Write and Read and IsNativeReader(Test, Write, Read) then
        return nil
    end

    return "nothing proves that the files are on the disk. Roblox must load a sound from writefile and getcustomasset, or readfile must be a C function"
end)

return Assets

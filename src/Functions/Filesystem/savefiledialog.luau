local FileDialogs = require("@finalUNC/Support/Files/FileDialogs")
local Types = require("@finalUNC/Types")

local Definition: Types.Definition = {
    Name = "savefiledialog",
    Category = "Filesystem",
    Tier = "Standard",
    Device = "Computer",
    Lane = "Solo",
    Timeout = 75,
    OptIn = "Prompt",
    Purpose = "Shows the window of the system to save a file and returns the place that the user chose",
    Signature = "savefiledialog(Options: any?): any?",
    Cases = {
        {
            Name = "Cancel gives nothing",
            Level = "Core",
            Expect = "the call waits for the user, and a click on Cancel gives nil or an empty table",
            Fix = "On Windows, show IFileSaveDialog and wait for it. Show returns HRESULT_FROM_WIN32(ERROR_CANCELLED) after Cancel: return nil then, write no file, and do not raise an error. On macOS, show NSSavePanel and return nil when its result is NSModalResponseCancel",
            Run = FileDialogs.CheckCancel,
        },
        {
            Name = "the game continues while the window is open",
            Level = "Strict",
            Expect = "only the calling thread waits, and at least 5 frames run in one second",
            Fix = "Call Show on a worker thread that called CoInitializeEx with COINIT_APARTMENTTHREADED. Yield the Luau thread and resume it on the scheduler with the result. On macOS, open the panel on the main thread with beginWithCompletionHandler, because runModal stops the game",
            Run = FileDialogs.CheckFrames,
        },
    },
}

return Definition

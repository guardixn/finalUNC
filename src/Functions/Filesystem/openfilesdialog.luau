local FileDialogs = require("@finalUNC/Support/Files/FileDialogs")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"openfilesdialog">

local Definition: Types.Definition = {
    Name = "openfilesdialog",
    Category = "Filesystem",
    Tier = "Standard",
    Lane = "Solo",
    Timeout = 75,
    OptIn = "Prompt",
    Purpose = "Shows the window of the system to open files and returns all files that the user chose",
    Signature = "openfilesdialog(Options: any?): {any}?",
    Cases = {
        {
            Name = "Cancel gives nothing",
            Level = "Core",
            Expect = "the call waits for the user, and a click on Cancel gives nil or an empty table",
            Fix = "On Windows, show IFileOpenDialog with FOS_ALLOWMULTISELECT and wait for it. After Cancel, return nil and do not raise an error. On macOS, show NSOpenPanel with allowsMultipleSelection and return nil when its result is NSModalResponseCancel",
            Run = FileDialogs.CheckCancel,
        },
        {
            Name = "chosen files give a list",
            Level = "Core",
            Expect = "after you choose two files, the result is an array with one entry for each file. One file gives an array too",
            Fix = "Read the files with GetResults and IShellItemArray::GetItemAt, not with GetResult. Return an array also for one file, so that a script can always loop over it. On macOS, read URLs of the panel, not URL",
            Run = function(Test: Test)
                local Title: string =
                    `finalUNC: choose two files with {FileDialogs.SelectKey()}. Nothing happens to them`
                local List = Test:Type(FileDialogs.Choose(Test, Title), "table", "the result after a choice")

                Test:Differs(List[1], nil, "entry 1 of the result")

                if List[2] == nil then
                    Test:Note("The list has one entry. If you chose two files, the executor lost one of them")
                end
            end,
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

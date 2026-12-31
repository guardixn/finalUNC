local WindowTypes = require("@finalUNC/Window/Types")

type View = WindowTypes.View

export type Entry = {
    Title: string,
    Text: string,
    Action: (View) -> (),
}

local Entries = {}

Entries.Run = {
    {
        Title = "Failed functions",
        Text = "",
        Action = function(View: View): ()
            View:RunFailures()
        end,
    },
    {
        Title = "Standard functions",
        Text = "What every executor should have. This is the score.",
        Action = function(View: View): ()
            View:Restart("Standard")
        end,
    },
    {
        Title = "All functions",
        Text = "The standard and all extras.",
        Action = function(View: View): ()
            View:Restart("All")
        end,
    },
    {
        Title = "Every single test",
        Text = "Always strict, and no setting skips a check. A weak executor can crash, some checks ask you a question, and the last ones rejoin the game.",
        Action = function(View: View): ()
            View:Restart("Everything")
        end,
    },
} :: { Entry }

Entries.Share = {
    {
        Title = "Result link",
        Text = "A web page with your result. Post it anywhere.",
        Action = function(View: View): ()
            View:CopyLink()
        end,
    },
    {
        Title = "Verified link",
        Text = "Only in the lobby. Its server checks and saves the result.",
        Action = function(View: View): ()
            View:CopyVerifiedLink()
        end,
    },
    {
        Title = "Full report",
        Text = "Every check as text, with the reasons and the fixes.",
        Action = function(View: View): ()
            View:Copy(View.Settings.FullText, "the full report")
        end,
    },
} :: { Entry }

return Entries

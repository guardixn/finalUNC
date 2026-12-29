local Env: {[string]: any} = Import("Core/Env")

return {
    Name = "SaveInstanceOptions.new",
    Category = "Scripts",
    Tier = "Extended",
    Purpose = "Makes an object with the default settings for saveinstance",
    Signature = "SaveInstanceOptions.new(): SaveInstanceOptions",
    Cases = {
        {
            Name = "has the documented defaults",
            Level = "Core",
            Expect = "FilePath is an empty string, DecompileScripts is true and SaveNilInstances is false",
            Fix = "Set every field when you make the object. A caller that changes one field depends on the defaults of the others",
            Run = function(Test: any)
                local Options: any = Test:Runs("SaveInstanceOptions.new", Test.Target)

                Test:Differs(Options, nil, "the options object")
                Test:Equal(Options.FilePath, "", "FilePath")
                Test:Equal(Options.DecompileScripts, true, "DecompileScripts")
                Test:Equal(Options.SaveNilInstances, false, "SaveNilInstances")
            end
        },
        {
            Name = "keeps the values that you set",
            Level = "Core",
            Expect = "FilePath and DisableCompression give the values that were written to them",
            Fix = "Store each written field in the object. saveinstance reads the same storage later",
            Run = function(Test: any)
                local Options: any, Name: string = Test:Runs("SaveInstanceOptions.new", Test.Target), Test:Random()

                Test:Differs(Options, nil, "the options object")
                Test:Runs("a write to FilePath", Env.NewIndex, Options, "FilePath", Name)
                Test:Runs("a write to DisableCompression", Env.NewIndex, Options, "DisableCompression", true)
                Test:Equal(Options.FilePath, Name, "FilePath")
                Test:Equal(Options.DisableCompression, true, "DisableCompression")
            end
        },
        {
            Name = "makes separate objects",
            Level = "Strict",
            Expect = "a change to one object does not change another object",
            Fix = "Allocate new storage in each call. Do not return one shared object",
            Run = function(Test: any)
                local First: any = Test:Runs("the first SaveInstanceOptions.new", Test.Target)
                local Second: any = Test:Runs("the second SaveInstanceOptions.new", Test.Target)

                Test:Runs("a write to FilePath", Env.NewIndex, First, "FilePath", Test:Random())
                Test:Equal(Second.FilePath, "", "FilePath of the second object")
            end
        },
        {
            Name = "takes a complete IgnoreList",
            Level = "Strict",
            Expect = "after you assign a table with a Folder, IgnoreList contains the Folder",
            Fix = "Copy the instances from the assigned table, and build a table from them when the field is read",
            Run = function(Test: any)
                local Options: any, Folder: any = Test:Runs("SaveInstanceOptions.new", Test.Target), Test:Make("Folder")

                Test:Runs("a write to IgnoreList", Env.NewIndex, Options, "IgnoreList", {Folder})
                Test:Contains(Options.IgnoreList, Folder, "IgnoreList")
            end
        },
        {
            Name = "IgnoreList is a read-only copy",
            Level = "Strict",
            Expect = "table.insert on the table that you read raises an error, because it cannot change the options",
            Fix = "Freeze the copy that the read returns. Without this, a change to the copy is lost and nobody sees why",
            Run = function(Test: any)
                local Options: any = Test:Runs("SaveInstanceOptions.new", Test.Target)
                local List: any = Test:Type(Options.IgnoreList, "table", "IgnoreList")

                Test:Rejects("table.insert on IgnoreList", table.insert, List, Test:Make("Folder"))
            end
        }
    }
}
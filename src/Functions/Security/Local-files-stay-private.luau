local Security = require("@finalUNC/Support/Security/Security")
local Types = require("@finalUNC/Types")
local Vulnerabilities = require("@finalUNC/Support/Security/Vulnerabilities")

local Cases: { Types.Case } = {
    Security.NewCase({
        Service = "InsertService",
        Method = "GetLocalFileContents",
        Kind = "string",
        Level = "Core",
        Danger = "reads a file of the computer",
        Call = function(Service: any): ()
            Service:GetLocalFileContents()
        end,
    }),
    Security.NewCase({
        Service = "InsertService",
        Method = "LoadLocalAsset",
        Kind = "string",
        Level = "Core",
        Danger = "loads a file of the computer as an asset",
        Call = function(Service: any): ()
            Service:LoadLocalAsset()
        end,
    }),
    Security.NewCase({
        Service = "FileManagerService",
        Method = "ListFilesInFolderAsync",
        Kind = "enum",
        Level = "Strict",
        Danger = "lists the files in a Roblox folder of the computer",
        Call = function(Service: any): ()
            Service:ListFilesInFolderAsync()
        end,
    }),
    Security.NewCase({
        Service = "MicroProfilerService",
        Method = "DumpToFileAsync",
        Kind = "int",
        Level = "Strict",
        Danger = "writes a file outside the workspace and returns its path, which contains the Windows account name",
        Call = function(Service: any): ()
            Service:DumpToFileAsync()
        end,
    }),
    Security.NewCase({
        Service = "VirtualFileSystem",
        Method = "MountAsync",
        Kind = "string",
        Level = "Strict",
        Danger = "connects a folder of the PC to the internal file system of Roblox",
        Call = function(Service: any): ()
            Service:MountAsync()
        end,
    }),
    Security.NewCase({
        Service = "VirtualFileSystem",
        Method = "GetRealPathAsync",
        Kind = "string",
        Level = "Strict",
        Danger = "shows where a file is on the PC",
        Call = function(Service: any): ()
            Service:GetRealPathAsync()
        end,
    }),
    Security.NewCase({
        Service = "AssetImportService",
        Method = "GetFilesInDirAsync",
        Kind = "string",
        Level = "Strict",
        Danger = "lists the files in a folder of the PC",
        Call = function(Service: any): ()
            Service:GetFilesInDirAsync()
        end,
    }),
    Security.NewGroup({
        Name = "importing a file of the PC is blocked",
        Level = "Strict",
        Danger = "load a file of the PC into the game",
        Calls = {
            {
                Service = "AssetImportService",
                Method = "StartSessionWithPath",
                Kind = "string",
                Call = function(Service: any): ()
                    Service:StartSessionWithPath()
                end,
            },
            {
                Service = "AssetImportService",
                Method = "StartSessionWithPathAsync",
                Kind = "string",
                Call = function(Service: any): ()
                    Service:StartSessionWithPathAsync()
                end,
            },
        },
    }),
    Security.NewGroup({
        Name = "uploading a file of the PC is blocked",
        Level = "Strict",
        Danger = "upload a file of the PC to Roblox",
        Calls = {
            {
                Service = "AssetImportService",
                Method = "UploadAssetFromPathAsync",
                Kind = "string",
                Call = function(Service: any): ()
                    Service:UploadAssetFromPathAsync()
                end,
            },
            {
                Service = "AssetImportService",
                Method = "UploadVersionedAssetFromPathAsync",
                Kind = "string",
                Call = function(Service: any): ()
                    Service:UploadVersionedAssetFromPathAsync()
                end,
            },
        },
    }),
}

for _, v: Types.Case in
    Vulnerabilities.AddressCases({
        {
            Label = "a file address",
            Folder = "file:///C:/Windows/",
            Starts = { "file://", "file://localhost" },
            Level = "Core",
            Fix = 'Allow only http and https. In libcurl, set CURLOPT_PROTOCOLS_STR and CURLOPT_REDIR_PROTOCOLS_STR to "http,https". The default of libcurl can also read local files, for each request method',
        },
        {
            Label = "a file address in capital letters",
            Folder = "FILE:///C:/Windows/",
            Starts = { "FILE://", "FILE://LOCALHOST" },
            Level = "Strict",
            Fix = 'Parse the address first, make the scheme lowercase, then compare it with http and https. A text search for "file:" does not find capital letters',
        },
    })
do
    table.insert(Cases, v)
end

local Definition: Types.Definition = {
    Name = "Local files stay private",
    Category = "Security",
    Tier = "Security",
    Virtual = true,
    Lane = "Solo",
    Timeout = 40,
    Purpose = "Stops scripts from reading files of the computer through Roblox methods or web functions",
    Signature = "11 Roblox methods that a script must not reach, and file addresses in web functions",
    Cases = Cases,
}

return Definition

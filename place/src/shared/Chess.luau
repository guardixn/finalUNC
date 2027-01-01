--!strict
export type Position = {
    Board: {string},
    White: boolean,
    Rights: string,
    Pass: number,
    Quiet: number,
    Number: number
}
export type Move = {
    From: number,
    To: number,
    Promote: string?
}
type Step = {number}

local Straight: {Step} = {{1, 0}, {-1, 0}, {0, 1}, {0, -1}}
local Diagonal: {Step} = {{1, 1}, {1, -1}, {-1, 1}, {-1, -1}}
local Around: {Step} = {{1, 0}, {-1, 0}, {0, 1}, {0, -1}, {1, 1}, {1, -1}, {-1, 1}, {-1, -1}}
local Jumps: {Step} = {{1, 2}, {2, 1}, {2, -1}, {1, -2}, {-1, -2}, {-2, -1}, {-2, 1}, {-1, 2}}
local Slides: {[string]: {Step}} = {R = Straight, B = Diagonal, Q = Around}
local Hops: {[string]: {Step}} = {N = Jumps, K = Around}
local Corners: {[number]: string} = {[1] = "Q", [8] = "K", [57] = "q", [64] = "k"}
local QuietLimit: number = 100

local Chess = {
    Start = "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1",
    Promotions = {"Q", "R", "B", "N"}
}

local function IsWhite(Piece: string): boolean
    return Piece ~= "" and Piece == string.upper(Piece)
end

local function Shift(Square: number, Step: Step): number?
    local File: number, Rank: number = (Square - 1) % 8 + Step[1], (Square - 1) // 8 + Step[2]
    if File < 0 or File > 7 or Rank < 0 or Rank > 7 then
        return nil
    end

    return Rank * 8 + File + 1
end

local function ToName(Square: number): string
    return string.char(97 + (Square - 1) % 8) .. tostring((Square - 1) // 8 + 1)
end

local function ToSquare(Name: string): number
    local File: number, Rank: number = string.byte(Name, 1, 2)

    return (Rank - 49) * 8 + File - 96
end

function Chess.Read(Text: string): Position?
    local Rows: string?, Turn: string?, Rights: string?, Pass: string?, Quiet: string?, Number: string? =
        string.match(Text, "^([%w/]+) ([wb]) ([KQkq%-]+) (%S+) (%d+) (%d+)$")
    if not Rows or not Turn or not Rights or not Pass then
        return nil
    end

    local Board: {string}, Rank: number = table.create(64, ""), 7
    for Row: string in string.gmatch(Rows, "[^/]+") do
        local File: number = 1
        for Letter: string in string.gmatch(Row, ".") do
            local Gap: number? = tonumber(Letter)
            if not Gap then
                Board[Rank * 8 + File] = Letter
            end

            File += Gap or 1
        end

        Rank -= 1
    end

    return {
        Board = Board,
        White = Turn == "w",
        Rights = Rights == "-" and "" or Rights,
        Pass = string.find(Pass, "^[a-h][1-8]$") and ToSquare(Pass) or 0,
        Quiet = tonumber(Quiet) or 0,
        Number = tonumber(Number) or 1
    }
end

function Chess.Write(Position: Position): string
    local Rows: {string} = {}
    for Rank = 7, 0, -1 do
        local Row: string, Gap: number = "", 0
        for File = 1, 8 do
            local Piece: string = Position.Board[Rank * 8 + File]
            if Piece == "" then
                Gap += 1
                continue
            end

            Row ..= `{Gap > 0 and Gap or ""}{Piece}`
            Gap = 0
        end

        table.insert(Rows, `{Row}{Gap > 0 and Gap or ""}`)
    end

    local Turn: string, Rights: string = Position.White and "w" or "b", Position.Rights == "" and "-" or Position.Rights
    local Pass: string = Position.Pass > 0 and ToName(Position.Pass) or "-"

    return `{table.concat(Rows, "/")} {Turn} {Rights} {Pass} {Position.Quiet} {Position.Number}`
end

local function Hits(Board: {string}, Square: number, Steps: {Step}, Far: boolean, Kinds: string, White: boolean): boolean
    for _, Step: Step in Steps do
        local Next: number? = Shift(Square, Step)
        while Next do
            local Piece: string = Board[Next]
            if Piece ~= "" then
                if IsWhite(Piece) == White and string.find(Kinds, string.upper(Piece), 1, true) then
                    return true
                end

                break
            end

            Next = Far and Shift(Next, Step) or nil
        end
    end

    return false
end

local function IsAttacked(Board: {string}, Square: number, White: boolean): boolean
    local Back: number = White and -1 or 1

    return Hits(Board, Square, Jumps, false, "N", White)
        or Hits(Board, Square, Around, false, "K", White)
        or Hits(Board, Square, {{1, Back}, {-1, Back}}, false, "P", White)
        or Hits(Board, Square, Straight, true, "RQ", White)
        or Hits(Board, Square, Diagonal, true, "BQ", White)
end

function Chess.IsCheck(Position: Position, White: boolean): boolean
    local King: number? = table.find(Position.Board, White and "K" or "k")

    return King ~= nil and IsAttacked(Position.Board, King, not White)
end

function Chess.Play(Position: Position, Move: Move): Position
    local Board: {string}, White: boolean = table.clone(Position.Board), Position.White
    local Piece: string, Taken: string = Board[Move.From], Board[Move.To]
    local Kind: string, Pass: number, Rights: string = string.upper(Piece), 0, Position.Rights
    Board[Move.From] = ""
    Board[Move.To] = Piece

    if Kind == "P" then
        if Move.To == Position.Pass then
            Board[Move.To + (White and -8 or 8)] = ""
        elseif math.abs(Move.To - Move.From) == 16 then
            Pass = (Move.From + Move.To) // 2
        elseif Move.Promote then
            Board[Move.To] = White and Move.Promote or string.lower(Move.Promote)
        end
    elseif Kind == "K" then
        Rights = string.gsub(Rights, White and "[KQ]" or "[kq]", "")
        if math.abs(Move.To - Move.From) == 2 then
            local Short: boolean = Move.To > Move.From
            local Corner: number = Short and Move.To + 1 or Move.To - 2
            Board[(Move.From + Move.To) // 2] = Board[Corner]
            Board[Corner] = ""
        end
    end

    for _, v: number in {Move.From, Move.To} do
        if Corners[v] then
            Rights = string.gsub(Rights, Corners[v], "")
        end
    end

    return {
        Board = Board,
        White = not White,
        Rights = Rights,
        Pass = Pass,
        Quiet = (Kind == "P" or Taken ~= "") and 0 or Position.Quiet + 1,
        Number = Position.Number + (White and 0 or 1)
    }
end

local function AddPawn(Position: Position, From: number, Add: (To: number) -> ()): ()
    local Board: {string}, White: boolean = Position.Board, Position.White
    local Ahead: number, Home: number = White and 1 or -1, White and 1 or 6
    local Next: number? = Shift(From, {0, Ahead})
    if Next and Board[Next] == "" then
        Add(Next)

        local Far: number? = Shift(Next, {0, Ahead})
        if (From - 1) // 8 == Home and Far and Board[Far] == "" then
            Add(Far)
        end
    end

    for _, Side: number in {-1, 1} do
        local To: number? = Shift(From, {Side, Ahead})
        if To and (To == Position.Pass or Board[To] ~= "" and IsWhite(Board[To]) ~= White) then
            Add(To)
        end
    end
end

local function AddCastles(Position: Position, From: number, Add: (To: number) -> ()): ()
    local Board: {string}, White: boolean = Position.Board, Position.White
    local function CanCastle(Right: string, Empty: {number}, Path: {number}): boolean
        if not string.find(Position.Rights, White and Right or string.lower(Right), 1, true) then
            return false
        end

        for _, v: number in Empty do
            if Board[From + v] ~= "" then
                return false
            end
        end

        for _, v: number in Path do
            if IsAttacked(Board, From + v, not White) then
                return false
            end
        end

        return true
    end

    if CanCastle("K", {1, 2}, {0, 1, 2}) then
        Add(From + 2)
    end

    if CanCastle("Q", {-1, -2, -3}, {0, -1, -2}) then
        Add(From - 2)
    end
end

function Chess.GetMoves(Position: Position, Only: number?): {Move}
    local Board: {string}, White: boolean = Position.Board, Position.White
    local Moves: {Move} = {}

    for From: number, Piece: string in Board do
        if Piece == "" or IsWhite(Piece) ~= White or Only and Only ~= From then
            continue
        end

        local Kind: string = string.upper(Piece)
        local function Add(To: number): ()
            local Last: boolean = Kind == "P" and (To <= 8 or To > 56)
            if Chess.IsCheck(Chess.Play(Position, {From = From, To = To}), White) then
                return
            end

            for _, v: string in Last and Chess.Promotions or {""} do
                table.insert(Moves, {From = From, To = To, Promote = Last and v or nil})
            end
        end

        if Kind == "P" then
            AddPawn(Position, From, Add)
            continue
        end

        for _, Step: Step in Slides[Kind] or Hops[Kind] or {} do
            local To: number? = Shift(From, Step)
            while To and (Board[To] == "" or IsWhite(Board[To]) ~= White) do
                Add(To)
                To = Slides[Kind] and Board[To] == "" and Shift(To, Step) or nil
            end
        end

        if Kind == "K" then
            AddCastles(Position, From, Add)
        end
    end

    return Moves
end

local function IsBare(Board: {string}): boolean
    local Minor: number = 0
    for _, v: string in Board do
        local Kind: string = string.upper(v)
        if Kind == "B" or Kind == "N" then
            Minor += 1
        elseif Kind ~= "" and Kind ~= "K" then
            return false
        end
    end

    return Minor < 2
end

-- The same position is the same text without the two counters
function Chess.GetKey(Position: Position): string
    return (string.gsub(Chess.Write(Position), " %d+ %d+$", ""))
end

function Chess.GetEnd(Position: Position, Times: number): string?
    if #Chess.GetMoves(Position) == 0 then
        return Chess.IsCheck(Position, Position.White) and "Checkmate" or "Stalemate"
    end

    return Position.Quiet >= QuietLimit and "Fifty moves" or Times >= 3 and "Same position" or IsBare(Position.Board) and "Too few pieces" or nil
end

return Chess

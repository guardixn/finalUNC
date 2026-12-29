--!strict
export type Update = (DeltaTime: number, Time: number) -> ()
export type Seen = () -> boolean
export type Settings = {
    Particles: number,
    Snow: number,
    Television: number,
    Canvas: number,
    Aurora: number,
    Lanterns: boolean,
    FireMoves: boolean,
    LampShadows: boolean,
    Bloom: boolean,
    Props: number,
    Trees: number,
    Exposure: number
}
export type Listener = (Settings: Settings) -> ()
export type Context = {
    Every: (Name: string, Rate: number, Function: Update, IsSeen: Seen?) -> (),
    OnQuality: (Function: Listener) -> (),
    Folder: (Name: string) -> Instance
}
export type Module = {
    Start: (Context: Context) -> ()
}

return {}
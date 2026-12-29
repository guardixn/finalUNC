--!strict
export type Stage = {
    Folder: Folder,
    Dice: Random,
    Length: number,
    Share: number
}
export type Act = {
    Draw: (Elapsed: number, DeltaTime: number) -> (),
    Stop: (() -> ())?
}
export type Event = {
    New: (Stage: Stage) -> Act
}

return {}
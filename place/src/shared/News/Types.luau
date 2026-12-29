--!strict
export type Person = {
    Name: string,
    Role: string,
    Voice: string,
    Rate: number,
    Pitch: number?,
    Speed: number?
}
export type Page = {
    Text: string,
    Start: number,
    Length: number
}
export type Line = {
    Text: string,
    Speaker: string,
    Start: number,
    Length: number,
    Pages: {Page}?
}
export type Story = {
    Title: string,
    Tag: string,
    Picture: string,
    Tint: Color3,
    Lines: {string},
    Field: string?,
    Guest: string?,
    Breaking: boolean?
}
export type Place = {
    Name: string,
    Sky: string,
    Low: number
}
export type Forecast = {
    Title: string,
    Lines: {string},
    Places: {Place}
}
export type Advert = {
    Product: string,
    Slogan: string,
    Picture: string,
    Tint: Color3,
    Price: string,
    Text: string
}
export type Report = {
    At: number,
    Text: string
}
export type Event = {
    Length: number,
    Title: string,
    Tag: string,
    Anchor: string,
    Tint: Color3,
    Announcement: string,
    Reports: {Report},
    After: {Story},
    Ticker: {string}
}
export type Show = {
    Name: string,
    Slogan: string,
    Host: string,
    Opening: number,
    Block: number,
    InOrder: boolean,
    Shots: {Shot}
}
export type Shot = {
    Kind: string,
    Show: string,
    Index: number,
    Length: number,
    Anchor: string,
    Lines: {Line},
    Title: string,
    Story: Story?,
    Event: string?
}

return {}
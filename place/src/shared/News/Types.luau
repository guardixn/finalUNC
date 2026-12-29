--!strict
export type Person = {
    Name: string,
    Role: string,
    Voice: string,
    Rate: number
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
    Pages: {Page}
}
export type Story = {
    Title: string,
    Tag: string,
    Picture: string,
    Tint: Color3,
    Lines: {string},
    Field: string?,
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
export type Shot = {
    Kind: string,
    Start: number,
    Length: number,
    Index: number,
    Anchor: string,
    Lines: {Line},
    Next: string
}

return {}
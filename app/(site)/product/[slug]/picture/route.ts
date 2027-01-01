import I from '../opengraph-image'
// The same sharing picture at a fixed address, for the Share page
export const GET=(_:Request,{params}:{params:Promise<{slug:string}>})=>I({params})

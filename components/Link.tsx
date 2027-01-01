import NextLink from 'next/link'; import type { ComponentProps } from 'react'
// Next.js asks the server about every link it can see. We switch that off, because Fast.tsx loads only the few pages people are likely to open, and loads them fully.
export default function Link(p:ComponentProps<typeof NextLink>){return <NextLink prefetch={false} {...p}/>}

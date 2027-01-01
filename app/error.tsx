'use client'
export default function E({reset}:{reset:()=>void}){return <div className="wrap page" style={{textAlign:'center',paddingTop:60}}><h1>Something went wrong</h1><p className="mut" style={{margin:'10px 0 20px'}}>Please try again. If it keeps happening, tell us on the contact page.</p><button className="btn pri" onClick={reset}>Try again</button></div>}

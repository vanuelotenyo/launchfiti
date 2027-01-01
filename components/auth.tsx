'use client'
import { useState } from 'react'; import { Icon } from './Icon'
export function In({name,label,type='text',icon,...p}:any){const [s,set]=useState(false),pw=type==='password';return <div className="fl"><input id={'i-'+name} name={name} type={pw&&s?'text':type} placeholder=" " required {...p}/><label htmlFor={'i-'+name}>{label}</label>{pw?<button type="button" aria-label={s?'Hide password':'Show password'} aria-pressed={s} onClick={()=>set(!s)}><Icon n={s?'eye':'off'} s={18}/></button>:<span><Icon n={icon} s={18}/></span>}</div>}

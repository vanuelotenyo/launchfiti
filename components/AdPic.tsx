'use client'
import Link from './Link'; import { useMe } from './Me'; import { PicField, SizeGuide } from './Pic'
// Only members can upload, so strangers cannot fill our storage
export function AdPic(){const m=useMe();return <fieldset><legend style={{marginBottom:8}}>Advert picture</legend><SizeGuide ad/>{m.id?<PicField uid={m.id} label="Your picture (optional)" hint="Drop it here or press to choose."/>:<p className="hint" style={{marginTop:10}}><Link className="link" href="/login?next=/advertise">Log in</Link> to add your picture now, or send it later when we email you.</p>}</fieldset>}

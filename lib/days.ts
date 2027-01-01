// Days in East Africa Time, oldest first
export const dayList=(n:number,back=0)=>Array.from({length:n},(_,i)=>new Date(Date.now()+3*36e5-(back+n-1-i)*864e5).toISOString().slice(0,10))
export const eatDay=(t:string)=>new Date(new Date(t).getTime()+3*36e5).toISOString().slice(0,10)
export const perDay=(days:string[],rows:{d:string,n:number}[])=>{const m=new Map<string,number>();for(const r of rows)m.set(r.d,(m.get(r.d)||0)+r.n);return days.map(d=>m.get(d)||0)}
export const sum=(l:number[])=>l.reduce((a,b)=>a+b,0)

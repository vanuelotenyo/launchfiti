import 'server-only'
// Supabase sends 1,000 rows at a time
export async function allRows(q:(a:number,b:number)=>any,max=5000){const r:any[]=[];for(let o=0;o<max;o+=1000){const {data,error}=await q(o,o+999);if(error||!data?.length)break;r.push(...data);if(data.length<1000)break}return r}

// The five ways to start a listing. Used by the Get listed page and the form.
export const KINDS:Record<string,{t:string,d:string,b:string,i:string,type:string,sale?:boolean}>={
  saas:{t:'Business software',d:'POS, school, SACCO, WiFi billing, payroll and other online systems.',b:'List my software',i:'dash',type:'SaaS'},
  app:{t:'Mobile app',d:'Android and iPhone apps that people can download today.',b:'List my app',i:'phone',type:'Mobile application'},
  web:{t:'Website or directory',d:'Marketplaces, directories, blogs and online shops.',b:'List my website',i:'globe',type:'Website'},
  code:{t:'Code or template',d:'Source code, plugins, themes and templates you sell or share.',b:'List my code',i:'code',type:'Source code'},
  sell:{t:'Sell my business',d:'Hand over your website, app or software to a new owner.',b:'Sell my business',i:'handshake',type:'Online business',sale:true}}
export const seed=(q:{t?:string,link?:string})=>{const k=KINDS[String(q.t||'')],l=String(q.link||'').trim().slice(0,300);return {...(k?{product_type:k.type,...(k.sale?{sale:{on:true,negotiable:true}}:{})}:{}),...(l?{website_url:/^https?:\/\//i.test(l)?l:'https://'+l}:{})}}

// Vercel Node.js Function. Only a fixed YouTube search endpoint; never expose the API key.
const memo=new Map(), limits=new Map(), pending=new Map();
const TTL=300000, WINDOW=60000;
function send(res,status,body,cache=false){res.setHeader('Content-Type','application/json; charset=utf-8');res.setHeader('Cache-Control','no-store');if(cache)res.setHeader('Vercel-CDN-Cache-Control','public, s-maxage=300');return res.status(status).json(body)}
function tidy(m,max){while(m.size>max)m.delete(m.keys().next().value)}
function safeThumb(s){try{const u=new URL(s);return u.protocol==='https:'&&['i.ytimg.com','img.youtube.com'].includes(u.hostname)?u.href:''}catch{return ''}}
export default async function handler(req,res){
 if(req.method!=='GET'){res.setHeader('Allow','GET');return send(res,405,{error:'Gunakan GET.'})}
 const key=process.env.YOUTUBE_API_KEY?.trim();if(!key)return send(res,503,{error:'API belum dikonfigurasi oleh pemilik aplikasi.'});
 const raw=req.query?.q;if(typeof raw!=='string'||raw.length>150)return send(res,400,{error:'Kata kunci tidak valid.'});
 const q=raw.trim().replace(/\s+/g,' ').toLowerCase();if(q.length<2||q.length>100)return send(res,400,{error:'Kata kunci harus 2–100 karakter.'});
 // Referrer is not an authentication mechanism; this merely rejects obvious cross-site requests.
 if(req.headers['sec-fetch-site']==='cross-site')return send(res,403,{error:'Akses lintas situs tidak diizinkan.'});
 const now=Date.now(), hit=memo.get(q);if(hit&&hit.until>now)return send(res,200,hit.body,true);
 const ip=String(req.headers['x-vercel-forwarded-for']||req.headers['x-forwarded-for']||req.socket?.remoteAddress||'unknown').split(',')[0].trim();
 let r=limits.get(ip);if(!r||now-r.start>=WINDOW)r={start:now,n:0};if(r.n>=6){res.setHeader('Retry-After','60');return send(res,429,{error:'Terlalu banyak pencarian. Coba satu menit lagi.'})}r.n++;limits.set(ip,r);tidy(limits,1000);
 // In-instance cache/rate limits are best effort, not global across serverless instances.
 try{
  let work=pending.get(q);if(!work){work=(async()=>{
   const u=new URL('https://www.googleapis.com/youtube/v3/search');u.search=new URLSearchParams({part:'snippet',type:'video',videoCategoryId:'10',videoEmbeddable:'true',videoSyndicated:'true',maxResults:'15',regionCode:'ID',safeSearch:'moderate',q,key}).toString();
   const response=await fetch(u,{signal:AbortSignal.timeout(8000)});const data=await response.json();
   if(!response.ok){const reason=data?.error?.errors?.[0]?.reason||'';if(response.status===429||/quota|dailyLimit|rateLimit/i.test(reason))return {status:429,body:{error:'Kuota YouTube habis atau dibatasi. Audius tetap bisa digunakan.'}};if(response.status===400||response.status===403)return {status:502,body:{error:'YouTube menolak akses. Pemilik: periksa API Key, API restrictions dan Application restrictions di Google Cloud.'}};return {status:502,body:{error:'YouTube belum bisa diakses.'}};}
   const items=(Array.isArray(data.items)?data.items:[]).filter(x=>/^[A-Za-z0-9_-]{11}$/.test(x?.id?.videoId||'')).map(x=>({id:x.id.videoId,title:String(x.snippet?.title||'Video YouTube').slice(0,300),channel:String(x.snippet?.channelTitle||'YouTube').slice(0,150),thumbnail:safeThumb(x.snippet?.thumbnails?.medium?.url||x.snippet?.thumbnails?.default?.url)}));
   return {status:200,body:{items}};
  })();pending.set(q,work);work.finally(()=>pending.delete(q)).catch(()=>{});}
  const result=await work;if(result.status===200){memo.set(q,{body:result.body,until:Date.now()+TTL});tidy(memo,200)}return send(res,result.status,result.body,result.status===200);
 }catch{return send(res,502,{error:'Koneksi ke YouTube gagal. Coba kembali.'})}
}

// Public playlist reader; never proxy media or return the API key.
const memo=new Map(), pending=new Map(), limits=new Map();
const TTL=300000, WINDOW=60000;
const validId=s=>typeof s==='string'&&/^[A-Za-z0-9_-]{10,150}$/.test(s);
const validVideo=s=>typeof s==='string'&&/^[A-Za-z0-9_-]{11}$/.test(s);
function trim(m,n){while(m.size>n)m.delete(m.keys().next().value)}
function thumb(s){try{const u=new URL(s);return u.protocol==='https:'&&['i.ytimg.com','img.youtube.com'].includes(u.hostname)?u.href:''}catch{return ''}}
function send(res,status,body){res.setHeader('Content-Type','application/json; charset=utf-8');res.setHeader('Cache-Control','no-store');if(status===200)res.setHeader('Vercel-CDN-Cache-Control','public, s-maxage=300');return res.status(status).json(body)}
export default async function handler(req,res){
 if(req.method!=='GET'){res.setHeader('Allow','GET');return send(res,405,{error:'Gunakan GET.'})}
 if(req.headers['sec-fetch-site']==='cross-site')return send(res,403,{error:'Akses lintas situs tidak diizinkan.'});
 const key=process.env.YOUTUBE_API_KEY?.trim();if(!key)return send(res,503,{error:'API belum dikonfigurasi oleh pemilik aplikasi.'});
 const id=req.query?.id, page=req.query?.page??'';
 if(!validId(id)||typeof page!=='string'||page.length>500||!/^[-_A-Za-z0-9=]*$/.test(page))return send(res,400,{error:'ID playlist atau halaman tidak valid.'});
 const cacheKey=id+':'+page, now=Date.now(), hit=memo.get(cacheKey);
 if(hit&&hit.until>now)return send(res,200,hit.body);
 const ip=String(req.headers['x-vercel-forwarded-for']||req.headers['x-forwarded-for']||req.socket?.remoteAddress||'unknown').split(',')[0].trim();
 let r=limits.get(ip);if(!r||now-r.start>=WINDOW)r={start:now,n:0};if(r.n>=24){res.setHeader('Retry-After','60');return send(res,429,{error:'Terlalu banyak permintaan playlist. Coba satu menit lagi.'})}r.n++;limits.set(ip,r);trim(limits,1000);
 try{
 let work=pending.get(cacheKey);if(!work){work=(async()=>{
 const url=new URL('https://www.googleapis.com/youtube/v3/playlistItems');url.search=new URLSearchParams({part:'snippet,contentDetails,status',playlistId:id,maxResults:'50',fields:'nextPageToken,pageInfo(totalResults),items(snippet(title,channelTitle,videoOwnerChannelTitle,thumbnails,resourceId(videoId)),contentDetails(videoId),status(privacyStatus))',key,...(page?{pageToken:page}:{})}).toString();
 const response=await fetch(url,{signal:AbortSignal.timeout(8000)}), data=await response.json();
 if(!response.ok){const reason=data?.error?.errors?.[0]?.reason||'';if(response.status===429||/quota|dailyLimit|rateLimit/i.test(reason))return {status:429,body:{error:'Kuota YouTube habis atau dibatasi.'}};if(response.status===404||/playlistNotFound|playlistItemsNotAccessible|playlistOperationUnsupported/i.test(reason))return {status:404,body:{error:'Playlist tidak tersedia. Gunakan playlist Public atau Unlisted yang didukung API.'}};return {status:502,body:{error:'YouTube menolak akses playlist. Periksa link, izin playlist dan konfigurasi API.'}}}
 const raw=Array.isArray(data.items)?data.items:[],items=[];let skipped=0;
 for(const x of raw){const s=x.snippet||{},vid=x.contentDetails?.videoId||s.resourceId?.videoId;if(!validVideo(vid)||x.status?.privacyStatus==='private'||/^(deleted video|private video)$/i.test(s.title||'')){skipped++;continue}items.push({id:vid,title:String(s.title||'Video YouTube').slice(0,300),channel:String(s.videoOwnerChannelTitle||s.channelTitle||'YouTube').slice(0,150),thumbnail:thumb(s.thumbnails?.medium?.url||s.thumbnails?.default?.url)})}
 return {status:200,body:{items,skipped,nextPageToken:typeof data.nextPageToken==='string'?data.nextPageToken:'',total:Number(data.pageInfo?.totalResults)||0}};
 })();pending.set(cacheKey,work);work.finally(()=>pending.delete(cacheKey)).catch(()=>{});}
 const result=await work;if(result.status===200){memo.set(cacheKey,{body:result.body,until:Date.now()+TTL});trim(memo,200)}return send(res,result.status,result.body);
 }catch{return send(res,502,{error:'Koneksi playlist ke YouTube gagal. Coba lagi.'})}
}

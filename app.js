import {createClient} from 'https://esm.sh/@supabase/supabase-js@2.49.4';
const db=createClient('https://nckyaqngzvnsbqaptvgj.supabase.co','sb_publishable_FiiAAEAuoCY36DMBGsMKew_n3Zu8iws');
const $=id=>document.getElementById(id);
const el=(tag,txt,parent)=>{const n=document.createElement(tag);n.textContent=txt;parent.append(n);return n};
const button=(parent,label,fn)=>{const b=el('button',label,parent);b.onclick=async()=>{b.disabled=true;try{await fn()}catch(e){$('status').textContent=e.message}finally{b.disabled=false}};return b};
const check=r=>{if(r.error)throw r.error;return r.data};
const field=(p,label,value='')=>{el('label',label,p);const i=el('textarea','',p);i.value=value;return i};
const link=(p,label,url)=>{try{const u=new URL(url);if(u.protocol!=='https:')return;const a=el('a',label,p);a.href=u.href;a.rel='noopener noreferrer'}catch{}};
async function load(){
const session=check(await db.auth.getSession())?.session; const user=session?check(await db.auth.getUser())?.user:null;
const profile=user?check(await db.from('profiles').select('role,active,display_name').eq('id',user.id).maybeSingle()):null;
const admin=profile?.active&&['founder','cofounder','manager','administrator'].includes(profile.role);
$('account').replaceChildren();if(user){el('span',profile?.display_name||user.email,$('account'));button($('account'),'Ieșire',async()=>{check(await db.auth.signOut());location.reload()})}else button($('account'),'Conectare Google',async()=>check(await db.auth.signInWithOAuth({provider:'google',options:{redirectTo:location.origin+location.pathname}})));
const data=await Promise.all([db.from('announcements').select('*').order('created_at',{ascending:false}),db.from('site_rules').select('*').eq('id',1).maybeSingle(),db.from('site_settings').select('*').eq('id',1).maybeSingle(),db.from('contests').select('*'),db.from('contest_entries').select('*')]);
const [news,rules,settings,contests,entries]=data.map(check);
const a=$('announcements');a.replaceChildren();for(const n of news){if(!n.published&&!admin)continue;el('h3',n.title,a);el('p',n.content,a);if(admin){button(a,'Modifică',()=>edit(n));button(a,'Șterge',async()=>{if(confirm('Ștergi anunțul?')){check(await db.from('announcements').delete().eq('id',n.id));await load()}})}}
const r=$('rules');r.replaceChildren();for(const item of rules?.items||[])el('p',typeof item==='string'?item:JSON.stringify(item),r);
$('ip').textContent=settings?.ip||'Neconfigurat';$('discord').replaceChildren();link($('discord'),'Intră pe Discord',settings?.discord);$('shop').replaceChildren();link($('shop'),'Deschide magazinul',settings?.store);link($('shop'),'Donații',settings?.donate);
const v=$('votes');v.replaceChildren();for(const c of contests){el('h3',c.title,v);el('p',c.description||'',v);for(const e of entries.filter(e=>e.contest_id===c.id&&e.status==='approved')){el('p',e.title,v);if(e.image_url){try{const u=new URL(e.image_url);if(u.protocol==='https:'){const im=el('img','',v);im.src=u.href;im.alt=e.title;im.loading='lazy'}}catch{}}}}
const p=$('admin');p.hidden=!admin;p.replaceChildren();if(!admin)return;
el('h2','Panou administrator',p);const editor=el('div','',p);
function edit(n={}){editor.replaceChildren();const t=field(editor,'Titlu',n.title),c=field(editor,'Conținut',n.content);button(editor,'Publică',async()=>{const row={title:t.value,content:c.value,published:true};check(await(n.id?db.from('announcements').update(row).eq('id',n.id):db.from('announcements').insert({...row,created_by:user.id})));await load()})}
button(p,'Anunț nou',()=>edit());const rr=field(p,'Regulament – o regulă pe linie',(rules?.items||[]).map(x=>typeof x==='string'?x:JSON.stringify(x)).join('\n'));button(p,'Salvează regulament',async()=>{check(await db.from('site_rules').upsert({id:1,items:rr.value.split('\n').filter(Boolean)}));await load()});
const fields={};for(const k of ['ip','discord','store','donate','vote','logo'])fields[k]=field(p,k,settings?.[k]||'');button(p,'Salvează setări',async()=>{check(await db.from('site_settings').upsert({id:1,...Object.fromEntries(Object.entries(fields).map(([k,i])=>[k,i.value]))}));await load()});
}
load().catch(e=>{$('status').textContent=e.message});

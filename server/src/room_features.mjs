import {requireContact} from './contact_preferences.mjs';
import {decorateRoomUsers,policyFields,roomCosmetics} from './room_policy.mjs';
import {giftProgress} from './identity_catalog.mjs';
import {randomUUID,randomInt} from 'node:crypto';
import {ApiError,hashPassword,verifyPassword} from './security.mjs';
import {uploadWithDigest} from './media_intents.mjs';
import {advancedLevelSpecs,charismaRatio,giftCatalog,isRoomStaff,roleRank,roomBackgroundCatalog,welcomeCoins,dailyCoins} from './room_catalog.mjs';
const now=(delta=0)=>new Date(Date.now()+delta).toISOString();
const baghdadDay=(ms=Date.now())=>new Date(ms+3*3600000).toISOString().slice(0,10);
const baghdadHour=(ms=Date.now())=>new Date(ms+3*3600000).toISOString().slice(0,13);
const dailyStayXpCap=5000,dailyGiftXpCap=120000,dailyTotalXpCap=125000;
const dailyChestSpecs=Object.freeze([
 {index:0,requiredSeconds:60,rewardCoins:15},
 {index:1,requiredSeconds:300,rewardCoins:25},
 {index:2,requiredSeconds:600,rewardCoins:40},
 {index:3,requiredSeconds:900,rewardCoins:60},
 {index:4,requiredSeconds:1500,rewardCoins:90},
 {index:5,requiredSeconds:2400,rewardCoins:130},
]);
const vipChestSpecs=Object.freeze([
 {index:0,requiredSeconds:300,rewardCoins:100},
 {index:1,requiredSeconds:1200,rewardCoins:220},
]);
const emojiReactions=Object.freeze({
 thanks:{badge:'🙏',text:'شكراً!'},
 laugh:{badge:'😆',text:'ضحك'},
 party:{badge:'🥳',text:'احتفال!'},
 love:{badge:'😘',text:'أحبك'},
 cupid:{badge:'💘',text:'رمح الحب'},
 dj:{badge:'🎧',text:'DJ في الروم'},
 calm:{badge:'😌',text:'رايق'},
 think:{badge:'🤔',text:'أفكر'},
 wink:{badge:'😜',text:'غمزة'},
 shock:{badge:'😱',text:'مصدوم!'},
 cry:{badge:'😭',text:'بكاء'},
 angry:{badge:'😡',text:'غاضب!'},
});
const fail=(status,code,message)=>{throw new ApiError(status,code,message);};
const uuid=v=>typeof v==='string'&&/^[a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12}$/.test(v);
const fields=(d,allowed)=>{if(Object.keys(d).some(k=>!allowed.includes(k)))fail(400,'VALIDATION','طلب الغرفة غير صحيح.');};
const text=(s,max,min=0)=>{
 if(typeof s!=='string')fail(400,'VALIDATION','النص غير صحيح.');
 const v=s.trim().normalize('NFC');
 if([...v].length<min||[...v].length>max||/[\u0000-\u0008\u000b\u000c\u000e-\u001f\u007f]/.test(v))fail(400,'VALIDATION','طول النص أو محتواه غير صحيح.');
 return v;
};
export function createRoomFeatures({database,storage,usersByIds,job,bump,remove}){
 async function ensureDailyRow(db,userId,day=baghdadDay()){
  await db.query('INSERT INTO tomi_room_daily_tasks(user_id,day,last_tick_at) VALUES(?,?,?) ON CONFLICT(user_id,day) DO NOTHING',[userId,day,now()]);
  return (await db.query('SELECT * FROM tomi_room_daily_tasks WHERE user_id=? AND day=?',[userId,day])).rows[0];
 }
 async function tickStay(db,userId,r=null){
  const day=baghdadDay(),currentIso=now(),currentMs=Date.parse(currentIso);
  const row=await ensureDailyRow(db,userId,day);
  const lastMs=row.last_tick_at?Date.parse(row.last_tick_at):currentMs;
  const delta=Number.isFinite(lastMs)?Math.max(0,Math.min(45,Math.floor((currentMs-lastMs)/1000))):0;
  await db.query('UPDATE tomi_room_daily_tasks SET stay_seconds=stay_seconds+?,last_tick_at=? WHERE user_id=? AND day=?',[delta,currentIso,userId,day]);
  if(r&&r.tier==='advanced'){
   const hourKey=baghdadHour(currentMs);
   await db.query('INSERT INTO tomi_room_stay_xp(room_id,user_id,day,hour_key,last_tick_at) VALUES(?,?,?,?,?) ON CONFLICT(room_id,user_id,day) DO NOTHING',[r.id,userId,day,hourKey,currentIso]);
   const sRow=(await db.query('SELECT * FROM tomi_room_stay_xp WHERE room_id=? AND user_id=? AND day=?',[r.id,userId,day])).rows[0];
   const sameHour=sRow.hour_key===hourKey;
   const baseSeconds=sameHour?Number(sRow.hour_seconds):0;
   const alreadyAwarded=sameHour&&!!Number(sRow.awarded_in_hour);
   const sLastMs=sRow.last_tick_at?Date.parse(sRow.last_tick_at):currentMs;
   const sDelta=Number.isFinite(sLastMs)?Math.max(0,Math.min(45,Math.floor((currentMs-sLastMs)/1000))):0;
   const newHourSeconds=baseSeconds+sDelta;
   let nextAwarded=alreadyAwarded?1:0;
   if(!alreadyAwarded&&newHourSeconds>=300){
    nextAwarded=1;
    const vip=await isVipUser(db,r,userId);
    const wantXp=vip?10:5;
    const usedStay=Number((await db.query("SELECT COALESCE(SUM(xp),0) n FROM tomi_room_xp_ledger WHERE room_id=? AND day=? AND kind='stay'",[r.id,day])).rows[0].n);
    const grant=Math.min(wantXp,Math.max(0,dailyStayXpCap-usedStay));
    if(grant>0){
     await db.query("INSERT INTO tomi_room_xp_ledger(id,room_id,user_id,day,kind,xp,created_at) VALUES(?,?,?,?,'stay',?,?)",[randomUUID(),r.id,userId,day,grant,currentIso]);
    }
   }
   await db.query('UPDATE tomi_room_stay_xp SET hour_key=?,hour_seconds=?,last_tick_at=?,awarded_in_hour=? WHERE room_id=? AND user_id=? AND day=?',[hourKey,newHourSeconds,currentIso,nextAwarded,r.id,userId,day]);
  }
 }
 async function markTask(db,userId,column){
  if(!['followed_room','sent_gift','sent_message'].includes(column))return;
  const day=baghdadDay();
  await ensureDailyRow(db,userId,day);
  await db.query(`UPDATE tomi_room_daily_tasks SET ${column}=1 WHERE user_id=? AND day=?`,[userId,day]);
 }
 async function isVipUser(db,r,userId){
  if(r.owner_id===userId)return true;
  const m=(await db.query("SELECT role FROM tomi_voice_members WHERE room_id=? AND user_id=? AND state='active'",[r.id,userId])).rows[0];
  if(m&&['owner','deputy'].includes(m.role))return true;
  const p=(await db.query('SELECT spent,received FROM tomi_user_progress WHERE user_id=?',[userId])).rows[0];
  return (Number(p?.spent??0)+Number(p?.received??0))>=1000;
 }
 function parseClaimed(raw){try{const a=JSON.parse(raw||'[]');return Array.isArray(a)?a.map(Number).filter(Number.isInteger):[];}catch{return [];}}
 function buildChests(specs,claimedList,effectiveSeconds,{locked=false}={}){
  let sawCountdown=false;
  return specs.map(spec=>{
   const claimed=claimedList.includes(spec.index);
   if(claimed)return {...spec,status:'claimed',remainingSeconds:0};
   if(locked)return {...spec,status:'locked',remainingSeconds:Math.max(0,spec.requiredSeconds-effectiveSeconds)};
   if(effectiveSeconds>=spec.requiredSeconds)return {...spec,status:'claimable',remainingSeconds:0};
   if(!sawCountdown){sawCountdown=true;return {...spec,status:'countdown',remainingSeconds:spec.requiredSeconds-effectiveSeconds};}
   return {...spec,status:'queued',remainingSeconds:spec.requiredSeconds-effectiveSeconds};
  });
 }
 async function readDailyTasks(db,r,userId){
  await tickStay(db,userId,r);
  const day=baghdadDay(),row=await ensureDailyRow(db,userId,day),isVip=await isVipUser(db,r,userId);
  const followed=!!Number(row.followed_room),sentGift=!!Number(row.sent_gift),sentMessage=!!Number(row.sent_message);
  const bonusSeconds=(Number(followed)+Number(sentGift)+Number(sentMessage))*60;
  const staySeconds=Number(row.stay_seconds),effectiveSeconds=staySeconds+bonusSeconds;
  const chests=buildChests(dailyChestSpecs,parseClaimed(row.claimed_chests),effectiveSeconds);
  const vipChests=buildChests(vipChestSpecs,parseClaimed(row.claimed_vip),effectiveSeconds,{locked:!isVip});
  return {
   day,staySeconds,bonusSeconds,effectiveSeconds,isVip,chests,vipChests,
   tasks:[
    {id:'follow',title:'متابعة غرفة',done:followed,bonusSeconds:60},
    {id:'gift',title:'إرسال هدية واحدة في الغرفة',done:sentGift,bonusSeconds:60},
    {id:'message',title:'إرسال رسالة واحدة في الغرفة',done:sentMessage,bonusSeconds:60},
   ],
   wallet:await wallet(db,userId),
  };
 }
 async function activeRedPacket(db,roomId,viewer){
  const p=(await db.query('SELECT * FROM tomi_room_red_packets WHERE room_id=? AND remaining_slots>0 AND remaining_coins>0 AND expires_at>? ORDER BY created_at DESC LIMIT 1',[roomId,now()])).rows[0];
  if(!p)return null;
  const claimed=(await db.query('SELECT coins FROM tomi_room_red_packet_claims WHERE packet_id=? AND user_id=?',[p.id,viewer])).rows[0];
  const sender=(await usersByIds([p.sender_id],viewer,db)).get(p.sender_id);
  return {
   id:p.id,sender:sender??null,totalCoins:Number(p.total_coins),remainingCoins:Number(p.remaining_coins),
   totalSlots:Number(p.total_slots),remainingSlots:Number(p.remaining_slots),
   expiresAt:p.expires_at,claimedByMe:!!claimed,myCoins:claimed?Number(claimed.coins):0,
  };
 }
 async function options(db,r){
  await db.query('INSERT INTO tomi_room_options(room_id) VALUES(?) ON CONFLICT(room_id) DO NOTHING',[r.id]);
  return (await db.query('SELECT * FROM tomi_room_options WHERE room_id=?',[r.id])).rows[0];
 }
 async function wallet(db,user){
  await db.query('INSERT INTO tomi_room_wallets(user_id,coins,next_claim) VALUES(?,?,?) ON CONFLICT(user_id) DO NOTHING',[user,welcomeCoins,now(86400000)]);
  const w=(await db.query('SELECT * FROM tomi_room_wallets WHERE user_id=?',[user])).rows[0];
  return {coins:Number(w.coins),nextClaim:w.next_claim,dailyCoins,trial:true};
 }
 async function audit(db,r,current,action,detail=''){
  await db.query('INSERT INTO tomi_room_audit(room_id,id,actor_id,action,detail,created_at) VALUES(?,?,?,?,?,?)',[r.id,randomUUID(),current.id,action,detail,now()]);
 }
 async function emit(db,r,current,kind,body,{requestId=null,imageId=null,giftId=null}={}){
  const storedKind=kind==='reaction'||kind==='red_packet'?'system':kind;
  const storedBody=kind==='reaction'?'[[reaction]]'+body:kind==='red_packet'?'[[red_packet]]'+body:body;
  const seq=Number((await db.query('UPDATE tomi_room_options SET next_event=next_event+1 WHERE room_id=? RETURNING next_event',[r.id])).rows[0].next_event);
  await db.query('INSERT INTO tomi_room_events(room_id,sequence,actor_id,request_id,kind,body,image_upload_id,gift_id,created_at) VALUES(?,?,?,?,?,?,?,?,?)',
   [r.id,seq,current.id,requestId,storedKind,storedBody,imageId,giftId,now()]);
  return seq;
 }
 async function picture(db,id){
  if(!id)return null;const u=(await db.query('SELECT * FROM tomi_image_uploads WHERE id=?',[id])).rows[0];
  return u&&storage?{url:storage.avatarUrl?.(u.object_key)??storage.readUrl(u.object_key),width:Number(u.width),height:Number(u.height)}:null;
 }
 async function topSupporters(db,r,viewer){
  const rows=(await db.query(`SELECT g.sender_id,SUM(g.total) AS points FROM tomi_room_all_gifts g
   WHERE g.room_id=?
    AND NOT EXISTS(SELECT 1 FROM tomi_account_restrictions a WHERE a.user_id=g.sender_id AND a.suspended=1)
    AND NOT EXISTS(SELECT 1 FROM tomi_user_blocks b WHERE (b.blocker_id=? AND b.blocked_id=g.sender_id) OR (b.blocked_id=? AND b.blocker_id=g.sender_id))
   GROUP BY g.sender_id ORDER BY SUM(g.total) DESC,g.sender_id LIMIT 3`,[r.id,viewer,viewer])).rows;
  if(!rows.length)return [];
  const users=await usersByIds(rows.map(x=>x.sender_id),viewer,db);
  await decorateRoomUsers(db,users);
  return rows.map((row,i)=>({rank:i+1,user:users.get(row.sender_id),points:Number(row.points)}));
 }
 async function history(db,r,current,before=null){
  const rows=(await db.query(`SELECT e.*,g.id AS resolved_gift_id,g.gift_id AS catalog_id,g.quantity,g.total,g.recipient_id,x.style_id
   FROM tomi_room_events e LEFT JOIN tomi_support_events se ON se.room_id=e.room_id AND se.sequence=e.sequence LEFT JOIN tomi_room_all_gifts g ON g.id=COALESCE(e.gift_id,se.gift_id) LEFT JOIN tomi_room_entry_effects x ON x.room_id=e.room_id AND x.sequence=e.sequence
   WHERE e.room_id=? AND e.sequence>COALESCE((SELECT after_sequence FROM tomi_room_chat_cursors WHERE room_id=e.room_id AND user_id=?),0) ${before===null?'':'AND e.sequence<?'} ORDER BY e.sequence DESC LIMIT 41`,[r.id,current.id,...(before===null?[]:[before])])).rows;
  const more=rows.length>40;rows.splice(40);rows.reverse();
  const users=await usersByIds([...new Set(rows.flatMap(e=>[e.actor_id,e.recipient_id].filter(Boolean)))],current.id,db);
  await decorateRoomUsers(db,users);
  const items=await Promise.all(rows.map(async e=>{
   const isReaction=e.kind==='system'&&e.body.startsWith('[[reaction]]');
   const isRedPacket=e.kind==='system'&&e.body.startsWith('[[red_packet]]');
   const outKind=isReaction?'reaction':isRedPacket?'red_packet':e.kind;
   const outText=isReaction?e.body.slice(12):isRedPacket?e.body.slice(14):e.body;
   return {sequence:Number(e.sequence),kind:outKind,text:outText,createdAt:e.created_at,
    actor:users.get(e.actor_id),effect:e.style_id?{kind:'entrance',styleId:e.style_id}:e.resolved_gift_id?{kind:'gift',styleId:giftCatalog.find(g=>g.id===e.catalog_id)?.effect??'pulse'}:null,image:await picture(db,e.image_upload_id),requestId:e.actor_id===current.id?e.request_id:null,
    gift:e.resolved_gift_id?{id:e.resolved_gift_id,giftId:e.catalog_id,quantity:Number(e.quantity),total:Number(e.total),recipient:users.get(e.recipient_id)}:null};
  }));
  return {events:items,nextBefore:more?Number(rows[0].sequence):null};
 }
 async function effectiveVisibleSeats(db,r,pf){
  const maxSeats=pf.unlockedSeats;
  const row=(await db.query('SELECT visible_seats FROM tomi_room_seat_display WHERE room_id=?',[r.id])).rows[0];
  if(!row)return maxSeats;
  return Math.max(2,Math.min(maxSeats,Number(row.visible_seats)));
 }
 async function snapshot(db,r,current,me,details,pf=null){
  // Snapshot reads do not create rows: listing rooms stays read-only.
  const o=(await db.query('SELECT * FROM tomi_room_options WHERE room_id=?',[r.id])).rows[0]??{};
  const customBg=(await db.query('SELECT image_upload_id FROM tomi_room_custom_backgrounds WHERE room_id=?',[r.id])).rows[0]??null;
  const state=pf??await policyFields(db,r);
  const companionOption=o.companion_enabled===undefined||Number(o.companion_enabled)===1;
  const visibleSeats=await effectiveVisibleSeats(db,r,state);
  const result={announcement:o.announcement??'',category:o.category??'الأصدقاء',mode:o.mode??'عادي',
   background:o.background??'ocean',theme:o.theme??'gold',picture:o.picture??'headphones',
   visibleSeats,
   companionEnabled:state.companionUnlocked&&companionOption,
   companionOptionEnabled:companionOption,
   companionUnlocked:state.companionUnlocked,
   chatDisabled:Number(o.chat_disabled)===1,imagesDisabled:Number(o.images_disabled)===1,
   highQuality:o.high_quality===undefined||Number(o.high_quality)===1,passwordRequired:!!o.password_hash,
   image:await picture(db,o.image_upload_id),
   customBackground:await picture(db,customBg?.image_upload_id),
   hasLevels:r.tier==='advanced'};
  if(details){
   result.seats=(await db.query('SELECT seat,locked,muted FROM tomi_room_seats WHERE room_id=?',[r.id])).rows.map(v=>({seat:Number(v.seat),locked:!!v.locked,muted:!!v.muted}));
   result.topSupporters=await topSupporters(db,r,current.id);
   result.totalMembers=Number((await db.query("SELECT COUNT(*) n FROM tomi_voice_members WHERE room_id=? AND state<>'kicked'",[r.id])).rows[0].n);
   const day=baghdadDay();
   const dayStartIso=new Date(new Date(day+'T00:00:00.000Z').getTime()-3*3600000).toISOString();
   const todayStayXp=Math.min(dailyStayXpCap,Number((await db.query("SELECT COALESCE(SUM(xp),0) n FROM tomi_room_xp_ledger WHERE room_id=? AND day=? AND kind='stay'",[r.id,day])).rows[0].n));
   const myTodayStayXp=Number((await db.query("SELECT COALESCE(SUM(xp),0) n FROM tomi_room_xp_ledger WHERE room_id=? AND user_id=? AND day=? AND kind='stay'",[r.id,current.id,day])).rows[0].n);
   const todayCoins=Number((await db.query('SELECT COALESCE(SUM(total),0) n FROM tomi_room_all_gifts WHERE room_id=? AND created_at>=?',[r.id,dayStartIso])).rows[0].n);
   const myTodayCoins=Number((await db.query('SELECT COALESCE(SUM(total),0) n FROM tomi_room_all_gifts WHERE room_id=? AND sender_id=? AND created_at>=?',[r.id,current.id,dayStartIso])).rows[0].n);
   const todayPacketXp=Number((await db.query("SELECT COALESCE(SUM(xp),0) n FROM tomi_room_xp_ledger WHERE room_id=? AND day=? AND kind='red_packet'",[r.id,day])).rows[0].n);
   const myTodayPacketXp=Number((await db.query("SELECT COALESCE(SUM(xp),0) n FROM tomi_room_xp_ledger WHERE room_id=? AND user_id=? AND day=? AND kind='red_packet'",[r.id,current.id,day])).rows[0].n);
   const todayGiftXp=Math.min(dailyGiftXpCap,Math.floor(todayCoins*charismaRatio)+todayPacketXp);
   const myTodayGiftXp=Math.floor(myTodayCoins*charismaRatio)+myTodayPacketXp;
   result.todayStayXp=todayStayXp;
   result.todayStayMax=dailyStayXpCap;
   result.myTodayStayXp=myTodayStayXp;
   result.todayGiftXp=todayGiftXp;
   result.todayGiftMax=dailyGiftXpCap;
   result.myTodayGiftXp=myTodayGiftXp;
   result.todayMaxXp=dailyTotalXpCap;
   result.todayXp=Math.min(dailyTotalXpCap,todayStayXp+todayGiftXp);
   result.region='العراق';
   result.activeRedPacket=await activeRedPacket(db,r.id,current.id);
   if(me&&me.session_hash===current.tokenHash){
    const page=await history(db,r,current);result.events=page.events;result.eventsBefore=page.nextBefore;
    const inv=(await db.query('SELECT seat,expires_at FROM tomi_room_invites WHERE room_id=? AND user_id=? AND expires_at>?',[r.id,current.id,now()])).rows[0];
    result.invitation=inv?{seat:Number(inv.seat),expiresAt:inv.expires_at}:null;
   }
  }
  return result;
 }
 async function readAdministration(db,r,current){
  const rows=(await db.query("SELECT user_id,role,state FROM tomi_voice_members WHERE room_id=? AND (role IN ('deputy','moderator') OR state='kicked') ORDER BY joined_at DESC LIMIT 100",[r.id])).rows;
  const entries=(await db.query('SELECT * FROM tomi_room_audit WHERE room_id=? ORDER BY created_at DESC,id DESC LIMIT 50',[r.id])).rows;
  const leaders=(await db.query('SELECT sender_id,SUM(total) AS points FROM tomi_room_all_gifts WHERE room_id=? GROUP BY sender_id ORDER BY SUM(total) DESC,sender_id LIMIT 100',[r.id])).rows;
  const users=await usersByIds([...new Set([...rows.map(v=>v.user_id),...entries.map(v=>v.actor_id),...leaders.map(v=>v.sender_id)])],current.id,db);
  return {members:rows.map(v=>({user:users.get(v.user_id),role:v.role,state:v.state})),
   audit:entries.map(v=>({id:v.id,actor:users.get(v.actor_id),action:v.action,detail:v.detail,createdAt:v.created_at})),
   leaders:leaders.map(v=>({user:users.get(v.sender_id),points:Number(v.points)}))};
 }
 async function verifyJoin(db,r,current,d,existing){
  fields(d,['password']);const o=await options(db,r);
  if(o.password_hash&&r.owner_id!==current.id&&!existing){
   if(typeof d.password!=='string'||d.password.length>64||!(await verifyPassword(d.password,o.password_hash)))
    fail(403,'ROOM_PASSWORD','اكتب كلمة مرور الغرفة الصحيحة.');
  }
 }
 async function validateSeat(db,r,seat,{empty=true}={}){
  const o=await options(db,r),pf=await policyFields(db,r);
  const visibleLimit=await effectiveVisibleSeats(db,r,pf);
  const companionAllowed=pf.companionUnlocked&&Number(o.companion_enabled)===1;
  if(!Number.isInteger(seat)||seat===-1||seat< -2||seat>=visibleLimit||seat===-2&&!companionAllowed)
   fail(403,'ROOM_RESERVED_SEAT',seat===-2&&!pf.companionUnlocked?'المقعد المميز جنب المالك يفتح عند المستوى 2.':'هذا المقعد محجوز أو مخفي حاليًا.');
  const s=(await db.query('SELECT * FROM tomi_room_seats WHERE room_id=? AND seat=?',[r.id,seat])).rows[0];
  if(s?.locked)fail(409,'ROOM_SEAT_LOCKED','مقعد المايك مقفول.');
  if(empty&&(await db.query("SELECT 1 FROM tomi_voice_members WHERE room_id=? AND seat=? AND state='active'",[r.id,seat])).rows.length)
   fail(409,'ROOM_SEAT_FULL','مقعد المايك مشغول.');
  return {micAllowed:!s?.muted};
 }
 async function freeSeat(db,r){
  const pf=await policyFields(db,r);
  const visibleLimit=await effectiveVisibleSeats(db,r,pf);
  for(let i=0;i<visibleLimit;i++)try{await validateSeat(db,r,i);return i;}catch(e){if(!['ROOM_SEAT_LOCKED','ROOM_SEAT_FULL'].includes(e.code))throw e;}
  fail(409,'ROOM_SEAT_FULL','كل مقاعد المايك مشغولة أو مقفولة.');
 }
 async function prepare(action,d,current){
  const prepared={};
  if(action==='settings'&&Object.hasOwn(d,'password')){
   if(typeof d.password!=='string'||(d.password!==''&&([...d.password].length<4||[...d.password].length>64)))fail(400,'VALIDATION','كلمة مرور الغرفة من4 إلى64 حرفًا أو فارغة لإلغائها.');
   prepared.passwordHash=d.password===''?null:await hashPassword(d.password);
  }
  if(['message','settings'].includes(action)&&d.imageUploadId){
   if(!uuid(d.imageUploadId))fail(400,'VALIDATION','الصورة غير صحيحة.');
   // Replay of a committed send must not try to verify its already-attached upload.
   const replay=action==='message'&&uuid(d.requestId)?(await database.query('SELECT 1 FROM tomi_room_events WHERE actor_id=? AND request_id=?',[current.id,d.requestId])).rows.length:0;
   if(!replay){
    if(!storage)fail(503,'IMAGES_DISABLED','رفع الصور غير متاح.');
    const u=(await database.query('SELECT * FROM tomi_image_uploads WHERE id=? AND user_id=?',[d.imageUploadId,current.id])).rows[0];
    if(!u||u.state!=='pending'||u.expires_at<=now()||!u.object_key.startsWith('tomi/posts/'+current.id+'/'))fail(400,'UPLOAD_INVALID','الصورة انتهت أو استُخدمت.');
    prepared.image=await storage.verify(await uploadWithDigest(database,u,d.attachmentSha256));
   }
  }
  if(action==='settings'&&d.customBackgroundUploadId){
   if(!uuid(d.customBackgroundUploadId))fail(400,'VALIDATION','صورة الخلفية غير صحيحة.');
   if(!storage)fail(503,'IMAGES_DISABLED','رفع الصور غير متاح.');
   const u=(await database.query('SELECT * FROM tomi_image_uploads WHERE id=? AND user_id=?',[d.customBackgroundUploadId,current.id])).rows[0];
   if(!u||u.state!=='pending'||u.expires_at<=now()||!u.object_key.startsWith('tomi/posts/'+current.id+'/'))fail(400,'UPLOAD_INVALID','صورة الخلفية انتهت أو استُخدمت.');
   prepared.customBackground=await storage.verify(await uploadWithDigest(database,u,d.attachmentSha256));
  }
  return prepared;
 }
 async function attach(db,current,id,dimensions){
  if(!dimensions)fail(409,'UPLOAD_INVALID','الصورة استُخدمت؛ اختَرها مرة ثانية.');
  const q=await db.query("UPDATE tomi_image_uploads SET state='attached',width=?,height=? WHERE id=? AND user_id=? AND state='pending' AND expires_at>?",[dimensions.width,dimensions.height,id,current.id,now()]);
  if(q.changes!==1)fail(409,'UPLOAD_INVALID','الصورة استُخدمت أو انتهت.');
 }
 async function action(db,r,current,me,name,d,p){
  const o=await options(db,r),manage=isRoomStaff(me.role);
  if(name==='gift'){
   fields(d,['requestId','recipientId','recipientIds','audience','giftId','quantity']);
   const gift=giftCatalog.find(g=>g.id===d.giftId),audience=d.audience??'person';
   if(!uuid(d.requestId)||!['person','all','mics','viewers'].includes(audience)||audience==='person'&&!uuid(d.recipientId)||!gift||!Number.isInteger(d.quantity)||d.quantity<1||d.quantity>99)fail(400,'VALIDATION','اختَر المستلمين والهدية والكمية1–99.');
   if(d.recipientIds!==undefined&&(!Array.isArray(d.recipientIds)||d.recipientIds.length>500||d.recipientIds.some(x=>!uuid(x))||new Set(d.recipientIds).size!==d.recipientIds.length))fail(400,'VALIDATION','قائمة المستلمين غير صحيحة.');
   const fingerprint=JSON.stringify([audience,audience==='person'?d.recipientId:null,gift.id,d.quantity,audience==='person'?null:d.recipientIds?.slice().sort()??null]);
   const old=(await db.query('SELECT * FROM tomi_room_support_batches WHERE sender_id=? AND request_id=?',[current.id,d.requestId])).rows[0];
   if(old){if(old.room_id!==r.id||old.fingerprint!==fingerprint)fail(409,'REQUEST_CHANGED','محتوى إرسال الهدية تغيّر.');return {wallet:await wallet(db,current.id),receiptId:old.id,total:Number(old.total),recipients:JSON.parse(old.recipients)};}
   const legacy=(await db.query('SELECT * FROM tomi_room_gifts WHERE sender_id=? AND request_id=?',[current.id,d.requestId])).rows[0];
   if(legacy){if(legacy.room_id!==r.id||audience!=='person'||legacy.recipient_id!==d.recipientId||legacy.gift_id!==gift.id||Number(legacy.quantity)!==d.quantity)fail(409,'REQUEST_CHANGED','طلب الإرسال تغيّر.');return {wallet:await wallet(db,current.id),receiptId:legacy.id};}
   if((await db.query('SELECT 1 FROM tomi_room_events WHERE room_id=? AND actor_id=? AND request_id=?',[r.id,current.id,d.requestId])).rows.length)fail(409,'REQUEST_CHANGED','معرّف الإرسال مستخدم.');
   const targets=(await db.query("SELECT user_id,seat FROM tomi_voice_members WHERE room_id=? AND state='active' ORDER BY user_id",[r.id])).rows.filter(m=>audience==='person'?m.user_id===d.recipientId:audience==='mics'?m.seat!==null:audience==='viewers'?m.seat===null:true);
   if(audience!=='person'&&d.recipientIds!==undefined&&JSON.stringify(targets.map(x=>x.user_id).sort())!==JSON.stringify(d.recipientIds.slice().sort()))fail(409,'ROOM_RECIPIENTS_CHANGED','تغيّر الحاضرون؛ راجع المستلمين والسعر ثم أرسل من جديد.');
   if(!targets.length)fail(409,'ROOM_RECIPIENT_LEFT','لا يوجد مستلمون في الاختيار الحالي.');
   for(const target of targets)if((await db.query('SELECT 1 FROM tomi_user_blocks WHERE (blocker_id=? AND blocked_id=?) OR (blocker_id=? AND blocked_id=?)',[current.id,target.user_id,target.user_id,current.id])).rows.length)fail(403,'ROOM_BLOCKED','أحد المستلمين محظور؛ اختَر مستلمين آخرين.');
   const unitTotal=gift.price*d.quantity,total=unitTotal*targets.length;await wallet(db,current.id);
   if((await db.query('UPDATE tomi_room_wallets SET coins=coins-? WHERE user_id=? AND coins>=?',[total,current.id,total])).changes!==1)fail(409,'ROOM_COINS_LOW','رصيد الكوينز غير كافٍ لدعم كل المستلمين.');
   const id=randomUUID(),ids=targets.map(t=>t.user_id);
   await db.query('INSERT INTO tomi_room_support_batches(id,room_id,sender_id,request_id,fingerprint,total,recipients) VALUES(?,?,?,?,?,?,?)',[id,r.id,current.id,d.requestId,fingerprint,total,JSON.stringify(ids)]);
   for(let i=0;i<targets.length;i++){
    const recipient=targets[i].user_id,gid=randomUUID();
    await db.query('INSERT INTO tomi_room_support(id,room_id,sender_id,recipient_id,request_id,gift_id,quantity,unit_price,total,created_at) VALUES(?,?,?,?,?,?,?,?,?,?)',[gid,r.id,current.id,recipient,i===0?d.requestId:randomUUID(),gift.id,d.quantity,gift.price,unitTotal,now()]);
    await giftProgress(db,current.id,recipient,unitTotal);
    const seq=await emit(db,r,current,'gift',gift.name,{requestId:i===0?d.requestId:null});
    await db.query('INSERT INTO tomi_support_events(room_id,sequence,gift_id) VALUES(?,?,?)',[r.id,seq,gid]);
   }
   await markTask(db,current.id,'sent_gift');
   await bump(db,r);return {wallet:await wallet(db,current.id),receiptId:id,total,recipients:ids};
  }
  if(name==='message'){
   fields(d,['requestId','text','imageUploadId','attachmentSha256']);const body=text(d.text??'',500),imageId=d.imageUploadId??null;
   if(d.attachmentSha256!==undefined&&(!imageId||typeof d.attachmentSha256!=='string'||!/^[a-f0-9]{64}$/.test(d.attachmentSha256)))fail(400,'VALIDATION','بصمة الصورة غير صحيحة.');
   if(!uuid(d.requestId)||!body&&!imageId||imageId&&!uuid(imageId))fail(400,'VALIDATION','اكتب رسالة أو اختَر صورة.');
   const old=(await db.query('SELECT body,image_upload_id,kind FROM tomi_room_events WHERE room_id=? AND actor_id=? AND request_id=?',[r.id,current.id,d.requestId])).rows[0];
   if(old){const oldSha=old.image_upload_id?(await db.query('SELECT sha256 FROM tomi_upload_digests WHERE upload_id=?',[old.image_upload_id])).rows[0]?.sha256:null;if(old.kind!=='message'||old.body!==body||(d.attachmentSha256?oldSha!==d.attachmentSha256:(old.image_upload_id??null)!==imageId))fail(409,'REQUEST_CHANGED','محتوى الرسالة تغيّر.');return {};}
   if(o.chat_disabled&&!manage)fail(403,'ROOM_CHAT_DISABLED','الدردشة مقفلة من إدارة الغرفة.');
   if(imageId){if(o.images_disabled)fail(403,'ROOM_IMAGES_DISABLED','إرسال الصور مقفل.');await attach(db,current,imageId,p.image);}
   await emit(db,r,current,'message',body,{requestId:d.requestId,imageId});await markTask(db,current.id,'sent_message');await bump(db,r);return {};
  }
  if(!manage&&['settings','seat-control','invite','administration'].includes(name))fail(403,'ROOM_FORBIDDEN','هذا الإجراء للإدارة فقط.');
  if(name==='settings'){
   if(!['owner','deputy'].includes(me.role))fail(403,'ROOM_FORBIDDEN','إعدادات الغرفة للمالك أو نائب الروم فقط.');
   const strings={announcement:['announcement',300,0],title:['title',60,2]};
   const bgIds=roomBackgroundCatalog.map(b=>b.id);
   const enums={category:['category',['الأصدقاء','الموسيقى','الألعاب','عيد ميلاد','المكالمات']],mode:['mode',['عادي','تعارف','احتفال']],
    background:['background',bgIds],theme:['theme',['gold','rose','ice']],picture:['picture',['headphones','moon','crown','game','music','owner']]};
   const bools={companionEnabled:'companion_enabled',chatDisabled:'chat_disabled',imagesDisabled:'images_disabled',highQuality:'high_quality'};
   fields(d,[...Object.keys(strings),...Object.keys(enums),...Object.keys(bools),'password','imageUploadId','customBackgroundUploadId','visibleSeats']);
   if(me.role==='deputy'&&Object.keys(d).some(k=>!['title','announcement'].includes(k)))
    fail(403,'ROOM_FORBIDDEN','نائب الروم يمكنه تعديل اسم الغرفة ووصفها فقط.');
   const pf=await policyFields(db,r);
   if(Object.hasOwn(d,'visibleSeats')){
    if(me.role!=='owner')fail(403,'ROOM_FORBIDDEN','تحديد المقاعد الظاهرة للمالك فقط.');
    if(d.visibleSeats!==null&&(!Number.isInteger(d.visibleSeats)||d.visibleSeats<2||d.visibleSeats>24))
     fail(400,'VALIDATION','عدد المقاعد الظاهرة غير صحيح.');
    if(d.visibleSeats!==null&&d.visibleSeats>pf.unlockedSeats)
     fail(403,'ROOM_LEVEL_REQUIRED',`أقصى عدد مقاعد متاح في المستوى الحالي هو ${pf.unlockedSeats}.`);
   }
   if(Object.hasOwn(d,'customBackgroundUploadId')){
    if(me.role!=='owner')fail(403,'ROOM_FORBIDDEN','خلفية المالك المخصصة للمالك فقط.');
    if(r.tier!=='advanced'||!pf.customBackgroundUnlocked)fail(403,'ROOM_LEVEL_REQUIRED','الخلفية المخصصة من المالك تفتح عند المستوى 9.');
   }
   if(Object.hasOwn(d,'background')){
    const bg=roomBackgroundCatalog.find(b=>b.id===d.background);
    if(!bg)fail(400,'VALIDATION','اختيار الإعداد غير صحيح.');
    if(bg.minLevel>1&&(r.tier!=='advanced'||(pf.level??0)<bg.minLevel))
     fail(403,'ROOM_LEVEL_REQUIRED',`هذه الخلفية تفتح في الغرف المتقدمة عند المستوى ${bg.minLevel}.`);
    if(bg.custom&&!d.customBackgroundUploadId){
     const existingBg=(await db.query('SELECT image_upload_id FROM tomi_room_custom_backgrounds WHERE room_id=?',[r.id])).rows[0];
     if(!existingBg?.image_upload_id)fail(400,'VALIDATION','ارفع صورة الخلفية المخصصة أولًا.');
    }
   }
   for(const [k,v]of Object.entries(d)){
    if(k==='title'){if(typeof v!=='string'||/[\p{Cc}\p{Cf}]/u.test(v))fail(400,'VALIDATION','اسم الغرفة غير صحيح.');await db.query('UPDATE tomi_voice_rooms SET title=? WHERE id=?',[text(v,60,2),r.id]);continue;}
    if(k in strings)await db.query('UPDATE tomi_room_options SET '+strings[k][0]+'=? WHERE room_id=?',[text(v,strings[k][1],strings[k][2]),r.id]);
    else if(k in enums){if(!enums[k][1].includes(v))fail(400,'VALIDATION','اختيار الإعداد غير صحيح.');await db.query('UPDATE tomi_room_options SET '+enums[k][0]+'=? WHERE room_id=?',[v,r.id]);}
    else if(k in bools){if(typeof v!=='boolean')fail(400,'VALIDATION','قيمة الإعداد غير صحيحة.');await db.query('UPDATE tomi_room_options SET '+bools[k]+'=? WHERE room_id=?',[v?1:0,r.id]);}
   }
   if(Object.hasOwn(d,'visibleSeats')){
    if(d.visibleSeats===null||d.visibleSeats>=pf.unlockedSeats){
     await db.query('DELETE FROM tomi_room_seat_display WHERE room_id=?',[r.id]);
    }else{
     await db.query('INSERT INTO tomi_room_seat_display(room_id,visible_seats,updated_at) VALUES(?,?,?) ON CONFLICT(room_id) DO UPDATE SET visible_seats=excluded.visible_seats,updated_at=excluded.updated_at',[r.id,d.visibleSeats,now()]);
     const hiddenSeated=(await db.query("SELECT * FROM tomi_voice_members WHERE room_id=? AND state='active' AND seat IS NOT NULL AND seat>=?",[r.id,d.visibleSeats])).rows;
     for(const target of hiddenSeated){
      await db.query('UPDATE tomi_voice_members SET seat=NULL,mic_allowed=0 WHERE room_id=? AND user_id=?',[r.id,target.user_id]);
      await job(db,r,target,0);
     }
     await db.query('DELETE FROM tomi_room_invites WHERE room_id=? AND seat>=?',[r.id,d.visibleSeats]);
    }
   }
   if(Object.hasOwn(d,'password'))await db.query('UPDATE tomi_room_options SET password_hash=? WHERE room_id=?',[p.passwordHash,r.id]);
   if(Object.hasOwn(d,'imageUploadId')){
    if(d.imageUploadId!==null){if(!uuid(d.imageUploadId))fail(400,'VALIDATION','الصورة غير صحيحة.');await attach(db,current,d.imageUploadId,p.image);}
    await db.query('UPDATE tomi_room_options SET image_upload_id=? WHERE room_id=?',[d.imageUploadId,r.id]);
    if(o.image_upload_id&&o.image_upload_id!==d.imageUploadId)await db.query("UPDATE tomi_image_uploads SET state='deleting',expires_at=? WHERE id=?",[now(1200000),o.image_upload_id]);
   }
   if(Object.hasOwn(d,'customBackgroundUploadId')){
    const oldBg=(await db.query('SELECT image_upload_id FROM tomi_room_custom_backgrounds WHERE room_id=?',[r.id])).rows[0]?.image_upload_id??null;
    if(d.customBackgroundUploadId!==null){
     if(!uuid(d.customBackgroundUploadId))fail(400,'VALIDATION','صورة الخلفية غير صحيحة.');
     await attach(db,current,d.customBackgroundUploadId,p.customBackground);
     await db.query('INSERT INTO tomi_room_custom_backgrounds(room_id,image_upload_id,updated_at) VALUES(?,?,?) ON CONFLICT(room_id) DO UPDATE SET image_upload_id=excluded.image_upload_id,updated_at=excluded.updated_at',[r.id,d.customBackgroundUploadId,now()]);
     if(!Object.hasOwn(d,'background'))await db.query("UPDATE tomi_room_options SET background='custom' WHERE room_id=?",[r.id]);
    }else{
     await db.query('DELETE FROM tomi_room_custom_backgrounds WHERE room_id=?',[r.id]);
     if(!Object.hasOwn(d,'background')&&o.background==='custom')await db.query("UPDATE tomi_room_options SET background='ocean' WHERE room_id=?",[r.id]);
    }
    if(oldBg&&oldBg!==d.customBackgroundUploadId)await db.query("UPDATE tomi_image_uploads SET state='deleting',expires_at=? WHERE id=?",[now(1200000),oldBg]);
   }
   if(d.companionEnabled===false){
    const target=(await db.query("SELECT * FROM tomi_voice_members WHERE room_id=? AND seat=-2 AND state='active'",[r.id])).rows[0];
    if(target){await db.query('UPDATE tomi_voice_members SET seat=NULL,mic_allowed=0 WHERE room_id=? AND user_id=?',[r.id,target.user_id]);await job(db,r,target,0);}
    await db.query('DELETE FROM tomi_room_invites WHERE room_id=? AND seat=-2',[r.id]);
   }
   await audit(db,r,current,'settings',Object.keys(d).join('، '));await bump(db,r);return {};
  }
  if(name==='seat-control'){
   const pf=await policyFields(db,r);
   const visibleLimit=await effectiveVisibleSeats(db,r,pf);
   fields(d,['seat','operation']);if(!Number.isInteger(d.seat)||d.seat===-1||d.seat< -2||d.seat>=visibleLimit||(d.seat===-2&&!pf.companionUnlocked)||!['lock','unlock','mute','allow'].includes(d.operation))fail(403,'ROOM_RESERVED_SEAT','مقعد المالك محجوز دائمًا؛ اختَر مقعدًا آخر.');
   const occupied=(await db.query("SELECT * FROM tomi_voice_members WHERE room_id=? AND seat=? AND state='active'",[r.id,d.seat])).rows[0];
   if(occupied&&occupied.user_id!==current.id&&roleRank(me.role)<=roleRank(occupied.role))fail(403,'ROOM_FORBIDDEN','ما تگدر تتحكم بمقعد شخص برتبة مساوية أو أعلى منك.');
   await db.query('INSERT INTO tomi_room_seats(room_id,seat) VALUES(?,?) ON CONFLICT(room_id,seat) DO NOTHING',[r.id,d.seat]);
   const key=['lock','unlock'].includes(d.operation)?'locked':'muted',value=['lock','mute'].includes(d.operation)?1:0;
   await db.query('UPDATE tomi_room_seats SET '+key+'=? WHERE room_id=? AND seat=?',[value,r.id,d.seat]);
   if(key==='muted'){
    if(occupied){await db.query('UPDATE tomi_voice_members SET mic_allowed=? WHERE room_id=? AND user_id=?',[value?0:1,r.id,occupied.user_id]);await job(db,r,occupied,value?0:1);}
   }
   if(d.operation==='lock'){
    if(occupied){
     await db.query('UPDATE tomi_voice_members SET seat=NULL,mic_allowed=0 WHERE room_id=? AND user_id=?',[r.id,occupied.user_id]);
     await job(db,r,occupied,0);
    }
    await db.query('DELETE FROM tomi_room_invites WHERE room_id=? AND seat=?',[r.id,d.seat]);
   }
   await audit(db,r,current,d.operation,'مقعد '+(d.seat===-2?'مميز':d.seat+1));await bump(db,r);return {};
  }
  if(name==='invite'){
   fields(d,['targetId','seat']);if(!uuid(d.targetId)||d.targetId===r.owner_id)fail(403,'ROOM_RESERVED_SEAT','مقعد المالك ثابت.');
   await requireContact(db,d.targetId,current.id,'roomInvites');
   await validateSeat(db,r,d.seat);
   const target=(await db.query("SELECT * FROM tomi_voice_members WHERE room_id=? AND user_id=? AND state='active'",[r.id,d.targetId])).rows[0];
   if(!target||target.seat!==null)fail(409,'ROOM_NO_LISTENER','اختَر عضوًا من المستمعين.');
   await db.query('INSERT INTO tomi_room_invites(room_id,user_id,seat,invited_by,expires_at) VALUES(?,?,?,?,?) ON CONFLICT(room_id,user_id) DO UPDATE SET seat=excluded.seat,invited_by=excluded.invited_by,expires_at=excluded.expires_at',[r.id,d.targetId,d.seat,current.id,now(90000)]);
   await audit(db,r,current,'invite',d.targetId);await bump(db,r);return {};
  }
  if(name==='answer-invite'){
   fields(d,['accept']);if(typeof d.accept!=='boolean')fail(400,'VALIDATION','رد الدعوة غير صحيح.');
   const inv=(await db.query('SELECT * FROM tomi_room_invites WHERE room_id=? AND user_id=? AND expires_at>?',[r.id,current.id,now()])).rows[0];
   if(!inv)fail(409,'ROOM_INVITE_EXPIRED','انتهت الدعوة.');
   if(d.accept){
    if(me.role==='owner'||me.seat!==null)fail(409,'ROOM_ALREADY_SEATED','أنت على مقعد.');
    const s=await validateSeat(db,r,Number(inv.seat));
    await db.query('UPDATE tomi_voice_members SET seat=?,mic_allowed=?,requested_at=NULL WHERE room_id=? AND user_id=?',[inv.seat,s.micAllowed?1:0,r.id,current.id]);
    await job(db,r,me,s.micAllowed?1:0);
   }
   await db.query('DELETE FROM tomi_room_invites WHERE room_id=? AND user_id=?',[r.id,current.id]);await bump(db,r);return {};
  }
  if(name==='administration'){
   fields(d,['targetId','operation']);
   if(!uuid(d.targetId)||!['unban','revoke-mod','revoke-deputy'].includes(d.operation)||d.targetId===r.owner_id)fail(403,'ROOM_FORBIDDEN','هذا الإجراء غير متاح.');
   if(d.operation==='revoke-deputy'&&me.role!=='owner')fail(403,'ROOM_FORBIDDEN','إلغاء نائب الروم للمالك فقط.');
   if(!['owner','deputy'].includes(me.role))fail(403,'ROOM_FORBIDDEN','هذا الإجراء للمالك أو نائب الروم فقط.');
   const t=(await db.query('SELECT * FROM tomi_voice_members WHERE room_id=? AND user_id=?',[r.id,d.targetId])).rows[0];
   if(!t)fail(404,'ROOM_MEMBER_NOT_FOUND','العضو غير موجود.');
   if(d.operation!=='unban'&&roleRank(me.role)<=roleRank(t.role))fail(403,'ROOM_FORBIDDEN','ما تگدر تعدّل صلاحية هذا العضو.');
   if(d.operation==='unban'){
    if(t.state==='kicked')await db.query("UPDATE tomi_voice_members SET state='left' WHERE room_id=? AND user_id=?",[r.id,d.targetId]);
    await db.query('DELETE FROM tomi_room_temp_kicks WHERE room_id=? AND user_id=?',[r.id,d.targetId]);
   }
   if(d.operation==='revoke-mod'&&t.role==='moderator')await db.query("UPDATE tomi_voice_members SET role='member' WHERE room_id=? AND user_id=?",[r.id,d.targetId]);
   if(d.operation==='revoke-deputy'&&t.role==='deputy')await db.query("UPDATE tomi_voice_members SET role='member' WHERE room_id=? AND user_id=?",[r.id,d.targetId]);
   await audit(db,r,current,d.operation,d.targetId);await bump(db,r);return {};
  }
  if(name==='interact'){
   fields(d,['kind']);
   const k=String(d.kind??'');
   let badge='',summary='';
   if(k==='slots'){
    const syms=['7️⃣','💎','🍒','🔔','⭐'];
    if(randomInt(5)===0){const s=syms[randomInt(syms.length)];badge=`🎰 ${s==='7️⃣'?'777':s+s+s}`;summary=`فاز بـ ${badge}`;}
    else{const a=syms[randomInt(syms.length)],b=syms[randomInt(syms.length)],c=syms[randomInt(syms.length)];badge=`🎰 ${a}${b}${c}`;summary=`دوّر اليانصيب: ${a}${b}${c}`;}
   }else if(k==='rps'){
    const picks=[['✊','حجرة'],['✌️','مقص'],['🖐️','ورقة']],pick=picks[randomInt(3)];
    badge=pick[0];summary=`اختار ${pick[1]} ${pick[0]}`;
   }else if(k==='dice'){
    const n=randomInt(1,7);badge=`🎲 ${n}`;summary=`رمى النرد وحصل على ${n}`;
   }else if(k==='cheer'){
    badge='🚨🔥';summary='أشعل التشجيع!';
   }else if(k==='coin'){
    const heads=randomInt(2)===0;badge=heads?'🪙 تحدي':'🪙 كتابة';summary=`رمى العملة: ${heads?'تحدي':'كتابة'}`;
   }else if(k==='welcome'){
    badge='👋🩵';summary='أرحب بالجميع!';
   }else if(k==='lucky_number'){
    const n=randomInt(1,1000);badge=`🍀 ${n}`;summary=`رقم الحظ: ${n}`;
   }else if(Object.hasOwn(emojiReactions,k)){
    badge=emojiReactions[k].badge;summary=emojiReactions[k].text;
   }else fail(400,'VALIDATION','التفاعل غير مدعوم.');
   await emit(db,r,current,'reaction',`${badge}\n${summary}`);
   await bump(db,r);
   return {reaction:{kind:k,badge,text:summary}};
  }
  if(name==='red-packet'){
   fields(d,['requestId','coins','slots']);
   if(!uuid(d.requestId)||!Number.isInteger(d.coins)||d.coins<50||d.coins>5000||!Number.isInteger(d.slots)||d.slots<2||d.slots>10)
    fail(400,'VALIDATION','المغلف الأحمر: 50–5000 كوينز و2–10 مشاركين.');
   const old=(await db.query('SELECT * FROM tomi_room_red_packets WHERE sender_id=? AND request_id=?',[current.id,d.requestId])).rows[0];
   if(old){if(old.room_id!==r.id||Number(old.total_coins)!==d.coins||Number(old.total_slots)!==d.slots)fail(409,'REQUEST_CHANGED','طلب المغلف الأحمر تغيّر.');return {wallet:await wallet(db,current.id),packet:await activeRedPacket(db,r.id,current.id)};}
   await wallet(db,current.id);
   if((await db.query('UPDATE tomi_room_wallets SET coins=coins-? WHERE user_id=? AND coins>=?',[d.coins,current.id,d.coins])).changes!==1)
    fail(409,'ROOM_COINS_LOW','رصيد الكوينز غير كافٍ لإرسال المغلف الأحمر.');
   const pid=randomUUID();
   await db.query('INSERT INTO tomi_room_red_packets(id,room_id,sender_id,request_id,total_coins,remaining_coins,total_slots,remaining_slots,created_at,expires_at) VALUES(?,?,?,?,?,?,?,?,?,?)',
    [pid,r.id,current.id,d.requestId,d.coins,d.coins,d.slots,d.slots,now(),now(900000)]);
   if(r.tier==='advanced'){
    const day=baghdadDay();
    const dayStartIso=new Date(new Date(day+'T00:00:00.000Z').getTime()-3*3600000).toISOString();
    const todayGiftCoins=Number((await db.query('SELECT COALESCE(SUM(total),0) n FROM tomi_room_all_gifts WHERE room_id=? AND created_at>=?',[r.id,dayStartIso])).rows[0].n);
    const todayPacketXp=Number((await db.query("SELECT COALESCE(SUM(xp),0) n FROM tomi_room_xp_ledger WHERE room_id=? AND day=? AND kind='red_packet'",[r.id,day])).rows[0].n);
    const usedGiftXp=Math.floor(todayGiftCoins*charismaRatio)+todayPacketXp;
    const packetXp=Math.floor(d.coins*charismaRatio);
    const grant=Math.min(packetXp,Math.max(0,dailyGiftXpCap-usedGiftXp));
    if(grant>0){
     await db.query("INSERT INTO tomi_room_xp_ledger(id,room_id,user_id,day,kind,xp,created_at) VALUES(?,?,?,?,'red_packet',?,?)",[randomUUID(),r.id,current.id,day,grant,now()]);
    }
   }
   await emit(db,r,current,'red_packet',`🧧\nأرسل مغلفًا أحمر بقيمة ${d.coins} كوينز لـ ${d.slots} أعضاء!`,{requestId:d.requestId});
   await bump(db,r);
   return {wallet:await wallet(db,current.id),packet:await activeRedPacket(db,r.id,current.id)};
  }
  if(name==='red-packet-claim'){
   fields(d,['packetId']);
   if(!uuid(d.packetId))fail(400,'VALIDATION','معرّف المغلف غير صحيح.');
   const p=(await db.query('SELECT * FROM tomi_room_red_packets WHERE id=? AND room_id=?',[d.packetId,r.id])).rows[0];
   if(!p)fail(404,'NOT_FOUND','المغلف الأحمر غير موجود.');
   const prev=(await db.query('SELECT coins FROM tomi_room_red_packet_claims WHERE packet_id=? AND user_id=?',[p.id,current.id])).rows[0];
   if(prev)return {claimedCoins:Number(prev.coins),alreadyClaimed:true,wallet:await wallet(db,current.id),packet:await activeRedPacket(db,r.id,current.id)};
   if(p.expires_at<=now()||Number(p.remaining_slots)<=0||Number(p.remaining_coins)<=0)fail(409,'PACKET_EMPTY','انتهى المغلف الأحمر أو نَفدت حصصه.');
   const remSlots=Number(p.remaining_slots),remCoins=Number(p.remaining_coins);
   const share=remSlots===1?remCoins:randomInt(1,Math.max(2,Math.min(remCoins-remSlots+1,Math.floor((remCoins/remSlots)*2))+1));
   const upd=await db.query('UPDATE tomi_room_red_packets SET remaining_coins=remaining_coins-?,remaining_slots=remaining_slots-1 WHERE id=? AND remaining_slots>0 AND remaining_coins>=?',[share,p.id,share]);
   if(upd.changes!==1)fail(409,'PACKET_EMPTY','نَفدت حصص المغلف الأحمر.');
   await db.query('INSERT INTO tomi_room_red_packet_claims(packet_id,user_id,coins,claimed_at) VALUES(?,?,?,?)',[p.id,current.id,share,now()]);
   await wallet(db,current.id);
   await db.query('UPDATE tomi_room_wallets SET coins=coins+? WHERE user_id=?',[share,current.id]);
   await emit(db,r,current,'system',`استلم ${share} كوينز من المغلف الأحمر 🧧`);
   await bump(db,r);
   return {claimedCoins:share,alreadyClaimed:false,wallet:await wallet(db,current.id),packet:await activeRedPacket(db,r.id,current.id)};
  }
  if(name==='daily-tasks-claim'){
   fields(d,['chestIndex','vip']);
   const vip=d.vip===true,specs=vip?vipChestSpecs:dailyChestSpecs,idx=Number(d.chestIndex);
   if(!Number.isInteger(idx)||idx<0||idx>=specs.length)fail(400,'VALIDATION','رقم الصندوق غير صحيح.');
   const info=await readDailyTasks(db,r,current.id);
   if(vip&&!info.isVip)fail(403,'VIP_REQUIRED','هذا الصندوق حصري لعضوية VIP.');
   const list=vip?info.vipChests:info.chests,target=list[idx];
   if(target.status==='claimed')fail(409,'ALREADY_CLAIMED','تم استلام هذا الصندوق مسبقًا.');
   if(target.status!=='claimable')fail(409,'CHEST_NOT_READY','الصندوق بعده مو جاهز؛ أكمل الوقت أو المهام.');
   const col=vip?'claimed_vip':'claimed_chests';
   const updated=[...list.filter(x=>x.status==='claimed').map(x=>x.index),idx];
   await db.query(`UPDATE tomi_room_daily_tasks SET ${col}=? WHERE user_id=? AND day=?`,[JSON.stringify(updated),current.id,info.day]);
   await wallet(db,current.id);
   await db.query('UPDATE tomi_room_wallets SET coins=coins+? WHERE user_id=?',[target.rewardCoins,current.id]);
   return {claimed:true,rewardCoins:target.rewardCoins,wallet:await wallet(db,current.id),dailyTasks:await readDailyTasks(db,r,current.id)};
  }
  return null;
 }
 async function entry(db,r,current){
  const purchased=(await roomCosmetics(db,current.id)).find(x=>x.kind==='entrance'&&Number(x.equipped));
  const style=purchased?.style_id??'glow';
  const name=(await db.query('SELECT display_name FROM tomi_users WHERE id=?',[current.id])).rows[0].display_name;
  const seq=await emit(db,r,current,'system',name+' انضم إلى السالفة');
  await db.query('INSERT INTO tomi_room_entry_effects(room_id,sequence,style_id) VALUES(?,?,?)',[r.id,seq,style]);
  await db.query('INSERT INTO tomi_room_entry_cooldowns(room_id,user_id,last_effect_at) VALUES(?,?,?) ON CONFLICT(room_id,user_id) DO UPDATE SET last_effect_at=excluded.last_effect_at',[r.id,current.id,now()]);await bump(db,r);
 }
 async function receipt(db,roomId,current,nonce){
  const gift=(await db.query('SELECT id FROM tomi_room_support_batches WHERE room_id=? AND sender_id=? AND request_id=?',[roomId,current.id,nonce])).rows[0];
  const legacy=gift?null:(await db.query('SELECT id FROM tomi_room_gifts WHERE room_id=? AND sender_id=? AND request_id=?',[roomId,current.id,nonce])).rows[0];
  if(gift||legacy)return {roomId,requestId:nonce,kind:'gift',receiptId:(gift??legacy).id,wallet:await wallet(db,current.id)};
  const e=(await db.query("SELECT sequence,kind FROM tomi_room_events WHERE room_id=? AND actor_id=? AND request_id=? AND kind='message'",[roomId,current.id,nonce])).rows[0];
  if(e)return {roomId,requestId:nonce,kind:e.kind,sequence:Number(e.sequence)};
  fail(404,'REQUEST_NOT_FOUND','لم يُسجّل هذا الإرسال بعد.');
 }
 return {walletFor:wallet,options,snapshot,history,receipt,entry,verifyJoin,validateSeat,freeSeat,prepare,action,audit,readAdministration,tickStay,readDailyTasks,
  catalog:{gifts:giftCatalog,hasLevels:true,welcomeCoins,dailyCoins,charismaRatio,levels:advancedLevelSpecs,backgrounds:roomBackgroundCatalog,trial:true},
  async wallet(current){return database.transaction(db=>wallet(db,current.id));},
  async claim(current){return database.transaction(async db=>{
   await wallet(db,current.id);
   const q=await db.query('UPDATE tomi_room_wallets SET coins=coins+?,next_claim=? WHERE user_id=? AND next_claim<=?',[dailyCoins,now(86400000),current.id,now()]);
   return {wallet:await wallet(db,current.id),claimed:q.changes===1};
  })}};
}


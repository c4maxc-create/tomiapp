import test from 'node:test';
import assert from 'node:assert/strict';
import {randomUUID} from 'node:crypto';
import {once} from 'node:events';
import {mkdtemp,rm} from 'node:fs/promises';
import {tmpdir} from 'node:os';
import {join} from 'node:path';
import {openDatabase} from '../src/database.mjs';
import {createApp} from '../src/app.mjs';
import {roomProviderFromEnvironment} from '../src/room_provider.mjs';
import {TokenVerifier} from 'livekit-server-sdk';

import {fixture} from './fixtures/room-api.mjs';
test('rooms persist; creation and joins are idempotent and session-bound; listeners cannot moderate',async t=>{
 const api=await fixture(t),a=await api.register('room_owner'),b=await api.register('room_guest');
 const requestId=randomUUID(),r=await api.create(a,{requestId});assert.equal((await api.create(a,{requestId})).id,r.id);
 assert.equal((await api.request('GET','/v1/rooms')).status,401);
 const owner=await api.act(a,r,'join'),guest=await api.act(b,r,'join');assert.equal(owner.data.room.members[0].seat,-1);assert.equal(guest.data.connection.publish,false);
 assert.equal((await api.act(b,r,'join')).data.connection.identity,guest.data.connection.identity);
 assert.equal((await api.act(b,r,'moderate',{targetId:a.user.id,operation:'kick'})).status,403);
 const other=(await api.request('POST','/v1/auth/login',{username:'room_guest',password:'test-only rooms passphrase'})).data;
 assert.equal((await api.act(other,r,'join')).data.error.code,'ROOM_OTHER_DEVICE');
 await api.restart();assert.equal((await api.get(a,r)).memberCount,2);
 assert.equal((await api.act(b,r,'leave',{identity:guest.data.connection.identity})).status,200);assert.equal((await api.get(a,r)).memberCount,1);
});
test('mic requests, approval, mute, roles and kick enforce server permissions and protect owner',async t=>{
 const api=await fixture(t),a=await api.register('stage_owner'),b=await api.register('stage_guest'),c=await api.register('stage_third'),r=await api.create(a);
 await api.act(a,r,'join');await api.act(b,r,'join');await api.act(c,r,'join');
 const mod=(as,target,operation,seat)=>api.act(as,r,'moderate',{targetId:target.user.id,operation,...(seat===undefined?{}:{seat})});
 assert.equal((await mod(a,b,'approve')).status,409);await api.act(b,r,'request-mic');
 let live=(await mod(a,b,'approve',1)).data.room;assert.equal(live.members.find(m=>m.user.id===b.user.id).micAllowed,true);
 assert.ok(api.calls.some(v=>v[0]==='permission'&&v[2]));
 live=(await mod(a,b,'mute')).data.room;assert.equal(live.members.find(m=>m.user.id===b.user.id).micAllowed,false);assert.equal(api.calls.at(-1)[2],false);
 await mod(a,b,'allow-mic');await mod(a,b,'promote');assert.equal((await mod(b,c,'promote')).status,403);assert.equal((await mod(b,a,'kick')).status,403);
 await api.act(c,r,'request-mic');assert.equal((await mod(b,c,'approve',1)).status,409);assert.equal((await mod(b,c,'approve',2)).status,200);
 assert.equal((await mod(b,c,'kick')).status,200);assert.equal((await api.act(c,r,'join')).data.error.code,'ROOM_KICKED');
 assert.equal((await api.act(b,r,'close')).status,403);await mod(a,b,'demote');assert.equal((await mod(b,c,'kick')).status,403);
});
test('provider outages keep durable moderation jobs and restart replays desired permissions',async t=>{
 const api=await fixture(t),a=await api.register('retry_owner'),b=await api.register('retry_guest'),r=await api.create(a);
 await api.act(a,r,'join');await api.act(b,r,'join');await api.act(b,r,'request-mic');
 api.down=true;const r1=await api.act(a,r,'moderate',{targetId:b.user.id,operation:'approve'});assert.equal(r1.data.room.moderationPending,true);
 await api.act(a,r,'moderate',{targetId:b.user.id,operation:'kick'});await api.restart();
 assert.ok(Number((await api.db.query('SELECT COUNT(*) n FROM tomi_voice_jobs')).rows[0].n)>0);
 api.down=false;await api.server.flushRooms();assert.equal(api.calls.at(-1)[0],'remove');assert.equal((await api.get(a,r)).moderationPending,false);
});
test('unlimited listeners can join while one-room/call exclusivity stays atomic; no leaked duplicate membership',async t=>{
 const api=await fixture(t),a=await api.register('limit_owner'),b=await api.register('limit_guest'),c=await api.register('limit_third'),r=await api.create(a,{capacity:2,seatCount:2});
 await api.act(a,r,'join');const joins=await Promise.all([api.act(b,r,'join'),api.act(c,r,'join')]);assert.deepEqual(joins.map(j=>j.status).sort(),[200,200]);
 assert.equal((await api.get(a,r)).memberCount,3);
 assert.equal((await api.act(c,r,'message',{requestId:randomUUID(),text:'أقدر أكتب كمشاهد'})).status,200);
 const another=await api.create(b);assert.equal((await api.act(a,another,'join')).data.error.code,'ROOM_BUSY');
 const thread=(await api.request('POST','/v1/chats',{userId:b.user.id},a.token)).data.conversation;
 assert.equal((await api.request('POST','/v1/calls',{conversationId:thread.id,requestId:randomUUID(),kind:'audio'},a.token)).data.error.code,'ROOM_BUSY');
});
test('expired heartbeat and revoked sessions leave rooms; empty room preserves its identity and settings',async t=>{
 const api=await fixture(t),a=await api.register('expire_owner'),b=await api.register('expire_guest'),r=await api.create(a);
 const own=await api.act(a,r,'join');await api.act(b,r,'join');await api.request('POST','/v1/auth/logout',{},b.token);assert.equal((await api.get(a,r)).memberCount,1);
 await api.db.query('UPDATE tomi_voice_members SET last_seen=? WHERE room_id=?',['2000-01-01T00:00:00.000Z',r.id]);await api.server.sweepRooms();assert.equal((await api.get(a,r)).memberCount,0);
 await api.db.query('UPDATE tomi_voice_rooms SET empty_since=? WHERE id=?',['2000-01-01T00:00:00.000Z',r.id]);await api.server.sweepRooms();assert.equal((await api.get(a,r)).state,'open');
 assert.equal((await api.act(a,r,'join')).status,200);assert.ok(!api.calls.some(v=>v[0]==='close'));assert.ok(own.data.connection.identity);
});
test('blocked peers cannot share a room; disabled setup preserves all other APIs',async t=>{
 const api=await fixture(t),a=await api.register('block_owner'),b=await api.register('block_guest'),r=await api.create(a);await api.act(a,r,'join');
 await api.request('PUT','/v1/chat/blocks/'+b.user.id,{blocked:true},a.token);assert.equal((await api.act(b,r,'join')).data.error.code,'ROOM_BLOCKED');
 assert.equal((await api.request('GET','/v1/rooms',null,b.token)).data.rooms.length,0);
 const off=await fixture(t,{disabled:true}),x=await off.register('disabled_rooms');assert.equal((await off.request('GET','/v1/rooms/settings',null,x.token)).data.configured,false);
 assert.equal((await off.request('POST','/v1/rooms',{requestId:randomUUID(),title:'غرفة',capacity:10,seatCount:4},x.token)).data.error.code,'ROOMS_DISABLED');
 assert.equal((await off.request('GET','/v1/me',null,x.token)).status,200);
});
test('Cloud grants allow only microphone, never admin/data/camera; incomplete and self-hosted settings fail',async()=>{
 assert.equal(roomProviderFromEnvironment({}),null);assert.throws(()=>roomProviderFromEnvironment({ROOM_LIVEKIT_URL:'wss://test.livekit.cloud'}));
 const env={ROOM_LIVEKIT_URL:'wss://test.livekit.cloud',ROOM_LIVEKIT_API_KEY:'test-only-key',ROOM_LIVEKIT_API_SECRET:'test-only-secret-'.repeat(3)};
 assert.throws(()=>roomProviderFromEnvironment({...env,ROOM_LIVEKIT_URL:'wss://private.example.com'}));
 const provider=roomProviderFromEnvironment(env,{client:{}}),r={id:randomUUID()},m={identity:randomUUID(),seat:null,mic_allowed:0};
 for(const publish of [false,true]){
  const grant=await provider.grant(r,{...m,seat:publish?1:null,mic_allowed:publish?1:0});
  const payload=await new TokenVerifier(env.ROOM_LIVEKIT_API_KEY,env.ROOM_LIVEKIT_API_SECRET).verify(grant.token);
  assert.equal(payload.video.canPublish,publish);assert.deepEqual(payload.video.canPublishSources,['microphone']);assert.equal(payload.video.canPublishData,false);assert.ok(!payload.video.roomAdmin);assert.equal(payload.sub,m.identity);assert.ok(payload.exp-Math.floor(Date.now()/1000)<=60);
  assert.ok(!JSON.stringify(grant).includes(env.ROOM_LIVEKIT_API_SECRET));
 }
});
test('owner and moderators can return to an empty mic seat; listeners cannot claim it',async t=>{
 const api=await fixture(t),a=await api.register('return_owner'),b=await api.register('return_guest'),r=await api.create(a);
 await api.act(a,r,'join');await api.act(b,r,'join');await api.act(a,r,'leave-seat');
 assert.equal((await api.act(b,r,'take-seat')).status,403);
 const claim=(await api.act(a,r,'take-seat')).data.room;assert.equal(claim.members.find(m=>m.user.id===a.user.id).seat,-1);
 await api.act(a,r,'moderate',{targetId:b.user.id,operation:'promote'});
 assert.equal((await api.act(b,r,'take-seat')).status,200);
});
test('a stale leave cannot remove a new room connection and private calls exclude joining',async t=>{
 const api=await fixture(t),a=await api.register('stale_owner'),b=await api.register('stale_guest'),r=await api.create(a);
 const one=(await api.act(a,r,'join')).data.connection;await api.act(a,r,'leave',{identity:one.identity});
 const two=(await api.act(a,r,'join')).data.connection;assert.notEqual(two.identity,one.identity);
 await api.act(a,r,'leave',{identity:one.identity});assert.equal((await api.get(a,r)).memberCount,1);
 await api.act(a,r,'leave',{identity:two.identity});
 const thread=(await api.request('POST','/v1/chats',{userId:b.user.id},a.token)).data.conversation;
 const call=await api.request('POST','/v1/calls',{conversationId:thread.id,requestId:randomUUID(),kind:'audio'},a.token);assert.equal(call.status,201);
 assert.equal((await api.act(b,r,'join')).data.error.code,'CALL_BUSY');
});
test('0.7 appends voice rooms without changing the accepted 0.6.1 schema',async()=>{
 const {readFile}=await import('node:fs/promises');
 const old=await readFile(new URL('./fixtures/schema-0.6.1.sql',import.meta.url),'utf8');
 const current=await readFile(new URL('../schema.sql',import.meta.url),'utf8');
 assert.ok(current.startsWith(old.trimEnd()));
});
test('closing retains every token removal until acknowledged, even after SFU DeleteRoom',async t=>{
 const api=await fixture(t),a=await api.register('close_owner'),b=await api.register('close_guest'),r=await api.create(a);
 const one=(await api.act(a,r,'join')).data.connection,two=(await api.act(b,r,'join')).data.connection;
 await api.act(a,r,'close');
 assert.equal(Number((await api.db.query('SELECT COUNT(*) n FROM tomi_voice_jobs WHERE room_id=?',[r.id])).rows[0].n),0);
 assert.equal(Number((await api.db.query('SELECT needs_delete FROM tomi_voice_rooms WHERE id=?',[r.id])).rows[0].needs_delete),0);
 await api.server.flushRooms();
 assert.equal(Number((await api.db.query('SELECT COUNT(*) n FROM tomi_voice_jobs WHERE room_id=?',[r.id])).rows[0].n),0);
 assert.ok([one.identity,two.identity].every(id=>api.calls.some(v=>v[0]==='remove'&&v[1]===id)));
 assert.equal(Number((await api.db.query('SELECT needs_delete FROM tomi_voice_rooms WHERE id=?',[r.id])).rows[0].needs_delete),0);
});

test('owner seat stays reserved while absent and every reentry returns to the same place even with open listeners',async t=>{
 const api=await fixture(t),a=await api.register('fixed_owner'),b=await api.register('fixed_guest'),c=await api.register('fixed_third'),r=await api.create(a,{capacity:2,seatCount:2});
 const one=await api.act(a,r,'join');assert.equal(one.data.room.members[0].seat,-1);
 await api.act(a,r,'leave',{identity:one.data.connection.identity});await api.act(b,r,'join');
 assert.equal((await api.act(c,r,'join')).status,200);
 const two=await api.act(a,r,'join');assert.equal(two.data.room.members.find(m=>m.user.id===a.user.id).seat,-1);
 await api.act(a,r,'moderate',{targetId:b.user.id,operation:'promote'});
 assert.equal((await api.act(b,r,'take-seat',{seat:-1})).data.error.code,'ROOM_RESERVED_SEAT');
 await api.act(b,r,'request-mic');assert.equal((await api.act(a,r,'moderate',{targetId:b.user.id,operation:'approve',seat:-1})).status,403);
 assert.equal((await api.act(a,r,'seat-control',{seat:-1,operation:'unlock'})).status,403);
 await api.act(a,r,'leave-seat');const muted=await api.get(a,r);assert.equal(muted.members.find(m=>m.user.id===a.user.id).seat,-1);
 assert.equal(muted.members.find(m=>m.user.id===a.user.id).micAllowed,false);
});
test('upgrading a seated 0.7 owner changes only their seat and preserves the SFU identity',async t=>{
 const api=await fixture(t),a=await api.register('upgrade_owner'),r=await api.create(a),one=await api.act(a,r,'join');
 await api.db.query('UPDATE tomi_voice_members SET seat=0 WHERE room_id=? AND user_id=?',[r.id,a.user.id]);
 const updated=await api.get(a,r);assert.equal(updated.members[0].seat,-1);assert.equal(updated.members[0].identity,one.data.connection.identity);
 const old=await (await import('node:fs/promises')).readFile(new URL('./fixtures/schema-0.7.sql',import.meta.url),'utf8');
 const fresh=await (await import('node:fs/promises')).readFile(new URL('../schema.sql',import.meta.url),'utf8');assert.ok(fresh.startsWith(old.trimEnd()));
});
test('gifts debit exactly once, persist a receipt and account support across restart, and reject changed retries',async t=>{
 const api=await fixture(t),a=await api.register('gift_owner'),b=await api.register('gift_guest'),r=await api.create(a);
 await api.act(a,r,'join');await api.act(b,r,'join');const body={requestId:randomUUID(),recipientId:b.user.id,giftId:'diamond',quantity:3};
 const one=await api.act(a,r,'gift',body);assert.equal(one.status,200,JSON.stringify(one.data));assert.equal(one.data.wallet.coins,700);
 assert.equal(one.data.room.hasLevels,true);assert.equal(one.data.room.levelXp,60);assert.equal(one.data.room.levelCoins,300);assert.equal(one.data.room.features.level,undefined);assert.equal(one.data.room.features.xp,undefined);
 assert.equal(one.data.room.features.topSupporters.length,1);assert.equal(one.data.room.features.topSupporters[0].points,300);
 const replay=await api.act(a,r,'gift',body);assert.equal(replay.data.receiptId,one.data.receiptId);assert.equal(replay.data.wallet.coins,700);
 assert.equal((await api.act(a,r,'gift',{...body,quantity:4})).data.error.code,'REQUEST_CHANGED');
 await api.restart();const live=await api.get(b,r);assert.equal(live.features.xp,undefined);assert.equal(live.features.events.filter(e=>e.kind==='gift').length,1);
 assert.equal((await api.request('GET','/v1/rooms/wallet',null,a.token)).data.wallet.coins,700);
 const ranking=await api.request('GET',`/v1/rooms/${r.id}/ranking`,null,b.token);assert.equal(ranking.data.leaders[0].points,300);
});
test('simultaneous gift sends cannot overspend; failure leaves no receipt, XP or feed entry',async t=>{
 const api=await fixture(t),a=await api.register('race_owner'),b=await api.register('race_guest'),r=await api.create(a);
 await api.act(a,r,'join');await api.act(b,r,'join');
 const results=await Promise.all(Array.from({length:2},()=>api.act(a,r,'gift',{requestId:randomUUID(),recipientId:b.user.id,giftId:'rocket',quantity:1})));
 assert.deepEqual(results.map(v=>v.status).sort(),[200,409]);assert.equal(results.find(v=>v.status===409).data.error.code,'ROOM_COINS_LOW');
 const live=await api.get(a,r);assert.equal(live.features.xp,undefined);assert.equal(live.features.events.filter(e=>e.kind==='gift').length,1);
 assert.equal((await api.request('GET','/v1/rooms/wallet',null,a.token)).data.wallet.coins,0);
});
test('gifts require active membership and a present recipient; values and wallet claims are server controlled',async t=>{
 const api=await fixture(t),a=await api.register('guard_owner'),b=await api.register('guard_guest'),r=await api.create(a);
 await api.act(a,r,'join');let body={requestId:randomUUID(),recipientId:b.user.id,giftId:'rose',quantity:1};
 assert.equal((await api.act(a,r,'gift',body)).data.error.code,'ROOM_RECIPIENT_LEFT');assert.equal((await api.act(b,r,'gift',{...body,recipientId:a.user.id})).status,403);
 await api.act(b,r,'join');
 for(const patch of [{quantity:0},{quantity:100},{giftId:'free'},{quantity:1.5},{price:0}])assert.equal((await api.act(a,r,'gift',{...body,...patch})).status,400);
 const claims=await Promise.all([api.request('POST','/v1/rooms/wallet/claim',{},a.token),api.request('POST','/v1/rooms/wallet/claim',{},a.token)]);
 assert.ok(claims.every(v=>v.data.claimed===false));
 await api.db.query('UPDATE tomi_room_wallets SET next_claim=? WHERE user_id=?',['2000-01-01T00:00:00.000Z',a.user.id]);
 const later=await Promise.all([api.request('POST','/v1/rooms/wallet/claim',{},a.token),api.request('POST','/v1/rooms/wallet/claim',{},a.token)]);
 assert.equal(later.filter(v=>v.data.claimed).length,1);assert.equal(later[0].data.wallet.coins<=1500,true);
 assert.equal((await api.request('GET','/v1/rooms/wallet',null,a.token)).data.wallet.coins,1500);
});
test('all ten level boundaries advance precisely and level ten is capped while XP keeps accumulating',async()=>{
 const {roomLevel,levelThresholds,charismaFromCoins}=await import('../src/room_catalog.mjs');
 assert.equal(charismaFromCoins(300),60);
 assert.equal(roomLevel(0).level,1);
 for(let i=1;i<10;i++){assert.equal(roomLevel(levelThresholds[i]-1).level,i);const r=roomLevel(levelThresholds[i]);assert.equal(r.level,i+1);assert.equal(r.progress,i===9?1:0);}
 assert.equal(roomLevel(99999999).level,10);assert.equal(roomLevel(99999999).remaining,0);assert.equal(roomLevel(99999999).next,null);
});
test('owner settings persist, password is hashed, only owner edits, and public chat obeys room switches',async t=>{
 const api=await fixture(t),a=await api.register('option_owner'),b=await api.register('option_guest'),r=await api.create(a);await api.act(a,r,'join');
 let live=await api.act(a,r,'settings',{title:'أهل السالفة',announcement:'هلا بالكل',background:'dusk',theme:'rose',companionEnabled:false,password:'test-room-pass',chatDisabled:true});assert.equal(live.status,200,JSON.stringify(live.data));
 assert.equal(live.data.room.title,'أهل السالفة');assert.ok(!JSON.stringify(live.data).includes('test-room-pass'));
 const stored=(await api.db.query('SELECT password_hash FROM tomi_room_options WHERE room_id=?',[r.id])).rows[0].password_hash;assert.match(stored,/^scrypt\$/);
 assert.equal((await api.act(b,r,'join')).data.error.code,'ROOM_PASSWORD');assert.equal((await api.act(b,r,'join',{password:'wrong'})).status,403);
 assert.equal((await api.act(b,r,'join',{password:'test-room-pass'})).status,200);
 assert.equal((await api.act(b,r,'settings',{chatDisabled:false})).status,403);
 assert.equal((await api.act(b,r,'message',{requestId:randomUUID(),text:'هلا'})).data.error.code,'ROOM_CHAT_DISABLED');
 await api.act(a,r,'settings',{chatDisabled:false,password:''});const msg={requestId:randomUUID(),text:'مرحبا بالجميع'};
 assert.equal((await api.act(b,r,'message',msg)).status,200);assert.equal((await api.act(b,r,'message',msg)).status,200);
 assert.equal((await api.act(b,r,'message',{...msg,text:'changed'})).data.error.code,'REQUEST_CHANGED');
 await api.restart();const saved=await api.get(a,r);assert.equal(saved.features.background,'dusk');assert.equal(saved.features.passwordRequired,false);
 assert.equal(saved.features.events.filter(e=>e.kind==='message').length,1);assert.equal(saved.features.announcement,'هلا بالكل');
});
test('seat locks, seat mute and explicit invitations apply on server, unlocking companion seat at level 2',async t=>{
 const api=await fixture(t),a=await api.register('seat_owner'),b=await api.register('seat_guest'),r=await api.create(a);await api.act(a,r,'join');await api.act(b,r,'join');await api.act(b,r,'request-mic');
 await api.act(a,r,'seat-control',{seat:0,operation:'lock'});
 assert.equal((await api.act(a,r,'moderate',{targetId:b.user.id,operation:'approve',seat:0})).data.error.code,'ROOM_SEAT_LOCKED');
 assert.equal((await api.act(b,r,'seat-control',{seat:0,operation:'unlock'})).status,403);
 assert.equal((await api.act(a,r,'invite',{targetId:b.user.id,seat:-1})).status,403);
 // Level 1 advanced room has 4 seats and companion seat (-2) unlocks at Level 2 (5,000 charisma = 25,000 coins).
 assert.equal((await api.act(a,r,'invite',{targetId:b.user.id,seat:-2})).status,403);
 await api.db.query("INSERT INTO tomi_room_support(id,room_id,sender_id,recipient_id,request_id,gift_id,quantity,unit_price,total,created_at) VALUES(?,?,?,?,?,'rocket',25,1000,25000,?)",[randomUUID(),r.id,a.user.id,b.user.id,randomUUID(),new Date().toISOString()]);
 assert.equal((await api.get(a,r)).level,2);
 assert.equal((await api.act(a,r,'invite',{targetId:b.user.id,seat:-2})).status,200);
 assert.equal((await api.get(b,r)).features.invitation.seat,-2);
 let live=await api.act(b,r,'answer-invite',{accept:true});assert.equal(live.data.room.members.find(m=>m.user.id===b.user.id).seat,-2);
 await api.act(a,r,'seat-control',{seat:-2,operation:'mute'});assert.equal((await api.get(b,r)).members.find(m=>m.user.id===b.user.id).micAllowed,false);
 assert.equal((await api.act(a,r,'moderate',{targetId:b.user.id,operation:'allow-mic'})).data.error.code,'ROOM_SEAT_MUTED');
 await api.act(a,r,'seat-control',{seat:-2,operation:'allow'});assert.equal((await api.get(b,r)).members.find(m=>m.user.id===b.user.id).micAllowed,true);
 const c=await api.register('seat_other_mod');await api.act(c,r,'join');
 await api.act(a,r,'moderate',{targetId:b.user.id,operation:'promote'});await api.act(a,r,'moderate',{targetId:c.user.id,operation:'promote'});
 assert.equal((await api.act(c,r,'seat-control',{seat:-2,operation:'mute'})).status,403);
 await api.act(a,r,'settings',{companionEnabled:false});assert.equal((await api.get(b,r)).members.find(m=>m.user.id===b.user.id).seat,null);
 assert.equal((await api.act(a,r,'invite',{targetId:b.user.id,seat:-2})).status,403);
});
test('blacklist unban, offline moderator revocation and audit log require owner authority',async t=>{
 const api=await fixture(t),a=await api.register('admin_owner'),b=await api.register('admin_guest'),r=await api.create(a);await api.act(a,r,'join');const guest=await api.act(b,r,'join');
 await api.act(a,r,'moderate',{targetId:b.user.id,operation:'promote'});await api.act(b,r,'leave',{identity:guest.data.connection.identity});
 let admin=(await api.request('GET',`/v1/rooms/${r.id}/administration`,null,a.token)).data;assert.equal(admin.members[0].role,'moderator');
 await api.act(a,r,'administration',{targetId:b.user.id,operation:'revoke-mod'});await api.act(b,r,'join');
 assert.equal((await api.request('GET',`/v1/rooms/${r.id}/administration`,null,b.token)).status,403);
 await api.act(a,r,'moderate',{targetId:b.user.id,operation:'kick'});assert.equal((await api.act(b,r,'join')).status,403);
 await api.act(a,r,'administration',{targetId:b.user.id,operation:'unban'});assert.equal((await api.act(b,r,'join')).status,200);
 admin=(await api.request('GET',`/v1/rooms/${r.id}/administration`,null,a.token)).data;assert.ok(admin.audit.some(e=>e.action==='unban'));assert.ok(admin.audit.some(e=>e.action==='revoke-mod'));
});
test('room images enforce scope and ownership, attach once, obey image disable and safely replace',async t=>{
 let verifies=0;const storage={readUrl:key=>'https://private.example.test/'+key,verify:async()=>{verifies++;return {width:100,height:120};},delete:async()=>{}};
 const api=await fixture(t,{storage}),a=await api.register('image_owner'),b=await api.register('image_guest'),r=await api.create(a);
 await api.act(a,r,'join');await api.act(b,r,'join');
 async function upload(user,prefix='posts'){
  const id=randomUUID();await api.db.query('INSERT INTO tomi_image_uploads(id,user_id,object_key,content_type,byte_length,content_md5,created_at,expires_at) VALUES(?,?,?,?,?,?,?,?)',
   [id,user.user.id,`tomi/${prefix}/${user.user.id}/${id}.png`,'image/png',100,'test-md5','2026-01-01T00:00:00.000Z','2099-01-01T00:00:00.000Z']);return id;
 }
 const image=await upload(a);
 assert.equal((await api.act(b,r,'message',{requestId:randomUUID(),text:'',imageUploadId:image})).status,400);
 const wrong=await upload(a,'avatars');assert.equal((await api.act(a,r,'message',{requestId:randomUUID(),text:'',imageUploadId:wrong})).status,400);
 const msg={requestId:randomUUID(),text:'صورة الغرفة',imageUploadId:image};
 assert.equal((await api.act(a,r,'message',msg)).status,200);const count=verifies;
 assert.equal((await api.act(a,r,'message',msg)).status,200);assert.equal(verifies,count);
 assert.equal((await api.get(b,r)).features.events.at(-1).image.width,100);
 assert.equal((await api.act(a,r,'gift',{requestId:msg.requestId,recipientId:b.user.id,giftId:'rose',quantity:1})).data.error.code,'REQUEST_CHANGED');
 const cover=await upload(a);assert.equal((await api.act(a,r,'settings',{imageUploadId:cover})).status,200);
 assert.equal((await api.get(b,r)).features.image.height,120);
 await api.act(a,r,'settings',{picture:'moon',imageUploadId:null,imagesDisabled:true});
 assert.equal((await api.db.query('SELECT state FROM tomi_image_uploads WHERE id=?',[cover])).rows[0].state,'deleting');
 const blocked=await upload(b);assert.equal((await api.act(b,r,'message',{requestId:randomUUID(),text:'',imageUploadId:blocked})).data.error.code,'ROOM_IMAGES_DISABLED');
 assert.equal((await api.db.query('SELECT state FROM tomi_image_uploads WHERE id=?',[blocked])).rows[0].state,'pending');
});
test('opening a real 0.7 database preserves accounts, sessions and rooms and adds empty 0.8 ledgers',async t=>{
 const dir=await mkdtemp(join(tmpdir(),'tomi-upgrade08-')),file=join(dir,'old.sqlite');t.after(()=>rm(dir,{recursive:true,force:true}));
 const {DatabaseSync}=await import('node:sqlite'),{readFile}=await import('node:fs/promises');
 const old=new DatabaseSync(file);old.exec(await readFile(new URL('./fixtures/schema-0.7.sql',import.meta.url),'utf8'));
 const user=randomUUID(),room=randomUUID(),time=new Date().toISOString();
 old.prepare('INSERT INTO tomi_users(id,username,display_name,password_hash,recovery_hash,created_at,updated_at) VALUES(?,?,?,?,?,?,?)').run(user,'old_account','حساب محفوظ','test-hash','test-recovery',time,time);
 old.prepare('INSERT INTO tomi_sessions(token_hash,user_id,auth_version,created_at,expires_at) VALUES(?,?,?,?,?)').run('test-old-session',user,1,time,'2099-01-01T00:00:00.000Z');
 old.prepare('INSERT INTO tomi_voice_rooms(id,title,owner_id,capacity,seat_count,created_at) VALUES(?,?,?,?,?,?)').run(room,'غرفتي القديمة',user,20,8,time);old.close();
 const db=await openDatabase({sqliteFile:file});t.after(()=>db.close());
 assert.equal((await db.query('SELECT display_name FROM tomi_users WHERE id=?',[user])).rows[0].display_name,'حساب محفوظ');
 assert.equal((await db.query('SELECT token_hash FROM tomi_sessions')).rows[0].token_hash,'test-old-session');
 assert.equal((await db.query('SELECT id,title FROM tomi_voice_rooms')).rows[0].id,room);
 assert.equal(Number((await db.query('SELECT COUNT(*) n FROM tomi_room_gifts')).rows[0].n),0);
});

test('Phase 2: advanced levels 1..10 unlock exact seats, mods, deputies, company backgrounds and level-9 custom background',async t=>{
 const storage={readUrl:key=>'https://private.example.test/'+key,verify:async()=>({width:1080,height:1920}),delete:async()=>{}};
 const api=await fixture(t,{storage}),owner=await api.register('p2_owner'),peer=await api.register('p2_peer'),r=await api.create(owner);
 await api.act(owner,r,'join');await api.act(peer,r,'join');
 async function setCharisma(targetCharisma){
  const totalCoins=targetCharisma*5; // 20% charisma ratio
  await api.db.query('DELETE FROM tomi_room_support WHERE room_id=?',[r.id]);
  if(totalCoins>0)await api.db.query("INSERT INTO tomi_room_support(id,room_id,sender_id,recipient_id,request_id,gift_id,quantity,unit_price,total,created_at) VALUES(?,?,?,?,?,'rocket',1,1000,?,?)",[randomUUID(),r.id,owner.user.id,peer.user.id,randomUUID(),totalCoins,new Date().toISOString()]);
  return api.get(owner,r);
 }
 async function uploadBg(user){
  const id=randomUUID();
  await api.db.query('INSERT INTO tomi_image_uploads(id,user_id,object_key,content_type,byte_length,content_md5,created_at,expires_at) VALUES(?,?,?,?,?,?,?,?)',
   [id,user.user.id,`tomi/posts/${user.user.id}/${id}.png`,'image/png',100,'test-md5','2026-01-01T00:00:00.000Z','2099-01-01T00:00:00.000Z']);
  return id;
 }
 const expected=[
  [1,0,4,false,2,0,'gray'],
  [2,5000,4,true,3,0,'yellow'],
  [3,25000,10,true,4,0,'orange'],
  [4,100000,10,true,5,0,'diamond'],
  [5,300000,10,true,6,1,'purple_shield'],
  [6,900000,12,true,7,1,'gold_shield'],
  [7,2000000,12,true,8,2,'flame_diamond'],
  [8,5600000,18,true,8,3,'ember'],
  [9,12000000,18,true,9,4,'gold_ember'],
  [10,30000000,24,true,10,5,'crimson_gold'],
 ];
 for(const [lvl,ch,seats,comp,mods,deps,badge] of expected){
  const snap=await setCharisma(ch);
  assert.equal(snap.level,lvl);assert.equal(snap.seatCount,seats);assert.equal(snap.companionUnlocked,comp);
  assert.equal(snap.maxModerators,mods);assert.equal(snap.maxDeputies,deps);assert.equal(snap.levelBadge,badge);
 }
 // Verify level-gated backgrounds & level-9 custom upload + level-10 24th seat (index 23).
 await setCharisma(0);
 assert.equal((await api.act(owner,r,'settings',{background:'company_aurora'})).data.error.code,'ROOM_LEVEL_REQUIRED');
 await setCharisma(5000);
 assert.equal((await api.act(owner,r,'settings',{background:'company_aurora'})).status,200);
 assert.equal((await api.act(owner,r,'settings',{background:'company_diamond'})).data.error.code,'ROOM_LEVEL_REQUIRED');
 const bg1=await uploadBg(owner);
 assert.equal((await api.act(owner,r,'settings',{customBackgroundUploadId:bg1})).data.error.code,'ROOM_LEVEL_REQUIRED');
 await setCharisma(12000000);
 const customRes=await api.act(owner,r,'settings',{customBackgroundUploadId:bg1});
 assert.equal(customRes.status,200,JSON.stringify(customRes.data));
 assert.equal(customRes.data.room.features.background,'custom');
 assert.equal(customRes.data.room.features.customBackground.height,1920);
 await setCharisma(30000000);
 assert.equal((await api.act(owner,r,'seat-control',{seat:23,operation:'lock'})).status,200);
 assert.equal((await api.act(owner,r,'seat-control',{seat:23,operation:'unlock'})).status,200);
 assert.equal((await api.act(owner,r,'seat-control',{seat:24,operation:'lock'})).status,403);
});

test('Phase 2: strict role hierarchy (owner > deputy > moderator > member) and deputy settings/mod limits',async t=>{
 const api=await fixture(t);
 const owner=await api.register('h_owner'),dep1=await api.register('h_dep1'),dep2=await api.register('h_dep2'),mod1=await api.register('h_mod1'),mem=await api.register('h_mem');
 const r=await api.create(owner);
 for(const u of [owner,dep1,dep2,mod1,mem])await api.act(u,r,'join');
 // Level 1: deputy promotion blocked until Level 5.
 assert.equal((await api.act(owner,r,'moderate',{targetId:dep1.user.id,operation:'promote-deputy'})).data.error.code,'ROOM_LEVEL_REQUIRED');
 // Level 1: max 2 moderators enforced.
 assert.equal((await api.act(owner,r,'moderate',{targetId:mod1.user.id,operation:'promote'})).status,200);
 assert.equal((await api.act(owner,r,'moderate',{targetId:dep1.user.id,operation:'promote'})).status,200);
 assert.equal((await api.act(owner,r,'moderate',{targetId:dep2.user.id,operation:'promote'})).data.error.code,'ROOM_MOD_LIMIT');
 await api.act(owner,r,'moderate',{targetId:dep1.user.id,operation:'demote'});
 // Raise to Level 5 (300,000 charisma = 1,500,000 coins) -> 1 deputy max, 6 mods max.
 await api.db.query("INSERT INTO tomi_room_support(id,room_id,sender_id,recipient_id,request_id,gift_id,quantity,unit_price,total,created_at) VALUES(?,?,?,?,?,'rocket',1,1000,1500000,?)",[randomUUID(),r.id,owner.user.id,mem.user.id,randomUUID(),new Date().toISOString()]);
 assert.equal((await api.act(owner,r,'moderate',{targetId:dep1.user.id,operation:'promote-deputy'})).status,200);
 assert.equal((await api.act(owner,r,'moderate',{targetId:dep2.user.id,operation:'promote-deputy'})).data.error.code,'ROOM_DEPUTY_LIMIT');
 // Raise to Level 7 (2,000,000 charisma = 10,000,000 coins) -> 2 deputies max.
 await api.db.query("INSERT INTO tomi_room_support(id,room_id,sender_id,recipient_id,request_id,gift_id,quantity,unit_price,total,created_at) VALUES(?,?,?,?,?,'rocket',1,1000,8500000,?)",[randomUUID(),r.id,owner.user.id,mem.user.id,randomUUID(),new Date().toISOString()]);
 assert.equal((await api.act(owner,r,'moderate',{targetId:dep2.user.id,operation:'promote-deputy'})).status,200);
 // Deputy can edit title & announcement, NOT password or chatDisabled.
 assert.equal((await api.act(dep1,r,'settings',{title:'غرفة الأبطال',announcement:'أهلا بالجميع'})).status,200);
 assert.equal((await api.act(dep1,r,'settings',{chatDisabled:true})).status,403);
 assert.equal((await api.act(dep1,r,'settings',{password:'secret123'})).status,403);
 // Moderator cannot edit settings, cannot kick/mute owner or deputy.
 assert.equal((await api.act(mod1,r,'settings',{title:'غير مسموح'})).status,403);
 assert.equal((await api.act(mod1,r,'moderate',{targetId:owner.user.id,operation:'kick'})).status,403);
 assert.equal((await api.act(mod1,r,'moderate',{targetId:dep1.user.id,operation:'kick'})).status,403);
 assert.equal((await api.act(dep1,r,'take-seat',{seat:0})).status,200);
 assert.equal((await api.act(mod1,r,'moderate',{targetId:dep1.user.id,operation:'mute'})).status,403);
 // Deputy cannot kick/mute owner or another deputy, nor appoint deputies.
 assert.equal((await api.act(dep1,r,'moderate',{targetId:owner.user.id,operation:'kick'})).status,403);
 assert.equal((await api.act(dep1,r,'moderate',{targetId:dep2.user.id,operation:'kick'})).status,403);
 assert.equal((await api.act(dep1,r,'moderate',{targetId:mem.user.id,operation:'promote-deputy'})).status,403);
 // Deputy CAN demote/promote moderators, mute a seated moderator, and kick a moderator or member.
 assert.equal((await api.act(mod1,r,'take-seat',{seat:1})).status,200);
 assert.equal((await api.act(dep1,r,'moderate',{targetId:mod1.user.id,operation:'mute'})).status,200);
 assert.equal((await api.act(dep1,r,'moderate',{targetId:mod1.user.id,operation:'demote'})).status,200);
 assert.equal((await api.act(dep1,r,'moderate',{targetId:mem.user.id,operation:'promote'})).status,200);
 assert.equal((await api.act(dep1,r,'moderate',{targetId:mod1.user.id,operation:'kick'})).status,200);
 // Owner CAN mute and kick a deputy.
 assert.equal((await api.act(owner,r,'moderate',{targetId:dep1.user.id,operation:'mute'})).status,200);
 assert.equal((await api.act(owner,r,'moderate',{targetId:dep1.user.id,operation:'kick'})).status,200);
 // Deputy role persists on clean re-entry after leaving.
 const dep2Member=(await api.get(dep2,r)).members.find(m=>m.user.id===dep2.user.id);
 await api.act(dep2,r,'leave',{identity:dep2Member.identity});
 await api.act(dep2,r,'join');
 assert.equal((await api.get(dep2,r)).members.find(m=>m.user.id===dep2.user.id).role,'deputy');
});

test('Voice Rooms 2.0: 16-gift luxury catalog, daily tasks & treasure chests, seat reactions/mini-games, and red packets',async t=>{
 const api=await fixture(t);
 const owner=await api.register('vr2_owner'),peer=await api.register('vr2_peer');
 const catalogRes=await api.request('GET','/v1/rooms/gifts',null,owner.token);
 assert.equal(catalogRes.status,200);
 assert.equal(catalogRes.data.gifts.length,16);
 assert.equal(catalogRes.data.gifts.find(g=>g.id==='bow')?.price,300);
 assert.equal(catalogRes.data.gifts.find(g=>g.id==='king_throne')?.price,1200);

 const r=await api.create(owner);
 await api.act(owner,r,'join');
 await api.act(peer,r,'join');
 const startWallet=(await api.request('GET','/v1/rooms/wallet',null,peer.token)).data.wallet.coins;
 if(startWallet<500)await api.db.query('UPDATE tomi_room_wallets SET coins=2000 WHERE user_id=?',[peer.user.id]);
 const ownerStartWallet=(await api.request('GET','/v1/rooms/wallet',null,owner.token)).data.wallet.coins;
 if(ownerStartWallet<500)await api.db.query('UPDATE tomi_room_wallets SET coins=2000 WHERE user_id=?',[owner.user.id]);

 const initTasks=await api.request('GET',`/v1/rooms/${r.id}/daily-tasks`,null,peer.token);
 assert.equal(initTasks.status,200);
 assert.equal(initTasks.data.chests.length,6);
 assert.equal(initTasks.data.vipChests.length,2);
 assert.equal(initTasks.data.tasks.length,3);

 const prefRes=await api.request('PUT',`/v1/rooms/${r.id}/preferences`,{following:true},peer.token);
 assert.equal(prefRes.status,200);
 const giftRes=await api.act(peer,r,'gift',{requestId:randomUUID(),recipientId:owner.user.id,giftId:'bow',quantity:1});
 assert.equal(giftRes.status,200,JSON.stringify(giftRes.data));
 assert.equal((await api.get(owner,r)).levelXp,60);
 const msgRes=await api.act(peer,r,'message',{requestId:randomUUID(),text:'منورين الروم'});
 assert.equal(msgRes.status,200);

 const readyTasks=await api.request('GET',`/v1/rooms/${r.id}/daily-tasks`,null,peer.token);
 assert.equal(readyTasks.status,200);
 assert.ok(readyTasks.data.tasks.every(task=>task.done===true));
 assert.equal(readyTasks.data.chests[0].status,'claimable');

 const beforeClaimCoins=(await api.request('GET','/v1/rooms/wallet',null,peer.token)).data.wallet.coins;
 const claimRes=await api.request('POST',`/v1/rooms/${r.id}/daily-tasks/claim`,{chestIndex:0,vip:false},peer.token);
 assert.equal(claimRes.status,200,JSON.stringify(claimRes.data));
 assert.equal(claimRes.data.claimed,true);
 assert.equal(claimRes.data.rewardCoins,15);
 assert.equal(claimRes.data.wallet.coins,beforeClaimCoins+15);
 const dupClaim=await api.request('POST',`/v1/rooms/${r.id}/daily-tasks/claim`,{chestIndex:0,vip:false},peer.token);
 assert.equal(dupClaim.status,409);
 assert.equal(dupClaim.data.error.code,'ALREADY_CLAIMED');
 const vipClaim=await api.request('POST',`/v1/rooms/${r.id}/daily-tasks/claim`,{chestIndex:0,vip:true},peer.token);
 assert.equal(vipClaim.status,403);
 assert.equal(vipClaim.data.error.code,'VIP_REQUIRED');

 const diceRes=await api.act(owner,r,'interact',{kind:'dice'});
 assert.equal(diceRes.status,200,JSON.stringify(diceRes.data));
 assert.ok(diceRes.data.reaction.badge.length>0);
 const laughRes=await api.act(owner,r,'interact',{kind:'laugh'});
 assert.equal(laughRes.status,200,JSON.stringify(laughRes.data));
 assert.ok(laughRes.data.reaction.badge.length>0);
 const snap=await api.get(owner,r);
 assert.ok(snap.features.events.some(e=>e.kind==='reaction'));

 const packetRes=await api.act(owner,r,'red-packet',{requestId:randomUUID(),coins:100,slots:2});
 assert.equal(packetRes.status,200,JSON.stringify(packetRes.data));
 assert.equal(packetRes.data.packet.totalCoins,100);
 const pid=packetRes.data.packet.id;
 const claimPeer=await api.act(peer,r,'red-packet-claim',{packetId:pid});
 assert.equal(claimPeer.status,200,JSON.stringify(claimPeer.data));
 const claimOwner=await api.act(owner,r,'red-packet-claim',{packetId:pid});
 assert.equal(claimOwner.status,200,JSON.stringify(claimOwner.data));
 assert.equal(claimPeer.data.claimedCoins+claimOwner.data.claimedCoins,100);
 const peerAfterCoins=claimPeer.data.wallet.coins;
 const dupPacket=await api.act(peer,r,'red-packet-claim',{packetId:pid});
 assert.equal(dupPacket.status,200);
 assert.equal(dupPacket.data.alreadyClaimed,true);
 assert.equal(dupPacket.data.wallet.coins,peerAfterCoins);
});

test('Voice Rooms 2.1: daily room XP breakdown, red packet XP, levelRemaining, and hourly stay XP once per hour',async t=>{
 const api=await fixture(t);
 const owner=await api.register('xp21_owner'),peer=await api.register('xp21_peer');
 const r=await api.create(owner);
 await api.act(owner,r,'join');
 const peerJoin=await api.act(peer,r,'join');
 const peerId=peerJoin.data.connection.identity;
 await api.db.query('UPDATE tomi_room_wallets SET coins=2000 WHERE user_id IN (?,?)',[owner.user.id,peer.user.id]);

 // Gift (300 coins = 60 XP) + Red Packet (100 coins = 20 XP) = 80 XP total.
 assert.equal((await api.act(peer,r,'gift',{requestId:randomUUID(),recipientId:owner.user.id,giftId:'bow',quantity:1})).status,200);
 assert.equal((await api.act(peer,r,'red-packet',{requestId:randomUUID(),coins:100,slots:2})).status,200);
 let snap=await api.get(peer,r);
 assert.equal(snap.levelXp,80);
 assert.equal(snap.levelRemaining,4920);
 assert.equal(snap.features.todayGiftXp,80);
 assert.equal(snap.features.myTodayGiftXp,80);
 assert.equal(snap.features.todayStayXp,0);
 assert.equal(snap.features.todayGiftMax,120000);
 assert.equal(snap.features.todayStayMax,5000);
 assert.equal(snap.features.todayMaxXp,125000);
 assert.equal(snap.features.todayXp,80);
 assert.equal(snap.features.level,undefined);
 assert.equal(snap.features.xp,undefined);

 // Simulate 5 minutes stay in the same Baghdad hour for regular member (grants 5 XP once).
 const tenSecAgo=new Date(Date.now()-10000).toISOString();
 await api.db.query('UPDATE tomi_room_stay_xp SET hour_seconds=295,last_tick_at=?,awarded_in_hour=0 WHERE room_id=? AND user_id=?',[tenSecAgo,r.id,peer.user.id]);
 assert.equal((await api.act(peer,r,'heartbeat',{identity:peerId})).status,200);
 snap=await api.get(peer,r);
 assert.equal(snap.features.todayStayXp,5);
 assert.equal(snap.features.myTodayStayXp,5);
 assert.equal(snap.features.todayXp,85);
 assert.equal(snap.levelXp,85);
 assert.equal(snap.levelRemaining,4915);

 // Second heartbeat inside the same hour must not double-grant stay XP.
 await api.db.query('UPDATE tomi_room_stay_xp SET last_tick_at=? WHERE room_id=? AND user_id=?',[tenSecAgo,r.id,peer.user.id]);
 assert.equal((await api.act(peer,r,'heartbeat',{identity:peerId})).status,200);
 snap=await api.get(peer,r);
 assert.equal(snap.features.todayStayXp,5);
 assert.equal(snap.levelXp,85);

 // VIP owner gets 10 XP for 5 minutes stay in the same hour.
 const ownerSnap=await api.get(owner,r);
 const ownerIdentity=ownerSnap.members.find(m=>m.user.id===owner.user.id).identity;
 await api.db.query('UPDATE tomi_room_stay_xp SET hour_seconds=295,last_tick_at=?,awarded_in_hour=0 WHERE room_id=? AND user_id=?',[tenSecAgo,r.id,owner.user.id]);
 assert.equal((await api.act(owner,r,'heartbeat',{identity:ownerIdentity})).status,200);
 snap=await api.get(owner,r);
 assert.equal(snap.features.todayStayXp,15);
 assert.equal(snap.features.myTodayStayXp,10);
 assert.equal(snap.features.todayXp,95);
 assert.equal(snap.levelXp,95);
});

test('Voice Rooms 2.3: visible seat sections obey room level, seat lock vacates without hiding, and 10-minute temp-kick blocks rejoin',async t=>{
 const api=await fixture(t);
 const owner=await api.register('s23_owner'),dep=await api.register('s23_dep'),mod=await api.register('s23_mod'),mem=await api.register('s23_mem');
 const r=await api.create(owner);
 await api.act(owner,r,'join');await api.act(dep,r,'join');await api.act(mod,r,'join');await api.act(mem,r,'join');

 // Level 1 has 4 unlocked seats: requesting 8 visibleSeats must fail with ROOM_LEVEL_REQUIRED.
 assert.equal((await api.act(owner,r,'settings',{visibleSeats:8})).data.error.code,'ROOM_LEVEL_REQUIRED');

 // Promote room to Level 10 (30,000,000 charisma -> 24 unlocked seats).
 await api.db.query("INSERT INTO tomi_room_support(id,room_id,sender_id,recipient_id,request_id,gift_id,quantity,unit_price,total,created_at) VALUES(?,?,?,?,?,'rocket',1,150000000,150000000,?)",[randomUUID(),r.id,owner.user.id,mem.user.id,randomUUID(),new Date().toISOString()]);
 await api.act(owner,r,'moderate',{targetId:dep.user.id,operation:'promote-deputy'});
 await api.act(owner,r,'moderate',{targetId:mod.user.id,operation:'promote'});

 // Seat member on seat 10, then narrow visibleSeats to Section 1 (8): member is lowered, seat 10 rejected, seat 7 works.
 await api.act(mem,r,'request-mic');
 assert.equal((await api.act(owner,r,'moderate',{targetId:mem.user.id,operation:'approve',seat:10})).status,200);
 assert.equal((await api.act(owner,r,'settings',{visibleSeats:8})).status,200);
 let snap=await api.get(owner,r);
 assert.equal(snap.features.visibleSeats,8);
 assert.equal(snap.members.find(m=>m.user.id===mem.user.id).seat,null);
 assert.equal((await api.act(mod,r,'take-seat',{seat:10})).data.error.code,'ROOM_RESERVED_SEAT');
 assert.equal((await api.act(mod,r,'take-seat',{seat:7})).status,200);

 // Re-expanding to Section 2 (14) makes seat 10 available again.
 assert.equal((await api.act(owner,r,'settings',{visibleSeats:14})).status,200);
 assert.equal((await api.act(mod,r,'take-seat',{seat:10})).status,200);

 // Locking an occupied seat vacates its occupant while keeping the seat locked (not hidden).
 await api.act(mem,r,'request-mic');
 assert.equal((await api.act(dep,r,'moderate',{targetId:mem.user.id,operation:'approve',seat:2})).status,200);
 assert.equal((await api.act(dep,r,'seat-control',{seat:2,operation:'lock'})).status,200);
 snap=await api.get(owner,r);
 assert.equal(snap.members.find(m=>m.user.id===mem.user.id).seat,null);
 assert.equal(snap.features.seats.find(s=>s.seat===2)?.locked,true);

 // Moderator cannot temp-kick deputy (hierarchy enforced), but moderator CAN temp-kick regular member for 10 minutes.
 assert.equal((await api.act(mod,r,'moderate',{targetId:dep.user.id,operation:'temp-kick'})).status,403);
 assert.equal((await api.act(mod,r,'moderate',{targetId:mem.user.id,operation:'temp-kick'})).status,200);
 const blockedRejoin=await api.act(mem,r,'join');
 assert.equal(blockedRejoin.status,403);
 assert.equal(blockedRejoin.data.error.code,'ROOM_TEMP_KICKED');

 // Deputy lifting the restriction lets the member rejoin cleanly.
 assert.equal((await api.act(dep,r,'administration',{targetId:mem.user.id,operation:'unban'})).status,200);
 assert.equal((await api.act(mem,r,'join')).status,200);
});

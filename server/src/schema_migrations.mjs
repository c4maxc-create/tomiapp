// Retired constraints must not be recreated before additive migrations run.
const retiredOwnerIndex=/CREATE UNIQUE INDEX IF NOT EXISTS tomi_one_owned_voice_room ON tomi_voice_rooms\(owner_id\) WHERE state='open';\s*/;
export const portableSchema=source=>source
 .replace(retiredOwnerIndex,'')
 .replace(/kind IN\('uno','snakes'(?:,'jackaroo','camel')?\)/,"kind IN('uno','snakes','jackaroo','camel','wheel')")
 .replace(/CHECK\(seat_count BETWEEN 2 AND 8\)/,'CHECK(seat_count BETWEEN 2 AND 24)')
 .replace(/CHECK\(role IN \('owner','moderator','member'\)\)/,"CHECK(role IN ('owner','deputy','moderator','member'))")
 .replace(/CHECK\(seat BETWEEN -2 AND 7 AND seat<>-1\)/,'CHECK(seat BETWEEN -2 AND 23 AND seat<>-1)')+`
CREATE TABLE IF NOT EXISTS tomi_room_seat_display (
 room_id TEXT PRIMARY KEY REFERENCES tomi_voice_rooms(id) ON DELETE CASCADE,
 visible_seats INTEGER NOT NULL CHECK(visible_seats BETWEEN 2 AND 24),
 updated_at TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS tomi_room_temp_kicks (
 room_id TEXT NOT NULL REFERENCES tomi_voice_rooms(id) ON DELETE CASCADE,
 user_id TEXT NOT NULL REFERENCES tomi_users(id) ON DELETE CASCADE,
 kicked_by TEXT NOT NULL REFERENCES tomi_users(id) ON DELETE CASCADE,
 expires_at TEXT NOT NULL,
 PRIMARY KEY(room_id,user_id)
);
`;
export function postgresSchema(source){
 return portableSchema(source).replace(/CREATE VIEW IF NOT EXISTS /g,'CREATE OR REPLACE VIEW ')+`
DO $tomi_game_kinds$
BEGIN
 IF EXISTS(SELECT 1 FROM pg_constraint WHERE conrelid='tomi_game_matches'::regclass AND conname='tomi_game_matches_kind_check' AND pg_get_constraintdef(oid) NOT LIKE '%wheel%') THEN
  ALTER TABLE tomi_game_matches DROP CONSTRAINT tomi_game_matches_kind_check;
  ALTER TABLE tomi_game_matches ADD CONSTRAINT tomi_game_matches_kind_check CHECK(kind IN('uno','snakes','jackaroo','camel','wheel'));
 END IF;
END;
$tomi_game_kinds$;
DO $tomi_support_upgrade$
BEGIN
 IF EXISTS(SELECT 1 FROM pg_constraint
   WHERE conrelid='tomi_support_events'::regclass
   AND conname='tomi_support_events_gift_id_fkey' AND confdeltype<>'c') THEN
  ALTER TABLE tomi_support_events DROP CONSTRAINT tomi_support_events_gift_id_fkey;
  ALTER TABLE tomi_support_events ADD CONSTRAINT tomi_support_events_gift_id_fkey
   FOREIGN KEY(gift_id) REFERENCES tomi_room_support(id) ON DELETE CASCADE;
 END IF;
END;
$tomi_support_upgrade$;
DO $tomi_room_levels_upgrade$
BEGIN
 IF EXISTS(SELECT 1 FROM pg_constraint WHERE conrelid='tomi_voice_rooms'::regclass AND conname='tomi_voice_rooms_seat_count_check' AND pg_get_constraintdef(oid) NOT LIKE '%24%') THEN
  ALTER TABLE tomi_voice_rooms DROP CONSTRAINT tomi_voice_rooms_seat_count_check;
  ALTER TABLE tomi_voice_rooms ADD CONSTRAINT tomi_voice_rooms_seat_count_check CHECK(seat_count BETWEEN 2 AND 24);
 END IF;
 IF EXISTS(SELECT 1 FROM pg_constraint WHERE conrelid='tomi_voice_members'::regclass AND conname='tomi_voice_members_role_check' AND pg_get_constraintdef(oid) NOT LIKE '%deputy%') THEN
  ALTER TABLE tomi_voice_members DROP CONSTRAINT tomi_voice_members_role_check;
  ALTER TABLE tomi_voice_members ADD CONSTRAINT tomi_voice_members_role_check CHECK(role IN ('owner','deputy','moderator','member'));
 END IF;
 IF EXISTS(SELECT 1 FROM pg_constraint WHERE conrelid='tomi_room_seats'::regclass AND conname='tomi_room_seats_seat_check' AND pg_get_constraintdef(oid) NOT LIKE '%23%') THEN
  ALTER TABLE tomi_room_seats DROP CONSTRAINT tomi_room_seats_seat_check;
  ALTER TABLE tomi_room_seats ADD CONSTRAINT tomi_room_seats_seat_check CHECK(seat BETWEEN -2 AND 23 AND seat<>-1);
 END IF;
END;
$tomi_room_levels_upgrade$;
`;
}
function migrateSupportSQLite(db){
 const gift=db.prepare('PRAGMA foreign_key_list(tomi_support_events)').all().find(x=>x.from==='gift_id');
 if(!gift||gift.on_delete==='CASCADE')return;
 // This link table has no dependents. Rebuild atomically, retaining every link.
 db.exec('BEGIN IMMEDIATE');
 try{
  db.exec(`CREATE TABLE tomi_support_events_upgrade (
   room_id TEXT NOT NULL,sequence BIGINT NOT NULL,
   gift_id TEXT NOT NULL REFERENCES tomi_room_support(id) ON DELETE CASCADE,
   PRIMARY KEY(room_id,sequence),
   FOREIGN KEY(room_id,sequence) REFERENCES tomi_room_events(room_id,sequence) ON DELETE CASCADE
  );
  INSERT INTO tomi_support_events_upgrade(room_id,sequence,gift_id)
   SELECT room_id,sequence,gift_id FROM tomi_support_events;
  DROP TABLE tomi_support_events;
  ALTER TABLE tomi_support_events_upgrade RENAME TO tomi_support_events;`);
  db.exec('COMMIT');
 }catch(error){db.exec('ROLLBACK');throw error;}
}
function rebuildSQLiteTable(db,table,needCheck,transform,postSql=''){
 const sql=db.prepare("SELECT sql FROM sqlite_master WHERE type='table' AND name=?").get(table)?.sql;
 if(!sql||!needCheck(sql))return;
 db.exec('PRAGMA foreign_keys=OFF');
 try{
  db.exec('BEGIN IMMEDIATE');
  const upgraded=transform(sql.replace(new RegExp(`\\b${table}\\b`),`${table}_upgrade`));
  if(upgraded===sql)throw Error(`Unsupported ${table} constraint migration`);
  db.exec(upgraded);
  db.exec(`INSERT INTO ${table}_upgrade SELECT * FROM ${table};
   DROP TABLE ${table};
   ALTER TABLE ${table}_upgrade RENAME TO ${table};${postSql}`);
  if(db.prepare('PRAGMA foreign_key_check').all().length)throw Error(`${table} migration foreign key check failed`);
  db.exec('COMMIT');
 }catch(error){db.exec('ROLLBACK');throw error;}finally{db.exec('PRAGMA foreign_keys=ON');}
}

// SQLite cannot ALTER a CHECK. Preserve matches, child receipts and memberships in one transaction.
export function migrateSQLite(db){
 rebuildSQLiteTable(
  db,'tomi_game_matches',
  sql=>!sql.includes("'wheel'"),
  sql=>sql.replace(/kind IN\('uno','snakes'(?:,'jackaroo','camel')?\)/,"kind IN('uno','snakes','jackaroo','camel','wheel')"),
  'CREATE INDEX IF NOT EXISTS tomi_game_due ON tomi_game_matches(status,due_at);',
 );
 rebuildSQLiteTable(
  db,'tomi_voice_rooms',
  sql=>sql.includes('seat_count BETWEEN 2 AND 8'),
  sql=>sql.replace(/seat_count BETWEEN 2 AND 8/,'seat_count BETWEEN 2 AND 24'),
 );
 rebuildSQLiteTable(
  db,'tomi_voice_members',
  sql=>!sql.includes("'deputy'"),
  sql=>sql.replace(/role IN \('owner','moderator','member'\)/,"role IN ('owner','deputy','moderator','member')"),
  "CREATE UNIQUE INDEX IF NOT EXISTS tomi_one_voice_seat ON tomi_voice_members(room_id,seat) WHERE state='active' AND seat IS NOT NULL;",
 );
 rebuildSQLiteTable(
  db,'tomi_room_seats',
  sql=>sql.includes('seat BETWEEN -2 AND 7'),
  sql=>sql.replace(/seat BETWEEN -2 AND 7/,'seat BETWEEN -2 AND 23'),
 );
 migrateSupportSQLite(db);
}

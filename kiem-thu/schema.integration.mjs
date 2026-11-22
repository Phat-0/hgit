import fs from 'node:fs';
import assert from 'node:assert/strict';
import {PGlite} from '@electric-sql/pglite';
import {pgcrypto} from '@electric-sql/pglite/contrib/pgcrypto';
import {btree_gist} from '@electric-sql/pglite/contrib/btree_gist';
const db=new PGlite({extensions:{pgcrypto,btree_gist}});
try {
  await db.exec('CREATE ROLE anon; CREATE ROLE authenticated; CREATE ROLE service_role; CREATE SCHEMA auth; CREATE TABLE auth.users(id uuid PRIMARY KEY);');
  await db.exec(fs.readFileSync(new URL('../co-so-du-lieu/schema.sql', import.meta.url), 'utf8'));
  const {rows:[shape]}=await db.query(`SELECT
    (SELECT count(*)::int FROM pg_class WHERE relnamespace='public'::regnamespace AND relkind='r') AS tables,
    (SELECT count(*)::int FROM pg_class WHERE relnamespace='public'::regnamespace AND relkind='r' AND relrowsecurity) AS rls,
    (SELECT count(*)::int FROM pg_class WHERE relnamespace='public'::regnamespace AND relkind='v') AS views,
    (SELECT count(*)::int FROM pg_constraint WHERE connamespace='public'::regnamespace AND conrelid<>0 AND contype<>'n') AS constraints,
    (SELECT count(*)::int FROM pg_trigger t JOIN pg_class c ON c.oid=t.tgrelid WHERE c.relnamespace='public'::regnamespace AND NOT t.tgisinternal) AS triggers`);
  assert.deepEqual(shape,{tables:50,rls:50,views:1,constraints:272,triggers:11});
  const {rows:[checks]}=await db.query(`SELECT
    has_table_privilege('anon','public.pham_vi_combo','SELECT') AS public_scope,
    has_table_privilege('authenticated','public.phong_co_cau_hinh','SELECT') AS public_room_view,
    has_function_privilege('anon','public.tao_cau_hinh_dat_phong()','EXECUTE') AS public_config`);
  assert.deepEqual(checks,{public_scope:false,public_room_view:false,public_config:false});
  console.log('PASS schema công khai',shape);
} catch(error) {
  console.error(error.code,error.message,error.detail,error.position);
  process.exitCode=1;
} finally { await db.close(); }

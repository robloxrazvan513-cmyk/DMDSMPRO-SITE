-- DMDSMPRO Skript Marketplace schema (also applied to Supabase project nckyaqngzvnsbqaptvgj)
create table if not exists public.store_products (
 id uuid primary key default gen_random_uuid(), name text not null check(char_length(name) between 2 and 120),
 category text not null, description text not null default '', price_eur numeric(10,2) not null check(price_eur>=0),
 image_url text, minecraft_version text, dependencies text, file_path text, active boolean not null default true,
 created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create index if not exists store_products_active_created_idx on public.store_products(active,created_at desc);

create table if not exists public.store_coupons (
 id uuid primary key default gen_random_uuid(), code text not null unique check(code=upper(code)),
 discount_type text not null check(discount_type in ('percent','fixed_eur')),
 discount_value numeric(10,2) not null check(discount_value>0), active boolean not null default true,
 max_uses integer check(max_uses is null or max_uses>0), uses integer not null default 0 check(uses>=0),
 expires_at timestamptz, created_at timestamptz not null default now()
);
create table if not exists public.store_settings (
 id integer primary key default 1 check(id=1), paypal_url text not null default '',
 discord_url text not null default 'https://discord.gg/JU7yzRjxDE',
 currency text not null default 'EUR' check(currency in ('EUR','RON')),
 eur_ron_rate numeric(10,4) not null default 5 check(eur_ron_rate>0), updated_at timestamptz not null default now()
);
insert into public.store_settings(id) values(1) on conflict(id) do nothing;

create table if not exists public.store_orders (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete restrict,
 buyer_name text not null, buyer_email text not null, paypal_name text not null, discord_name text,
 currency text not null check(currency in ('EUR','RON')), subtotal_eur numeric(10,2) not null check(subtotal_eur>=0),
 discount_eur numeric(10,2) not null default 0 check(discount_eur>=0), total_eur numeric(10,2) not null check(total_eur>=0),
 total_display numeric(10,2) not null check(total_display>=0), coupon_code text,
 status text not null default 'pending' check(status in ('pending','approved','rejected','delivered')),
 rejection_reason text, payment_proof_path text, created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create index if not exists store_orders_user_created_idx on public.store_orders(user_id,created_at desc);
create index if not exists store_orders_status_created_idx on public.store_orders(status,created_at desc);

create table if not exists public.store_order_items (
 id uuid primary key default gen_random_uuid(), order_id uuid not null references public.store_orders(id) on delete cascade,
 product_id uuid references public.store_products(id) on delete set null, product_snapshot jsonb not null,
 unit_price_eur numeric(10,2) not null check(unit_price_eur>=0), quantity integer not null default 1 check(quantity between 1 and 10),
 created_at timestamptz not null default now()
);
create index if not exists store_order_items_order_idx on public.store_order_items(order_id);

create table if not exists public.store_reviews (
 id uuid primary key default gen_random_uuid(), order_id uuid not null references public.store_orders(id) on delete cascade,
 product_id uuid not null references public.store_products(id) on delete cascade,
 user_id uuid not null references auth.users(id) on delete cascade, rating integer not null check(rating between 1 and 5),
 message text not null check(char_length(message) between 5 and 1500), approved boolean not null default false,
 created_at timestamptz not null default now(), unique(order_id,product_id)
);

alter table public.store_products enable row level security;
alter table public.store_coupons enable row level security;
alter table public.store_settings enable row level security;
alter table public.store_orders enable row level security;
alter table public.store_order_items enable row level security;
alter table public.store_reviews enable row level security;

drop policy if exists store_products_public_read on public.store_products;
create policy store_products_public_read on public.store_products for select to anon,authenticated using (
 active or (select private.is_active_staff()) or exists(
  select 1 from public.store_order_items oi join public.store_orders o on o.id=oi.order_id
  where oi.product_id=store_products.id and o.user_id=(select auth.uid()) and o.status in ('approved','delivered')
 )
);
drop policy if exists store_products_staff_write on public.store_products;
create policy store_products_staff_write on public.store_products for all to authenticated using((select private.is_active_staff())) with check((select private.is_active_staff()));

drop policy if exists store_settings_public_read on public.store_settings;
create policy store_settings_public_read on public.store_settings for select to anon,authenticated using(true);
drop policy if exists store_settings_staff_write on public.store_settings;
create policy store_settings_staff_write on public.store_settings for all to authenticated using((select private.is_active_staff())) with check((select private.is_active_staff()));

drop policy if exists store_coupons_staff_only on public.store_coupons;
create policy store_coupons_staff_only on public.store_coupons for all to authenticated using((select private.is_active_staff())) with check((select private.is_active_staff()));

drop policy if exists store_orders_owner_read on public.store_orders;
create policy store_orders_owner_read on public.store_orders for select to authenticated using(user_id=(select auth.uid()) or (select private.is_active_staff()));
drop policy if exists store_orders_staff_update on public.store_orders;
create policy store_orders_staff_update on public.store_orders for update to authenticated using((select private.is_active_staff())) with check((select private.is_active_staff()));
drop policy if exists store_orders_staff_delete on public.store_orders;
create policy store_orders_staff_delete on public.store_orders for delete to authenticated using((select private.is_active_staff()));

drop policy if exists store_order_items_owner_read on public.store_order_items;
create policy store_order_items_owner_read on public.store_order_items for select to authenticated using(
 exists(select 1 from public.store_orders o where o.id=order_id and (o.user_id=(select auth.uid()) or (select private.is_active_staff())))
);
drop policy if exists store_order_items_staff_delete on public.store_order_items;
create policy store_order_items_staff_delete on public.store_order_items for delete to authenticated using((select private.is_active_staff()));

drop policy if exists store_reviews_public_read on public.store_reviews;
create policy store_reviews_public_read on public.store_reviews for select to anon,authenticated using(approved or user_id=(select auth.uid()) or (select private.is_active_staff()));
drop policy if exists store_reviews_owner_insert on public.store_reviews;
create policy store_reviews_owner_insert on public.store_reviews for insert to authenticated with check(
 user_id=(select auth.uid()) and exists(
  select 1 from public.store_orders o join public.store_order_items oi on oi.order_id=o.id
  where o.id=store_reviews.order_id and o.user_id=(select auth.uid()) and o.status in ('approved','delivered')
   and oi.product_id=store_reviews.product_id
 )
);
drop policy if exists store_reviews_staff_update on public.store_reviews;
create policy store_reviews_staff_update on public.store_reviews for update to authenticated using((select private.is_active_staff())) with check((select private.is_active_staff()));
drop policy if exists store_reviews_staff_delete on public.store_reviews;
create policy store_reviews_staff_delete on public.store_reviews for delete to authenticated using((select private.is_active_staff()));

create or replace function public.store_create_order(p_buyer_name text,p_paypal_name text,p_discord_name text,p_currency text,p_coupon_code text,p_items jsonb)
returns uuid language plpgsql security definer set search_path=public,pg_temp as $$
declare
 v_uid uuid:=auth.uid(); v_email text; v_order uuid; v_item jsonb; v_product public.store_products%rowtype;
 v_qty integer; v_subtotal numeric(10,2):=0; v_discount numeric(10,2):=0; v_total numeric(10,2);
 v_currency text:=upper(coalesce(p_currency,'EUR')); v_rate numeric(10,4):=5; v_coupon public.store_coupons%rowtype;
 v_code text:=upper(trim(coalesce(p_coupon_code,'')));
begin
 if v_uid is null then raise exception 'Trebuie să te conectezi înainte de comandă.'; end if;
 if length(trim(coalesce(p_buyer_name,'')))<2 or length(trim(coalesce(p_paypal_name,'')))<2 then raise exception 'Completează numele și numele folosit în PayPal.'; end if;
 if jsonb_typeof(p_items)<>'array' or jsonb_array_length(p_items)<1 or jsonb_array_length(p_items)>20 then raise exception 'Coșul este gol sau conține prea multe produse.'; end if;
 select email into v_email from auth.users where id=v_uid;
 if v_email is null then raise exception 'Contul nu are adresă de email.'; end if;
 if v_currency not in ('EUR','RON') then raise exception 'Monedă invalidă.'; end if;
 select eur_ron_rate into v_rate from public.store_settings where id=1;
 for v_item in select value from jsonb_array_elements(p_items) loop
  select * into v_product from public.store_products where id=(v_item->>'product_id')::uuid and active=true;
  if not found then raise exception 'Un produs din coș nu mai este disponibil.'; end if;
  v_qty:=greatest(1,least(10,coalesce((v_item->>'quantity')::integer,1)));
  v_subtotal:=v_subtotal+(v_product.price_eur*v_qty);
 end loop;
 if v_code<>'' then
  select * into v_coupon from public.store_coupons where code=v_code and active=true
   and (expires_at is null or expires_at>now()) and (max_uses is null or uses<max_uses) for update;
  if not found then raise exception 'Codul de reducere nu este valid sau a expirat.'; end if;
  if v_coupon.discount_type='percent' then v_discount:=round(v_subtotal*least(v_coupon.discount_value,100)/100,2);
  else v_discount:=least(v_subtotal,v_coupon.discount_value); end if;
  update public.store_coupons set uses=uses+1 where id=v_coupon.id;
 end if;
 v_total:=greatest(0,v_subtotal-v_discount);
 insert into public.store_orders(user_id,buyer_name,buyer_email,paypal_name,discord_name,currency,subtotal_eur,discount_eur,total_eur,total_display,coupon_code)
 values(v_uid,trim(p_buyer_name),v_email,trim(p_paypal_name),nullif(trim(coalesce(p_discord_name,'')),''),v_currency,v_subtotal,v_discount,v_total,case when v_currency='RON' then round(v_total*v_rate,2) else v_total end,nullif(v_code,''))
 returning id into v_order;
 for v_item in select value from jsonb_array_elements(p_items) loop
  select * into v_product from public.store_products where id=(v_item->>'product_id')::uuid and active=true;
  v_qty:=greatest(1,least(10,coalesce((v_item->>'quantity')::integer,1)));
  insert into public.store_order_items(order_id,product_id,product_snapshot,unit_price_eur,quantity)
  values(v_order,v_product.id,jsonb_build_object('name',v_product.name,'category',v_product.category,'description',v_product.description,'image_url',v_product.image_url,'minecraft_version',v_product.minecraft_version,'dependencies',v_product.dependencies),v_product.price_eur,v_qty);
 end loop;
 return v_order;
end; $$;
revoke all on function public.store_create_order(text,text,text,text,text,jsonb) from public,anon;
grant execute on function public.store_create_order(text,text,text,text,text,jsonb) to authenticated;

create or replace function public.store_attach_payment_proof(p_order_id uuid,p_path text) returns void
language plpgsql security definer set search_path=public,pg_temp as $$
begin
 if auth.uid() is null then raise exception 'Trebuie să te conectezi.'; end if;
 if p_path is null or split_part(p_path,'/',1)<>auth.uid()::text or split_part(p_path,'/',2)<>p_order_id::text then raise exception 'Calea dovezii nu este validă.'; end if;
 if not exists(select 1 from storage.objects where bucket_id='store-proofs' and name=p_path) then raise exception 'Fotografia dovezii nu a fost încărcată.'; end if;
 update public.store_orders set payment_proof_path=p_path,updated_at=now() where id=p_order_id and user_id=auth.uid() and status='pending';
 if not found then raise exception 'Comanda nu a fost găsită sau nu mai poate fi modificată.'; end if;
end; $$;
revoke all on function public.store_attach_payment_proof(uuid,text) from public,anon;
grant execute on function public.store_attach_payment_proof(uuid,text) to authenticated;

grant select on public.store_products,public.store_settings,public.store_reviews to anon,authenticated;
grant select on public.store_orders,public.store_order_items to authenticated;
grant select,insert,update,delete on public.store_products,public.store_coupons,public.store_settings,public.store_orders,public.store_order_items,public.store_reviews to authenticated;

insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types) values
 ('store-proofs','store-proofs',false,5242880,array['image/jpeg','image/png','image/webp']),
 ('store-files','store-files',false,20971520,array['application/zip','application/x-zip-compressed','text/plain','application/octet-stream'])
on conflict(id) do update set public=false,file_size_limit=excluded.file_size_limit,allowed_mime_types=excluded.allowed_mime_types;

drop policy if exists store_proofs_owner_insert on storage.objects;
create policy store_proofs_owner_insert on storage.objects for insert to authenticated with check(bucket_id='store-proofs' and (storage.foldername(name))[1]=(select auth.uid())::text);
drop policy if exists store_proofs_owner_read on storage.objects;
create policy store_proofs_owner_read on storage.objects for select to authenticated using(bucket_id='store-proofs' and ((storage.foldername(name))[1]=(select auth.uid())::text or (select private.is_active_staff())));
drop policy if exists store_proofs_admin_delete on storage.objects;
create policy store_proofs_admin_delete on storage.objects for delete to authenticated using(bucket_id='store-proofs' and (select private.is_active_staff()));
drop policy if exists store_files_admin_all on storage.objects;
create policy store_files_admin_all on storage.objects for all to authenticated using(bucket_id='store-files' and (select private.is_active_staff())) with check(bucket_id='store-files' and (select private.is_active_staff()));
drop policy if exists store_files_customer_download on storage.objects;
create policy store_files_customer_download on storage.objects for select to authenticated using(bucket_id='store-files' and exists(
 select 1 from public.store_order_items oi join public.store_orders o on o.id=oi.order_id join public.store_products p on p.id=oi.product_id
 where o.user_id=(select auth.uid()) and o.status in ('approved','delivered') and p.file_path=name
));

-- Garden letters: run this once in the Supabase SQL editor.
-- The tables have row level security on and no policies, so the public (anon) key
-- can't read or write them directly. Everything goes through the functions below,
-- which only touch the letters for the pair code they're given.

create table if not exists pairs (
  code text primary key check (char_length(code) >= 12),
  created_at timestamptz not null default now()
);

create table if not exists letters (
  id uuid primary key,
  pair_code text not null references pairs(code) on delete cascade,
  title text not null,
  body text not null,
  photo text,
  seal text not null default 'clay',
  sign_off text not null default '— me',
  rule text not null default 'now',
  deliver_at timestamptz,
  created_at timestamptz not null default now(),
  delivered_at timestamptz,
  read_at timestamptz,
  hearted_at timestamptz
);

create index if not exists letters_pair on letters (pair_code, created_at);

alter table pairs enable row level security;
alter table letters enable row level security;

create or replace function create_pair(p_code text) returns void
language sql security definer set search_path = public as $$
  insert into pairs (code) values (p_code) on conflict (code) do nothing;
$$;

create or replace function pair_exists(p_code text) returns boolean
language sql security definer set search_path = public as $$
  select exists (select 1 from pairs where code = p_code);
$$;

create or replace function send_letter(p_code text, p_letter jsonb) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not exists (select 1 from pairs where code = p_code) then
    raise exception 'Unknown pair code';
  end if;
  if octet_length(coalesce(p_letter->>'photo', '')) > 3000000 then
    raise exception 'Photo is too large';
  end if;
  insert into letters (id, pair_code, title, body, photo, seal, sign_off, rule, deliver_at)
  values (
    (p_letter->>'id')::uuid, p_code, p_letter->>'title', p_letter->>'body', p_letter->>'photo',
    coalesce(p_letter->>'seal', 'clay'), coalesce(p_letter->>'sign_off', '— me'),
    coalesce(p_letter->>'rule', 'now'), (p_letter->>'deliver_at')::timestamptz
  )
  on conflict (id) do nothing;
end;
$$;

create or replace function fetch_letters(p_code text) returns setof letters
language sql security definer set search_path = public as $$
  select * from letters where pair_code = p_code order by created_at;
$$;

create or replace function update_letter(
  p_code text, p_id uuid, p_delivered timestamptz, p_read timestamptz, p_hearted timestamptz
) returns void
language sql security definer set search_path = public as $$
  update letters set
    delivered_at = coalesce(delivered_at, p_delivered),
    read_at = coalesce(read_at, p_read),
    hearted_at = coalesce(hearted_at, p_hearted)
  where id = p_id and pair_code = p_code;
$$;

revoke all on function create_pair(text), pair_exists(text), send_letter(text, jsonb), fetch_letters(text),
  update_letter(text, uuid, timestamptz, timestamptz, timestamptz) from public;
grant execute on function create_pair(text), pair_exists(text), send_letter(text, jsonb), fetch_letters(text),
  update_letter(text, uuid, timestamptz, timestamptz, timestamptz) to anon;

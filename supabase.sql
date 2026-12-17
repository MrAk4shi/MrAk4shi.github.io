-- Execute este script no SQL Editor do seu projeto Supabase.
create schema if not exists private;

create table if not exists private.draw_state (
  id boolean primary key default true check (id = true),
  initialized boolean not null default false
);

create table if not exists private.assignments (
  participant text primary key,
  recipient text not null unique,
  drawn_at timestamptz
);

revoke all on schema private from public, anon, authenticated;
revoke all on all tables in schema private from public, anon, authenticated;

create or replace function public.ensure_draw()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_names text[] := array['Akashi','Foxy','Orlando','Hekate','Deli','Satoru','Kito','Aleff','S','Pefull','Leal'];
  v_shuffled text[];
  v_initialized boolean;
  v_i integer;
begin
  insert into private.draw_state(id, initialized)
  values (true, false)
  on conflict (id) do nothing;

  select initialized into v_initialized
  from private.draw_state where id = true
  for update;

  if not v_initialized then
    loop
      select array_agg(n order by gen_random_uuid())
      into v_shuffled
      from unnest(v_names) as t(n);

      exit when not exists (
        select 1
        from generate_subscripts(v_names, 1) as s(i)
        where v_names[s.i] = v_shuffled[s.i]
      );
    end loop;

    delete from private.assignments;
    for v_i in 1..array_length(v_names, 1) loop
      insert into private.assignments(participant, recipient)
      values (v_names[v_i], v_shuffled[v_i]);
    end loop;

    update private.draw_state set initialized = true where id = true;
  end if;
end;
$$;

create or replace function public.get_draw_state(p_name text)
returns json
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_names text[] := array['Akashi','Foxy','Orlando','Hekate','Deli','Satoru','Kito','Aleff','S','Pefull','Leal'];
  v_result text;
  v_drawn boolean;
  v_remaining text[];
  v_total integer;
begin
  if not (p_name = any(v_names)) then
    raise exception 'Participante inválido.';
  end if;

  perform public.ensure_draw();

  select recipient, drawn_at is not null
  into v_result, v_drawn
  from private.assignments
  where participant = p_name;

  select coalesce(array_agg(a.recipient order by array_position(v_names, a.recipient)), array[]::text[])
  into v_remaining
  from private.assignments a
  where a.drawn_at is null and a.recipient <> p_name;

  select count(*) into v_total
  from private.assignments where drawn_at is not null;

  return json_build_object(
    'already_drawn', v_drawn,
    'result', case when v_drawn then v_result else null end,
    'remaining', v_remaining,
    'total_drawn', v_total
  );
end;
$$;

create or replace function public.draw_for(p_name text)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_names text[] := array['Akashi','Foxy','Orlando','Hekate','Deli','Satoru','Kito','Aleff','S','Pefull','Leal'];
  v_result text;
  v_drawn_at timestamptz;
begin
  if not (p_name = any(v_names)) then
    raise exception 'Participante inválido.';
  end if;

  perform public.ensure_draw();

  -- Serializa as operações para evitar duas retiradas concorrentes.
  perform 1 from private.draw_state where id = true for update;

  select recipient, drawn_at
  into v_result, v_drawn_at
  from private.assignments
  where participant = p_name
  for update;

  if v_drawn_at is not null then
    raise exception 'Este participante já realizou o sorteio.';
  end if;

  update private.assignments
  set drawn_at = now()
  where participant = p_name;

  return v_result;
end;
$$;

revoke all on function public.ensure_draw() from public;
revoke all on function public.get_draw_state(text) from public;
revoke all on function public.draw_for(text) from public;
grant execute on function public.get_draw_state(text) to anon, authenticated;
grant execute on function public.draw_for(text) to anon, authenticated;

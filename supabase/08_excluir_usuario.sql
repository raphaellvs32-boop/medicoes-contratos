-- 08 · Excluir usuário (Configurações › Pessoas)
-- Rode uma vez no SQL Editor do Supabase. Pode rodar de novo sem problema.
-- Remove o login (auth.users) e o perfil da pessoa. As medições e contratos que ela lançou
-- continuam no banco, com o nome dela gravado em "criado por". O histórico de auditoria também fica.

create or replace function public.admin_excluir_usuario(p_id uuid)
returns void language plpgsql security definer set search_path = public as $$
declare v_email text; v_admin boolean;
begin
  if not public.sou_admin() then raise exception 'Somente administradores podem excluir usuários.'; end if;
  if p_id = auth.uid() then raise exception 'Você não pode excluir a própria conta.'; end if;
  select email, (ativo and acessos ->> 'config' = 'editar') into v_email, v_admin from public.perfis where id = p_id;
  if v_email is null then select email into v_email from auth.users where id = p_id; end if;
  if v_email is null then raise exception 'Usuário não encontrado.'; end if;
  if coalesce(v_admin, false) and not exists (select 1 from public.perfis p where p.id <> p_id and p.ativo and p.acessos ->> 'config' = 'editar') then
    raise exception 'Precisa existir pelo menos um administrador ativo.';
  end if;
  delete from public.perfis where id = p_id;
  delete from auth.users where id = p_id;
  insert into public.auditoria (por, por_nome, acao, detalhe) values (auth.uid(), public.meu_nome(), 'Excluiu usuário', v_email);
end $$;

revoke execute on function public.admin_excluir_usuario(uuid) from public, anon;
grant execute on function public.admin_excluir_usuario(uuid) to authenticated;

notify pgrst, 'reload schema';

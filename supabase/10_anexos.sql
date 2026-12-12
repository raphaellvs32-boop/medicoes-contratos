-- Anexos dos lançamentos de medição (BM, NF, e-mails, planilhas).
-- Arquivos ficam no bucket privado "anexos"; a tabela guarda o vínculo com o lançamento.
-- Acesso segue o módulo Medição: ler = usuário ativo; anexar/remover = nível "editar".

create table if not exists public.anexos (
  id bigserial primary key,
  medicao_id bigint not null references public.medicoes(id) on delete cascade,
  nome text not null,
  caminho text not null unique,
  tamanho bigint,
  tipo text,
  criado_por uuid default auth.uid(),
  criado_nome text default public.meu_nome(),
  criado_em timestamptz not null default now()
);
create index if not exists anexos_medicao_idx on public.anexos (medicao_id);
alter table public.anexos enable row level security;

drop policy if exists anexos_ler on public.anexos;
create policy anexos_ler on public.anexos for select using (public.sou_ativo());
drop policy if exists anexos_incluir on public.anexos;
create policy anexos_incluir on public.anexos for insert with check (public.meu_nivel('medicao') = 'editar');
drop policy if exists anexos_excluir on public.anexos;
create policy anexos_excluir on public.anexos for delete using (public.meu_nivel('medicao') = 'editar' or public.sou_admin());

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('anexos', 'anexos', false, 10485760, array[
  'application/pdf','image/png','image/jpeg','image/webp',
  'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet','application/vnd.ms-excel',
  'application/vnd.openxmlformats-officedocument.wordprocessingml.document','application/msword',
  'application/vnd.ms-outlook','message/rfc822','text/csv','text/plain','application/zip','application/octet-stream'])
on conflict (id) do update set public = false, file_size_limit = excluded.file_size_limit, allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists anexos_arq_ler on storage.objects;
create policy anexos_arq_ler on storage.objects for select to authenticated using (bucket_id = 'anexos' and public.sou_ativo());
drop policy if exists anexos_arq_incluir on storage.objects;
create policy anexos_arq_incluir on storage.objects for insert to authenticated with check (bucket_id = 'anexos' and public.meu_nivel('medicao') = 'editar');
drop policy if exists anexos_arq_excluir on storage.objects;
create policy anexos_arq_excluir on storage.objects for delete to authenticated using (bucket_id = 'anexos' and (public.meu_nivel('medicao') = 'editar' or public.sou_admin()));

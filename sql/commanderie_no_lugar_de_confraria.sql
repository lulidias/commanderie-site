-- =====================================================================
-- 2026-12-07 · "Commanderie" no lugar de "confraria" nos e-mails automáticos
-- (o site já foi padronizado). "a confraria oficial dos vinhos de Bordeaux"
-- vira "a voz oficial dos vinhos de Bordeaux". Mantém "Honrarias e confrarias"
-- e a categoria de despesa "Jantares e Confrarias". 100% reexecutável.
-- =====================================================================
update public.email_modelos set
  assunto   = replace(replace(replace(assunto,'a confraria oficial dos vinhos de Bordeaux','a voz oficial dos vinhos de Bordeaux'),'confraria','Commanderie'),'Confraria','Commanderie'),
  titulo    = replace(replace(replace(titulo, 'a confraria oficial dos vinhos de Bordeaux','a voz oficial dos vinhos de Bordeaux'),'confraria','Commanderie'),'Confraria','Commanderie'),
  corpo     = replace(replace(replace(corpo,  'a confraria oficial dos vinhos de Bordeaux','a voz oficial dos vinhos de Bordeaux'),'confraria','Commanderie'),'Confraria','Commanderie'),
  cta_label = replace(replace(coalesce(cta_label,''),'confraria','Commanderie'),'Confraria','Commanderie')
where assunto ilike '%confraria%' or titulo ilike '%confraria%' or corpo ilike '%confraria%' or cta_label ilike '%confraria%';

select chave, nome from public.email_modelos where corpo ilike '%confraria%' order by chave;  -- deve voltar vazio

-- Carteira do novo ano: "grandes Bordeaux" em vez de "grandes vinhos"
update public.email_modelos
   set corpo = replace(corpo, 'seja um ano de grandes vinhos e de muita fraternidade', 'seja um ano de grandes Bordeaux e de muita fraternidade')
 where chave = 'carteira_ano_novo';
select chave, corpo from public.email_modelos where chave = 'carteira_ano_novo';

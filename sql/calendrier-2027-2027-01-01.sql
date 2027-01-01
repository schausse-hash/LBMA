-- =====================================================================
-- LBMA — CÉDULE 2027 (saison régulière + gabarit des séries)
-- Préparé le 1er janvier 2027. À appliquer en un seul bloc, une seule fois.
--
-- CE QUE ÇA FAIT
--   Ajoute les 75 matchs de saison régulière 2027 et les 17 matchs de séries 2027.
--   Aucune ligne 2026 n'est modifiée. La saison active ne change PAS :
--   le site public reste sur 2026 jusqu'à sql/saison-2027.sql (la bascule).
--
-- COMMENT
--   Même cédule qu'en 2026 (mêmes équipes, même numéro de match), décalée de
--   364 jours : un vendredi reste un vendredi. Du samedi 8 mai au samedi 7 août 2027.
--   Fête Nationale : jeudi 24 juin 2027.
--   Les matchs déplacés en 2026 reviennent à leur place d'origine :
--     nos 9, 10, 11   : Fête des Patriotes, lundi 24 mai
--     nos 17, 18, 19  : vendredi 28 mai
--     nos 25, 26      : samedi 5 juin
--     nos 32, 33, 34  : vendredi 18 juin
--     nos 58, 59      : samedi 17 juillet (déplacés en 2026 sans note de report)
--     no 62           : vendredi 23 juillet
--   Les samedis qui avaient reçu un 3e match reviennent à 2 matchs, 09H00 et 10H45 :
--     nos 48, 49, 53, 54, 63, 64, 68, 69.
--
-- TERRAINS À CONFIRMER (le terrain d'origine n'a pas été conservé en 2026)
--     24 mai : AUTEUIL     28 mai : JARRY 1     5 juin : AUTEUIL     17 juillet : AUTEUIL
--   Ils se corrigent ensuite dans l'admin (Calendrier, saison 2027).
--
-- RETOUR ARRIÈRE (seulement si aucun match 2027 n'a été joué : 75 + 17 lignes)
--   delete from matchs_regulier where saison = 2027;
--   delete from matchs_series   where saison = 2027;
-- =====================================================================

do $calendrier2027$
declare
  jours constant text[] := array['DIMANCHE','LUNDI','MARDI','MERCREDI','JEUDI','VENDREDI','SAMEDI'];
  n int;
begin
  -- Garde-fous : on n'ajoute jamais par-dessus une cédule existante
  select count(*) into n from matchs_regulier where saison = 2027;
  if n > 0 then raise exception 'STOP : % matchs réguliers 2027 existent déjà. Rien n''a été modifié.', n; end if;
  select count(*) into n from matchs_series where saison = 2027;
  if n > 0 then raise exception 'STOP : % matchs de séries 2027 existent déjà. Rien n''a été modifié.', n; end if;

  -- 1) Saison régulière
  insert into matchs_regulier (saison, no_match, date, jour, heure, visiteur, local, score_visiteur, score_local, endroit, status, special, notes)
  select 2027, m.no_match, d.jour2027, jours[extract(dow from d.jour2027)::int + 1],
         coalesce(o.heure, m.heure), m.visiteur, m.local, null, null,
         coalesce(o.endroit, m.endroit), 'avenir',
         case when m.no_match in (9, 10, 11) then 'Fête des Patriotes'
              when m.special = '9 mai'  then '8 mai'
              when m.special = '8 août' then '7 août'
              else nullif(m.special, '') end,
         ''
  from matchs_regulier m
  left join (values
      -- no, date 2027 (null = 2026 + 364 jours), heure, terrain (null = comme en 2026)
      ( 9, date '2027-05-24', '08H30', 'AUTEUIL'),
      (10, date '2027-05-24', '10H00', 'AUTEUIL'),
      (11, date '2027-05-24', '11H30', 'AUTEUIL'),
      (17, date '2027-05-28', '18H30', 'JARRY 1'),
      (18, date '2027-05-28', '20H00', 'JARRY 1'),
      (19, date '2027-05-28', '21H30', 'JARRY 1'),
      (25, date '2027-06-05', '09H00', 'AUTEUIL'),
      (26, date '2027-06-05', '10H45', 'AUTEUIL'),
      (32, date '2027-06-18', '18H30', 'JARRY 1'),
      (33, date '2027-06-18', '20H00', 'JARRY 1'),
      (34, date '2027-06-18', '21H30', 'JARRY 1'),
      (37, date '2027-06-24', '08H30', null),
      (38, date '2027-06-24', '10H00', null),
      (39, date '2027-06-24', '11H30', null),
      (48, null, '09H00', null),
      (49, null, '10H45', null),
      (53, null, '09H00', null),
      (54, null, '10H45', null),
      (58, date '2027-07-17', '09H00', 'AUTEUIL'),
      (59, date '2027-07-17', '10H45', 'AUTEUIL'),
      (62, date '2027-07-23', '21H30', 'JARRY 1'),
      (63, null, '09H00', null),
      (64, null, '10H45', null),
      (68, null, '09H00', null),
      (69, null, '10H45', null)
    ) as o(no_match, jour2027, heure, endroit) on o.no_match = m.no_match
  cross join lateral (select coalesce(o.jour2027, m.date + 364) as jour2027) d
  where m.saison = 2026
  order by m.no_match;

  -- 2) Gabarit des séries : équipes « À DÉTERMINER » jusqu'au classement final, rangs conservés
  insert into matchs_series (saison, ronde, no_match, date, jour, heure, visiteur, local, endroit, status, notes, serie_id, serie_format, seed_visiteur, seed_local)
  select 2027, ronde, no_match, date + 364, jours[extract(dow from date + 364)::int + 1], heure,
         'À DÉTERMINER', 'À DÉTERMINER', endroit, 'avenir',
         case when no_match in (5, 6, 11, 16, 17) then 'Si nécessaire' else '' end,
         serie_id, serie_format, seed_visiteur, seed_local
  from matchs_series where saison = 2026 and no_match <> 12
  order by no_match;
  -- No 12 (3e partie de la demi-finale B) : pas joué en 2026, remis dans le gabarit
  insert into matchs_series (saison, ronde, no_match, date, jour, heure, visiteur, local, endroit, status, notes, serie_id, serie_format, seed_visiteur, seed_local)
  values (2027, 'DEMI-FINALE', 12, date '2027-09-10', 'VENDREDI', '20H45', 'À DÉTERMINER', 'À DÉTERMINER', 'JARRY 1', 'avenir', 'Si nécessaire', 'R2-B', '2DE3', null, 2);

  -- 3) Contrôles : à la moindre anomalie, tout est annulé
  select count(distinct no_match) into n from matchs_regulier where saison = 2027 and no_match between 1 and 75;
  if n <> 75 or (select count(*) from matchs_regulier where saison = 2027) <> 75 then
    raise exception 'STOP : il faut 75 matchs réguliers numérotés de 1 à 75 (trouvé %). Tout est annulé.', n;
  end if;
  select count(distinct no_match) into n from matchs_series where saison = 2027 and no_match between 1 and 17;
  if n <> 17 or (select count(*) from matchs_series where saison = 2027) <> 17 then
    raise exception 'STOP : il faut 17 matchs de séries numérotés de 1 à 17 (trouvé %). Tout est annulé.', n;
  end if;
  if (select min(date) <> date '2027-05-08' or max(date) <> date '2027-08-07' from matchs_regulier where saison = 2027) then
    raise exception 'STOP : la saison doit aller du 8 mai au 7 août 2027. Tout est annulé.';
  end if;
  if exists (select 1 from matchs_regulier where saison = 2027 group by date, heure, endroit having count(*) > 1) then
    raise exception 'STOP : deux matchs à la même heure sur le même terrain. Tout est annulé.';
  end if;
  if exists (select 1 from matchs_regulier m cross join lateral (values (m.visiteur), (m.local)) e(equipe)
             where m.saison = 2027 group by m.date, e.equipe having count(*) > 1) then
    raise exception 'STOP : une équipe joue deux fois le même jour. Tout est annulé.';
  end if;
  raise notice 'OK : 75 matchs réguliers et 17 matchs de séries 2027 ajoutés. Saison active inchangée.';
end $calendrier2027$;


-- ---------------------------------------------------------------------
-- VÉRIFICATION (lecture seule, à lancer une requête à la fois)
-- ---------------------------------------------------------------------
-- Attendu : 75 matchs, du 2027-05-08 au 2027-08-07
-- select count(*), min(date), max(date) from matchs_regulier where saison = 2027;
-- Attendu : 17 matchs, du 2027-08-27 au 2027-09-25
-- select count(*), min(date), max(date) from matchs_series where saison = 2027;
-- Attendu : 2026
-- select valeur from saison_info where cle = 'saison_active';

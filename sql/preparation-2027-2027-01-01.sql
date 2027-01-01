-- =====================================================================
-- LBMA — PRÉPARATION DE LA SAISON 2027 (1er janvier 2027)
--
-- À appliquer en une seule fois, APRÈS la fusion de la PR qui porte ce
-- fichier (sinon la page « Équipes » annoncerait un repêchage en cours).
--
-- Ce que ça fait :
--   1. saison_info.repechage = « 17 avril 2027 au Cerf Blanc »
--      (remplace l'étape 1 de sql/saison-2027.sql)
--   2. COPIE les joueurs actifs 2026 dans la liste 2027 : cote, coordonnées,
--      photo, numéro, position, bio. Attendu : 66 joueurs.
--      Les lignes 2026 ne sont PAS modifiées : les cartes 2026 y lisent
--      leurs photos et leurs bios. (Remplace « Nouvelle Saison » dans l'admin.)
--   3. Règlement : même texte qu'en 2026, étiquette « Version 2027 ».
--      La version 2026 est gardée dans backup_reglements_2027_01_01.
--
-- Ce que ça ne fait PAS : saison_active reste 2026. La bascule se fait
-- ensuite avec sql/saison-2027.sql, au moment choisi par Sergio.
--
-- Tout ou rien : si une vérification échoue, rien n'est modifié.
-- Retour arrière : à la fin du fichier.
-- =====================================================================

do $prep2027$
declare n_avant int; n_actifs int; n_copies int; n_apres int; n_regl int;
begin
  if exists (select 1 from joueurs_liste where saison = '2027') then
    raise exception 'STOP : la liste 2027 contient déjà % joueurs. Rien n''a été modifié.',
      (select count(*) from joueurs_liste where saison = '2027');
  end if;
  select count(*), count(*) filter (where actif is not false) into n_avant, n_actifs
    from joueurs_liste where saison = '2026';

  -- 1) Date et lieu du repêchage
  update saison_info set valeur = '17 avril 2027 au Cerf Blanc' where cle = 'repechage';

  -- 2) Copie des joueurs actifs 2026 vers 2027
  insert into joueurs_liste (saison, nom, cote, role, actif, telephone1, telephone2, telephone, courriel,
                             naissance, adresse, ville, code_postal, province,
                             photo_url, note_bio, numero_chandail, position)
  select '2027', nom, cote, role, true, telephone1, telephone2, telephone, courriel,
         naissance, adresse, ville, code_postal, province,
         photo_url, note_bio, numero_chandail, position
  from joueurs_liste
  where saison = '2026' and actif is not false
  order by nom;
  get diagnostics n_copies = row_count;

  select count(*) into n_apres from joueurs_liste where saison = '2026';
  if n_copies = 0 or n_copies <> n_actifs or n_apres <> n_avant then
    raise exception 'STOP : % copies pour % actifs, 2026 passe de % à % lignes. Rien n''a été modifié.',
      n_copies, n_actifs, n_avant, n_apres;
  end if;

  -- 3) Règlement : sauvegarde de la version 2026, puis étiquette 2027 (texte inchangé)
  create table backup_reglements_2027_01_01 as select * from page_config where page = 'reglements';
  alter table backup_reglements_2027_01_01 enable row level security;
  update page_config
     set data = data || jsonb_build_object('version', '2027', 'lastUpdate', '2027-01-01'), updated_at = now()
   where page = 'reglements' and data->>'version' = '2026';
  get diagnostics n_regl = row_count;
  if n_regl <> 1 then
    raise exception 'STOP : règlement 2026 introuvable (% ligne). Rien n''a été modifié.', n_regl;
  end if;

  raise notice 'OK : % joueurs copiés en 2027, % lignes 2026 intactes, règlement étiqueté 2027', n_copies, n_apres;
end $prep2027$;


-- ---------------------------------------------------------------------
-- Vérification (une requête à la fois)
-- Attendu : 2026 = 70 joueurs, 2027 = 66 ; règlement 2027 publique ;
--           repechage = 17 avril 2027 ; saison_active = 2026
-- ---------------------------------------------------------------------
-- select saison, count(*) joueurs, count(*) filter (where photo_url <> '') photos from joueurs_liste where saison in ('2026','2027') group by saison order by saison;
-- select data->>'version' version, data->>'lastUpdate' maj, data->>'statut' statut from page_config where page = 'reglements';
-- select cle, valeur from saison_info where cle in ('repechage','saison_active');


-- ---------------------------------------------------------------------
-- Retour arrière (seulement si problème ; efface aussi les changements
-- faits depuis dans la liste 2027)
-- ---------------------------------------------------------------------
-- delete from joueurs_liste where saison = '2027';
-- update page_config p set data = b.data, updated_at = now() from backup_reglements_2027_01_01 b where p.page = 'reglements' and b.page = 'reglements';
-- update saison_info set valeur = '18 avril 2026 au Cerf Blanc' where cle = 'repechage';

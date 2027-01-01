-- =====================================================================
-- LBMA — BASCULE DU SITE SUR LA SAISON 2027
-- Préparé le 1er janvier 2027. À appliquer en un seul bloc, au moment choisi
-- par Sergio, et au plus tard avant le vrai repêchage du 17 avril 2027.
--
-- ORDRE DES FICHIERS
--   1. sql/preparation-2027-2027-01-01.sql : joueurs, règlement, date du repêchage
--   2. sql/calendrier-2027-2027-01-01.sql  : cédule 2027 (75 matchs + 17 de séries)
--   3. ce fichier                          : saison active = 2027
--   La version du site qui porte ce fichier doit être en ligne avant l'étape 3.
--
-- CE QUE ÇA FAIT
--   Change une seule ligne : saison_info, clé « saison_active », de 2026 à 2027.
--   Le site affiche alors 2027 partout. Les stats, les cartes et les équipes 2026
--   ne sont pas modifiées et restent dans les archives.
--   S'arrête sans rien changer si les joueurs ou la cédule 2027 manquent.
--
-- RETOUR ARRIÈRE
--   update saison_info set valeur = '2026' where cle = 'saison_active';
-- =====================================================================

do $saison2027$
declare n_joueurs int; n_reg int; n_ser int; n int;
begin
  select count(*) into n_joueurs from joueurs_liste   where saison = '2027';
  select count(*) into n_reg     from matchs_regulier where saison = 2027;
  select count(*) into n_ser     from matchs_series   where saison = 2027;
  if n_joueurs = 0 then
    raise exception 'STOP : aucun joueur 2027. Appliquer d''abord sql/preparation-2027-2027-01-01.sql.';
  end if;
  if n_reg <> 75 or n_ser <> 17 then
    raise exception 'STOP : cédule 2027 incomplète (% matchs sur 75, % de séries sur 17). Appliquer d''abord sql/calendrier-2027-2027-01-01.sql.', n_reg, n_ser;
  end if;

  update saison_info set valeur = '2027' where cle = 'saison_active';
  get diagnostics n = row_count;
  if n <> 1 then raise exception 'STOP : % ligne(s) saison_active au lieu de 1. Tout est annulé.', n; end if;

  raise notice 'OK : saison_active = 2027 (% joueurs, % matchs réguliers, % matchs de séries)', n_joueurs, n_reg, n_ser;
end $saison2027$;


-- ---------------------------------------------------------------------
-- VÉRIFICATION (lecture seule). Attendu : 2027
-- ---------------------------------------------------------------------
-- select valeur from saison_info where cle = 'saison_active';

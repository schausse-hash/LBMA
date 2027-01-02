-- =====================================================================
-- LBMA — AJOUT DE TROIS JOUEURS INACTIFS À LA LISTE 2027 (2 janvier 2027)
--
-- Pourquoi : « Envoi de masse » lit la liste de la saison active (2027).
-- Seuls les 66 joueurs actifs de 2026 y ont été copiés.
--
-- Ce que ça fait :
--   COPIE la fiche 2026 (cote, coordonnées, photo, numéro, position) de
--   GARCIA EDGAR, GARCIA MATHIEU et LONGTIN SYLVAIN dans la liste 2027,
--   avec actif = false. Attendu : 3 joueurs ajoutés.
--   Inactifs, ils restent hors du repêchage. Dans « Envoi de masse », ils
--   sont au bas de la liste, à cocher.
--
-- Les fiches 2026 ne sont PAS modifiées.
-- Peut être relancé sans danger : un joueur déjà présent en 2027 (même
-- ajouté à la main) est laissé tel quel, sans doublon.
-- Tout ou rien : si une vérification échoue, rien n'est modifié.
-- Retour arrière : à la fin du fichier.
-- =====================================================================

do $inactifs2027$
declare
  noms constant text[] := array['GARCIA EDGAR', 'GARCIA MATHIEU', 'LONGTIN SYLVAIN'];
  n_2026 int; n_copies int; n_2027 int;
begin
  select count(*) into n_2026 from joueurs_liste where saison = '2026' and nom = any(noms);
  if n_2026 <> 3 then
    raise exception 'STOP : % fiches trouvées en 2026 au lieu de 3. Rien n''a été modifié.', n_2026;
  end if;

  insert into joueurs_liste (saison, nom, cote, role, actif, telephone1, telephone2, telephone, courriel,
                             naissance, adresse, ville, code_postal, province,
                             photo_url, note_bio, numero_chandail, position)
  select '2027', j.nom, j.cote, j.role, false, j.telephone1, j.telephone2, j.telephone, j.courriel,
         j.naissance, j.adresse, j.ville, j.code_postal, j.province,
         j.photo_url, j.note_bio, j.numero_chandail, j.position
  from joueurs_liste j
  where j.saison = '2026' and j.nom = any(noms)
    and not exists (select 1 from joueurs_liste x where x.saison = '2027' and upper(trim(x.nom)) = j.nom)
  order by j.nom;
  get diagnostics n_copies = row_count;

  select count(*) into n_2027 from joueurs_liste where saison = '2027' and upper(trim(nom)) = any(noms);
  if n_2027 <> 3 then
    raise exception 'STOP : % fiches en 2027 au lieu de 3. Rien n''a été modifié.', n_2027;
  end if;

  raise notice 'OK : % joueurs ajoutés en 2027, % déjà présents', n_copies, 3 - n_copies;
end $inactifs2027$;


-- ---------------------------------------------------------------------
-- Vérification. Attendu : 3 lignes, actif = false, a_un_courriel = true
-- ---------------------------------------------------------------------
-- select id, nom, cote, actif, coalesce(courriel, '') <> '' as a_un_courriel from joueurs_liste where saison = '2027' and nom in ('GARCIA EDGAR','GARCIA MATHIEU','LONGTIN SYLVAIN') order by nom;


-- ---------------------------------------------------------------------
-- Retour arrière (efface 3 lignes de 2027 ; ne pas lancer si un de ces
-- joueurs a été réactivé depuis)
-- ---------------------------------------------------------------------
-- delete from joueurs_liste where saison = '2027' and actif is false and nom in ('GARCIA EDGAR','GARCIA MATHIEU','LONGTIN SYLVAIN');

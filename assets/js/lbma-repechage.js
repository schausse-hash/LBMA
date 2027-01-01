/* LBMA — quelle saison repêche-t-on, et est-ce un essai?
   Utilisé par la console de repêchage, le repêchage en direct et les pages publiques
   qui montrent des équipes.

   - Saison du repêchage : la plus récente qui a une liste de joueurs (joueurs_liste), même si
     la saison active n'a pas encore basculé. Ex. : 2027 dès que la liste 2027 existe.
   - Essai : tout repêchage fait avant le jour annoncé dans saison_info (clé « repechage »,
     ex. « 17 avril 2027 au Cerf Blanc »). Les équipes d'un essai ne sont jamais montrées au public.
     Le jour venu, le repêchage devient réel tout seul : rien à activer.

   Usage :
     var etat = await window.LBMA_REPECHAGE;
     etat.saison, etat.active, etat.quand   // « 2027 », « 2026 », « 17 avril 2027 au Cerf Blanc »
     etat.essai()                           // true avant le jour du repêchage
     etat.cachee('2027')                    // true : ne pas montrer les équipes de cette saison au public */
(function () {
  'use strict';
  var SB = 'https://xgyskiatppgaeaamjhxr.supabase.co/rest/v1/';
  var K = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InhneXNraWF0cHBnYWVhYW1qaHhyIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzA0OTgxNTQsImV4cCI6MjA4NjA3NDE1NH0.67KCcUWlJij-scDoCUvZpkiCle5-mHVmy-inRk96Tac';
  var MOIS = ['janvier', 'février', 'mars', 'avril', 'mai', 'juin', 'juillet', 'août', 'septembre', 'octobre', 'novembre', 'décembre'];

  function lire(chemin) {
    return fetch(SB + chemin, { headers: { apikey: K, Authorization: 'Bearer ' + K } })
      .then(function (r) { return r.ok ? r.json() : []; })
      .then(function (d) { return Array.isArray(d) ? d : []; })
      .catch(function () { return []; });
  }
  function deux(n) { return String(n).padStart(2, '0'); }
  function aujourdhui() {
    var d = new Date();
    return d.getFullYear() + '-' + deux(d.getMonth() + 1) + '-' + deux(d.getDate());
  }
  // « 17 avril 2027 au Cerf Blanc » → « 2027-04-17 » (null si la date n'est pas lisible)
  function jourDe(texte) {
    var m = String(texte || '').toLowerCase().match(/(\d{1,2})(?:er)?\s+([a-zéû]+)\s+(\d{4})/);
    var i = m ? MOIS.indexOf(m[2]) : -1;
    return i < 0 ? null : m[3] + '-' + deux(i + 1) + '-' + deux(m[1]);
  }

  window.LBMA_REPECHAGE = lire('saison_info?select=cle,valeur').then(function (rows) {
    var info = {};
    rows.forEach(function (r) { info[r.cle] = String(r.valeur || '').trim(); });
    var active = /^\d{4}$/.test(info.saison_active || '') ? info.saison_active : String(window.LBMA_SAISON || '');
    return lire('joueurs_liste?select=saison&saison=gte.' + active + '&order=saison.desc&limit=1').then(function (j) {
      var saison = j[0] && /^\d{4}$/.test(String(j[0].saison)) ? String(j[0].saison) : active;
      var jour = jourDe(info.repechage);
      function avantLeJour(s) {
        // Date illisible ou d'une autre année : une saison pas encore active est un essai
        return jour && jour.slice(0, 4) === s ? aujourdhui() < jour : s > active;
      }
      return {
        active: active,
        saison: saison,
        quand: info.repechage || '',
        essai: function () { return avantLeJour(saison); },
        cachee: function (s) { s = String(s); return s > active || avantLeJour(s); }
      };
    });
  });
})();

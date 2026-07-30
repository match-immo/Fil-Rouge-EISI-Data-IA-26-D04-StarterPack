# 📋 Note de cadrage — Refonte du SI « Chasse immobilière » (match-immo)

> Projet fil rouge EISI Data-IA — session 26-D04 · Titre RNCP40573 (niveau 7), option **BC05**.
> Document de lancement officiel du projet · Bloc **BC02**.
> **Date de rédaction :** 29/07/2026 · **Date de référence métier :** 25/07/2026 · **Statut :** proposé (à valider par le formateur-commanditaire).

---

## 1. Contexte

L'entreprise (fictive) est une société de chasse immobilière : elle trouve des biens à acquérir pour le compte de particuliers, via des chasseurs liés au client par un **mandat de recherche** de 6 mois. Malgré une activité rentable, son SI est artisanal : une base héritée de **3 tables seulement** (`secteurs`, `utilisateurs`, `mandats`), conçue sans compétence technique, qui ne permet plus ni de gérer correctement le métier, ni d'absorber la croissance annoncée (rachats, international, milliers de mandats/semaine), ni d'y adjoindre l'IA prévue (chasseurs-IA, matching bien/demande). Le développeur historique du backend est en arrêt longue durée et aucun code source n'est exploitable : **le backend est à reprendre de zéro**.

## 2. Objectifs

- Auditer l'existant et qualifier ses anomalies (structure, données, règles métier).
- Concevoir un **modèle de données cible** normalisé (OLTP) couvrant tout le métier réel : clients/chasseurs séparés, mandats datés avec fin à +6 mois, demandes à critères structurés et historisées, biens, commentaires, barèmes de commission par tranches, paiements, performance chasseur.
- Prévoir la **montée en charge** : séparation OLTP/OLAP, dimensionnement 3V, PCA/PRA, plan de migration.
- Poser les fondations du **parcours futur avec IA** : nouveau backend/API, conception d'un modèle de matching (features), schéma du programme d'IA.
- Produire les **4 notes transverses** obligatoires : RGPD, éco-conception, accessibilité PSH, souveraineté/sécurité IA.
- Rendre chaque choix **traçable et défendable** individuellement à l'oral.

## 3. Périmètre

**Dans le périmètre :**
- Le **nouveau backend** et son SI (base transactionnelle + base analytique).
- La **documentation** complète du projet (audit, modélisation, architecture, notes transverses).
- La **conception** (pas l'entraînement) du volet IA et de son alimentation en données.

**Hors périmètre :**
- Le **site web** prospect et l'**application métier** existants — ils seront simplement **adaptés** par leurs développeurs à partir de notre documentation.
- L'**entraînement** effectif d'un modèle d'IA (seule la conception de la base et des features est exigée).
- Les blocs BC04 (cybersécurité) et BC06 (DevOps), non couverts par l'option retenue.

## 4. Livrables attendus

| Phase | Livrables clés |
| --- | --- |
| 1 · Audit (BC01) | Cartographie du SI hérité, registre d'anomalies/risques, SWOT, analyse (1-2 p.) |
| 2 · Modèle actuel (BC01/02/05) | MCD/MLD cible, `migration.sql`, CDC technique, étude d'opportunité, note stratégique |
| 3 · Croissance (BC01/02/05) | Dossier d'architecture + matrice de décision, schéma OLAP + alimentation, note 3V, PCA/PRA, plan de migration |
| 4 · IA (BC03/05) | Dossier de conception applicative + maquettes, plan de tests, schéma du programme d'IA, conception matching + features |
| Transverse | Registre RGPD, note éco-conception, note accessibilité PSH, note souveraineté/sécurité IA |
| Pilotage | RACI, journal de décisions (ADR), planning/Gantt, note de cadrage |

## 5. Parties prenantes

| Partie prenante | Rôle dans le projet |
| --- | --- |
| dev1 (badr) | Équipier — pilote Phase 1 (audit) + coordination Git/dépôt (voir RACI) |
| dev2 | Équipier — pilote Phase 2 (modélisation cible) |
| dev3 | Équipier — pilote Phase 3 (croissance / OLAP / archi) |
| dev4 | Équipier — pilote Phase 4 (backend/API + IA) |
| Formateur | Commanditaire + expert consultable (joue le client) |
| Jury (2 pros + 1 certificateur) | Destinataire final, soutenance individuelle |

> Répartition détaillée : voir `RACI.md`. La production est répartie, mais **chacun doit maîtriser l'intégralité** du projet (soutenance individuelle).

## 6. Planning et jalons

Voir `PLANNING-REPARTITION.md` (planning en semaines relatives S1→S8, ajustable aux vraies dates).

| Jalon | Cible | Livrable associé |
| --- | --- | --- |
| J1 — Socle métho prêt | fin S1 | RACI, cadrage, dépôt organisé, journal ouvert |
| J2 — Audit livré | fin S2 | Dossier d'audit + SWOT |
| J3 — Modèle cible validé | fin S4 | MCD/MLD + migration.sql + CDC |
| J4 — Architecture croissance | fin S6 | Dossier archi + OLAP + PCA/PRA |
| J5 — Conception IA + backend | fin S7 | Conception applicative + matching + tests |
| J6 — Soutenances prêtes | fin S8 | Supports individuels + répétitions |

## 7. Ressources

- **Humaines :** 4 équipiers (dev1→dev4) + formateur en appui.
- **Techniques :** environnement Docker (MariaDB port 3306, PostgreSQL port 5433/base `DB_Cours`), fixtures fournies (`MySQL.sql`, `PgSQL.sql`), dépôt Git d'organisation `match-immo`, outils de modélisation (Mermaid, dbdiagram, Looping/Merise), suite bureautique.
- **Documentaires :** dossier `documents utiles/` (fiches + modèles), `TRACABILITE-COMPETENCES.md`, `GRILLE-EVALUATION.md`.

## 8. Risques identifiés

| Risque | Impact | Parade |
| --- | --- | --- |
| MCD cible bancal → tout le reste s'effondre | Élevé | Revue de groupe obligatoire avant validation J3 ; ADR par choix de modélisation |
| Sur-production (dossiers fleuves) | Moyen | Se caler sur les formats-cibles de la grille |
| Membre incapable de défendre la partie d'un autre | Élevé (non-validation individuelle) | Points de synchro hebdo où chacun explique sa partie |
| Décisions non tracées à re-débattre | Moyen | Journal ADR rempli à chaud |
| Incohérence métier cachée non trouvée | Moyen | Requêtes de contrôle systématiques en Phase 1 |
| Dérive de périmètre (refaire le site/appli) | Moyen | Hors-périmètre rappelé dans le cadrage |

## 9. Critères de réussite

- Les 4 phases produisent leurs livrables aux formats-cibles de la grille.
- Chaque choix structurant a son ADR (journal de décisions renseigné).
- Les 4 notes transverses sont présentes.
- Chaque équipier sait présenter et défendre **l'ensemble** du projet à l'oral.
- L'incohérence métier cachée dans les fixtures est identifiée et documentée.

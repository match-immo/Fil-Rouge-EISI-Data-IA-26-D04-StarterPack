# 📓 Journal de décisions (ADR) — Projet « Chasse immobilière »

> Une fiche courte par choix structurant : quoi, pourquoi, alternatives écartées. Rempli **à chaud**. On n'efface jamais un ADR ; s'il est remplacé, on le marque « remplacé par ADR-XXX ». Bloc **BC02**.
> **Index :** ADR-001 (organisation dépôt) · ADR-002 (SGBD cible) · ADR-003 (séparation OLTP/OLAP) · … à compléter.

---

### ADR-001 : Organisation du dépôt et conventions Git

* **Date :** 29/07/2026 · **Statut :** accepté · **Décideurs :** le groupe (voir RACI, A = dev1)

**Contexte** — 4 équipiers travaillent en parallèle sur des livrables mêlant docs et SQL. Sans conventions, on risque conflits, historique illisible et livrables introuvables au moment de la soutenance.

**Options envisagées**
1. Tout sur `main`, commits libres — simple, mais chaos et écrasements.
2. **Une branche par phase/livrable + Pull Request avec relecture croisée** — un peu plus lourd, mais historique propre et compréhension partagée.
3. Un dépôt par personne — isole trop, casse la vision commune.

**Décision** — Option 2 : branches nommées `phaseN/livrable`, PR obligatoire relue par au moins un autre équipier avant merge sur `main`. Structure de dossiers par phase (voir `03-CONVENTIONS-DEPOT.md`).

**Justification** — La relecture croisée sert directement l'objectif « chacun doit pouvoir défendre tout le projet ». L'historique de PR devient une trace pour le Dossier Professionnel.

**Conséquences** — Léger surcoût de process (PR) ; nécessite une discipline de nommage et des commits explicites.

---

### ADR-002 : SGBD cible pour la base transactionnelle *(proposé — à trancher en Phase 2)*

* **Date :** 30/07/2026 · **Statut :** accepté · **Décideurs :** dev2 (A) + groupe

**Contexte** — Les fixtures sont fournies pour MariaDB **et** PostgreSQL. Il faut choisir le SGBD de la base cible OLTP, en anticipant l'analytique et l'IA (Phase 3-4).

**Options envisagées**
1. **PostgreSQL** — types riches (JSONB, ranges pour les tranches de barème et la période de 6 mois), contraintes avancées (EXCLUDE, colonnes générées), partitionnement déclaratif, extensions analytiques/vecteurs (pgvector) utiles pour l'IA.
2. **MariaDB/MySQL** — familier, largement déployé, mais typage et fonctionnalités analytiques plus limités.

**Décision** — **PostgreSQL 15+** (matrice de décision : voir `06-DOSSIER-ARCHITECTURE.md`, score pondéré 45 vs 31).

**Justification** — Porte nativement les besoins durables du projet : critères structurés + JSONB, `date_fin` en colonne générée, anti-chevauchement des barèmes, partitionnement des grosses tables, réplicas de lecture, et pgvector pour le matching IA. MariaDB obligerait à réimplémenter en applicatif ce que PostgreSQL garantit en base.

**Conséquences** — Fixe la syntaxe de `migration.sql` et l'écosystème (pg_partman, Patroni, pgBackRest, Citus, pgvector). L'équipe doit monter en compétence PostgreSQL.

---

### ADR-003 : Séparer OLTP et OLAP *(proposé — Phase 3)*

* **Date :** __/__/2026 · **Statut :** proposé · **Décideurs :** dev3 (A) + groupe

**Contexte** — Projections : milliers de mandats/semaine + besoin de pilotage. Faire l'analytique sur la base de production la ralentirait.

**Options envisagées**
1. Base unique — simple, non scalable.
2. **OLTP + OLAP séparés (schéma en étoile)** — plus de travail, performances préservées.
3. Microservices — puissant mais prématuré.

**Décision** — _(à acter en Phase 3, voir matrice de décision)_

**Justification** — _(à remplir)_

**Conséquences** — Nécessite un processus d'alimentation OLTP→OLAP et une politique de fréquence de rafraîchissement (lien éco-conception).

---

### ADR-004 : Supertype PERSONNE + spécialisations CLIENT / CHASSEUR

* **Date :** 30/07/2026 · **Statut :** accepté · **Décideurs :** dev2 (A) + groupe

**Contexte** — Le schéma hérité mélange clients et chasseurs dans `utilisateurs` (colonnes NULL par conception). Il faut « scinder » sans réintroduire de NULL, et gérer l'auteur d'un commentaire (client OU chasseur).

**Options envisagées**
1. CLIENT et CHASSEUR **totalement indépendants** — simple, mais l'auteur d'un commentaire devient une FK polymorphe (client_id/chasseur_id nullable).
2. **Supertype PERSONNE** (identité commune) + spécialisations CLIENT / CHASSEUR — une jointure de plus, mais aucun NULL structurel et auteur de commentaire = une PERSONNE.

**Décision** — Option 2.

**Justification** — Satisfait « scinder utilisateurs » ET résout proprement l'authorship des commentaires ; supprime les colonnes NULL par conception. Rend l'incohérence « chasseur client de lui-même » impossible (MANDAT.id_client → CLIENT uniquement).

**Conséquences** — Une jointure PERSONNE↔CLIENT/CHASSEUR pour lire l'identité ; PK de CLIENT/CHASSEUR = FK vers PERSONNE (héritage par clé partagée).

---

### ADR-005 : Critères de recherche structurés (colonnes + pivots) plutôt que texte libre / JSON

* **Date :** 30/07/2026 · **Statut :** accepté · **Décideurs :** dev2 (A) + groupe

**Contexte** — L'existant noie les critères dans `description_recherche TEXT`, infiltrable et inexploitable pour l'IA.

**Options envisagées**
1. **Colonnes typées** (budget, surface, pièces, DPE…) + tables pivot pour les multivalués (secteurs, caractéristiques) — filtrable et indexable.
2. Champ **JSON** — souple mais difficile à contraindre/indexer finement.

**Décision** — Option 1 (JSON possible en complément pour critères libres rares).

**Justification** — Le matching bien/demande (Phase 4) a besoin de critères filtrables et indexés ; les tables pivot gèrent proprement les critères multivalués et leur niveau d'exigence.

**Conséquences** — Plus de tables, mais requêtes et features IA nettement plus propres. Impose de faire évoluer les critères via l'historisation (DEMANDE_VERSION).

---

> ➕ **Prochains ADR probables :** gestion des critères de recherche (colonnes structurées vs JSON), historisation des versions de demande, modélisation des barèmes par tranches, stratégie de sauvegarde multi-fréquences, périmètre d'accès de l'IA (lecture seule + anonymisation).

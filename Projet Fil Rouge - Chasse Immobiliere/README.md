# 🏠 Projet Fil Rouge — Service de chasse immobilière (match-immo)

Refonte complète du SI d'une société de chasse immobilière (projet fictif).
Titre **RNCP40573** (niveau 7), option **BC05 — Big Data & IA**, blocs communs BC01/BC02/BC03.
Projet de groupe (dev1 = badr, dev2, dev3, dev4) · **soutenance individuelle**.

> 📅 Date de référence métier : **25 juillet 2026**.
> Dépôt de départ (starter pack) : https://github.com/badr-tirari/Fil-Rouge-EISI-Data-IA-26-D04-StarterPack

---

## 📁 Organisation du dossier

```
Projet Fil Rouge - Chasse Immobiliere/
├── README.md                 ← ce fichier : index + suivi d'avancement
├── 00-pilotage/              ← cadrage, RACI, journal de décisions, planning, conventions
├── 01-audit/                 ← Phase 1 · audit de l'existant (à produire)
├── 02-modele-cible/          ← Phase 2 · MCD/MLD + migration.sql (fait)
├── 03-croissance/            ← Phase 3 · architecture scalable (fait) + OLAP/ETL (à compléter)
├── 04-backend-ia/            ← Phase 4 · backend, API, matching IA (à produire)
├── notes-transverses/        ← RGPD, éco-conception, accessibilité, souveraineté IA (à produire)
├── soutenance/               ← supports individuels (à produire)
└── ressources/               ← glossaire, schémas sources, captures, exports
```

---

## ✅ Suivi d'avancement

| Livrable | Emplacement | État |
| --- | --- | --- |
| Note de cadrage | `00-pilotage/note-de-cadrage.md` | ✅ fait |
| RACI | `00-pilotage/raci.md` | ✅ fait |
| Journal de décisions (ADR-001→005) | `00-pilotage/journal-de-decisions.md` | ✅ en cours (continu) |
| Conventions dépôt Git | `00-pilotage/conventions-depot.md` | ✅ fait |
| Planning + répartition | `00-pilotage/planning-repartition.md` | ✅ fait |
| Dossier d'audit de l'existant | `01-audit/` | ⬜ à produire |
| MCD cible | `02-modele-cible/mcd-cible.md` (+ `.mermaid`) | ✅ fait |
| Schéma physique `migration.sql` (PostgreSQL) | `02-modele-cible/migration.sql` | ✅ fait (validé syntaxiquement) |
| Dossier d'architecture (3V, OLTP/OLAP, scaling) | `03-croissance/dossier-architecture.md` | ✅ fait |
| DDL entrepôt OLAP + ETL | `03-croissance/` | ⬜ à compléter |
| Script de reprise des données héritées | `03-croissance/` | ⬜ à produire |
| Conception applicative + maquettes | `04-backend-ia/` | ⬜ à produire |
| Plan de tests | `04-backend-ia/` | ⬜ à produire |
| Conception matching + features + schéma IA | `04-backend-ia/` | ⬜ à produire |
| Registre RGPD | `notes-transverses/` | ⬜ à produire |
| Note éco-conception | `notes-transverses/` | ⬜ à produire |
| Note accessibilité PSH | `notes-transverses/` | ⬜ à produire |
| Note souveraineté / sécurité IA | `notes-transverses/` | ⬜ à produire |

---

## 🔑 Décisions structurantes déjà actées (voir journal)

- **ADR-001** — dépôt Git : une branche par livrable + PR relue.
- **ADR-002** — SGBD cible : **PostgreSQL 15+** (matrice de décision dans le dossier d'architecture).
- **ADR-004** — supertype **PERSONNE** → CLIENT / CHASSEUR (fini les colonnes NULL, l'incohérence du mandat #13 devient impossible).
- **ADR-005** — critères de recherche **structurés** (colonnes + tables pivot) plutôt que texte libre.

## ▶️ Prochaines étapes

1. Dossier d'audit de l'existant (Phase 1) + SWOT.
2. DDL de l'entrepôt OLAP + script d'alimentation (ETL).
3. Script de reprise des données héritées (`Fil_Rouge_Depart` → `match_immo`, cas du mandat #13).
4. Les 4 notes transverses.

> Rappel : chaque équipier doit pouvoir défendre **l'intégralité** du projet à l'oral.

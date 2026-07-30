# 👥 RACI — Projet fil rouge « Chasse immobilière »

> Qui **Réalise (R)** / a l'**Autorité (A, un seul)** / est **Consulté (C)** / est **Informé (I)** sur chaque livrable. Bloc **BC02**.
> Équipe : **dev1 (badr)**, **dev2**, **dev3**, **dev4**. Parties prenantes externes : **Formateur** (commanditaire/expert), **Jury**.
> Principe : chaque équipier **pilote** une phase (A), mais tout le monde **réalise** en support pour partager la compréhension (soutenance individuelle).

## Matrice

| Livrable / Tâche | dev1 | dev2 | dev3 | dev4 | Formateur | Jury |
| --- | :---: | :---: | :---: | :---: | :---: | :---: |
| **Pilotage** | | | | | | |
| Note de cadrage | **A/R** | C | C | C | C | I |
| RACI + organisation du dépôt Git | **A/R** | C | C | C | I | — |
| Journal de décisions (ADR) — tenue continue | **A** | R | R | R | I | I |
| Planning / Gantt + suivi des jalons | **A/R** | C | C | C | C | I |
| **Phase 1 — Audit (BC01)** | | | | | | |
| Import fixtures + requêtes de contrôle | **R/A** | R | C | C | I | — |
| Cartographie du SI hérité | **R/A** | C | R | C | C | I |
| Registre d'anomalies + incohérence métier | **R/A** | R | C | C | C | I |
| SWOT de l'existant | **A** | R | C | C | C | I |
| **Phase 2 — Modèle cible (BC01/02/05)** | | | | | | |
| MCD / MLD cible | R | **A/R** | C | C | C | I |
| `migration.sql` (rejouable, transactionnel) | R | **A/R** | C | C | I | — |
| Cahier des charges technique (RGPD+PSH) | C | **A/R** | C | R | C | I |
| Étude d'opportunité + note stratégique | C | **A** | R | C | C | I |
| **Phase 3 — Croissance (BC01/02/05)** | | | | | | |
| Dimensionnement 3V | C | C | **A/R** | R | I | I |
| Dossier d'architecture + matrice de décision | C | R | **A/R** | C | C | I |
| Schéma OLAP + alimentation (ETL) | R | C | **A/R** | C | C | I |
| PCA / PRA + plan de migration | C | C | **A/R** | R | C | I |
| **Phase 4 — Backend + IA (BC03/05)** | | | | | | |
| Conception applicative + maquettes | C | C | C | **A/R** | C | I |
| Plan de tests (unitaires + fonctionnels) | R | C | C | **A/R** | I | — |
| Schéma du programme d'IA | C | C | R | **A/R** | C | I |
| Conception matching + features | C | R | C | **A/R** | C | I |
| **Notes transverses** | | | | | | |
| Registre RGPD | C | **A/R** | C | R | C | I |
| Note éco-conception (sauvegardes) | R | C | **A/R** | C | C | I |
| Note accessibilité PSH | **A/R** | C | C | R | C | I |
| Note souveraineté / sécurité IA | C | C | R | **A/R** | C | I |
| **Soutenance (chacun la sienne)** | **R/A** | **R/A** | **R/A** | **R/A** | C | I |

> Lecture d'une ligne (ex. « MCD cible ») : **dev2 assume** (A) et valide, **dev1 réalise** en binôme (R), dev3/dev4 sont **consultés** (C), le formateur aussi, le jury sera **informé** via le livrable.
> Chaque équipier est **R/A de sa propre** préparation de soutenance : personne n'assume l'oral d'un autre.

## Vérifications

- Exactement **un A** par ligne ✔
- Au moins **un R** par ligne ✔
- Aucun équipier n'est « A partout » (goulot) ni « I partout » (inutile) ✔

## Conclusion *(à remplir en fin de projet)*

_(Quelques lignes : la répartition a-t-elle évité les frictions ? Qu'ajusteriez-vous ? À savoir défendre à l'oral — le jury peut demander « qui a fait quoi ».)_

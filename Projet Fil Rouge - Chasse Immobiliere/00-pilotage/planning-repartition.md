# 📅 Planning & répartition — Projet « Chasse immobilière »

> Planning en **semaines relatives (S1→S8)** — à mapper sur vos vraies dates dès que l'échéance est connue. Si le projet est plus court, on compresse S3-S6 ; s'il est plus long, on étale. Bloc **BC02**.
> Équipe : **dev1 (badr)**, **dev2**, **dev3**, **dev4**. Chacun **pilote** une phase mais tous contribuent (soutenance individuelle → compréhension partagée).

## Pilotes par phase

| Phase | Pilote (A) | Renforts (R) |
| --- | --- | --- |
| Socle métho + audit (P0-P1) | **dev1** | tous |
| Modèle cible OLTP (P2) | **dev2** | dev1 |
| Croissance / OLAP / archi (P3) | **dev3** | dev4 |
| Backend / API / IA (P4) | **dev4** | dev2, dev3 |

> Les **4 notes transverses** et le **journal de décisions** sont transverses : réparties (voir RACI) et alimentées en continu par tous.

## Vue Gantt (semaines relatives)

```mermaid
gantt
    dateFormat  X
    axisFormat  S%s
    title Planning fil rouge (semaines relatives)

    section Pilotage (continu)
    Socle métho (cadrage, RACI, dépôt)   :done, p0, 0, 1
    Journal de décisions (continu)        :active, adr, 0, 8
    Suivi jalons + synchro hebdo          :active, suivi, 0, 8

    section P1 Audit (BC01)
    Import fixtures + requêtes contrôle   :a1, 1, 1
    Cartographie + registre anomalies     :a2, 1, 1
    SWOT + dossier d'audit                :a3, 2, 1

    section P2 Modèle cible (BC01/02/05)
    MCD / MLD cible                        :b1, 2, 2
    migration.sql                          :b2, 3, 1
    CDC technique + étude opportunité      :b3, 3, 2

    section P3 Croissance (BC01/02/05)
    Dimensionnement 3V                     :c1, 4, 1
    Archi + matrice décision               :c2, 4, 2
    OLAP + alimentation                    :c3, 5, 1
    PCA/PRA + plan migration               :c4, 6, 1

    section P4 Backend + IA (BC03/05)
    Conception applicative + maquettes     :d1, 5, 2
    Plan de tests                          :d2, 6, 1
    Programme IA + matching/features       :d3, 6, 2

    section Notes transverses
    RGPD / éco / PSH / souveraineté        :e1, 3, 4

    section Soutenance
    Supports individuels + répétitions     :f1, 7, 2
```

## Jalons

| Jalon | Cible | Contenu | Validation |
| --- | --- | --- | --- |
| **J1** | fin S1 | Socle métho prêt (cadrage, RACI, dépôt, journal ouvert) | Groupe + formateur |
| **J2** | fin S2 | Dossier d'audit + SWOT | Groupe |
| **J3** | fin S4 | MCD/MLD validé + migration.sql + CDC | **Revue de groupe obligatoire** |
| **J4** | fin S6 | Dossier archi + OLAP + PCA/PRA + 3V | Groupe |
| **J5** | fin S7 | Conception applicative + matching + tests | Groupe |
| **J6** | fin S8 | Supports de soutenance + répétitions croisées | Chacun devant les autres |

## Répartition détaillée par équipier

**dev1 (badr) — Coordination + Audit**
S1 : met en place dépôt/conventions, RACI, cadrage, journal. S1-S2 : pilote l'audit (import fixtures, requêtes de contrôle, cartographie, registre d'anomalies, chasse à l'incohérence métier). Ensuite : renfort MCD (P2), note accessibilité PSH, garant du journal de décisions.

**dev2 — Modélisation cible**
S2-S4 : pilote le MCD/MLD cible (clients/chasseurs, mandats +6 mois, demandes structurées & historisées, biens, barèmes par tranches, paiements), écrit `migration.sql`, rédige le CDC technique. Ensuite : registre RGPD, renfort features IA (P4).

**dev3 — Croissance & analytique**
S4-S6 : pilote le dimensionnement 3V, le dossier d'architecture + matrice de décision, le schéma OLAP + alimentation, PCA/PRA + plan de migration. Ensuite : note éco-conception, renfort programme IA.

**dev4 — Backend & IA**
S5-S7 : pilote la conception applicative + maquettes, les patterns, le plan de tests, le schéma du programme d'IA, la conception matching + features. Ensuite : note souveraineté/sécurité IA, renfort CDC technique.

## Règles de fonctionnement

- **Synchro hebdo** : chacun présente sa production aux 3 autres (clé de la soutenance individuelle).
- **Rien ne se merge sur `main`** sans relecture d'un autre équipier.
- **Chaque choix structurant → un ADR** dans le journal, à chaud.
- On **calibre sur les formats-cibles** de la grille : court et juste > dossier fleuve.

> ⏱️ **Dès que l'échéance réelle est connue**, on remplace S1→S8 par des dates et on ajuste les durées. Prévenez-moi et je recale le Gantt.

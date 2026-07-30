# 🏗️ Dossier d'architecture — SI « Chasse immobilière » à l'échelle

> Comment la structure encaisse les ambitions : rachats, international, **milliers de mandats/semaine**, **centaines à milliers de biens par recherche**, et ouverture à l'IA. Phase 3 · Blocs **BC01 / BC05**.
> Base : le MCD/MLD cible (`05-MCD-CIBLE.md`) et le schéma physique (`migration.sql`, PostgreSQL).

---

## 1. Choix du SGBD — matrice de décision (ADR-002)

| Critère (pondération) | PostgreSQL | MariaDB/MySQL |
| --- | :---: | :---: |
| Types riches (JSONB, ranges, géo) — critères & barèmes (×3) | ★★★ | ★★ |
| Contraintes avancées (EXCLUDE anti-chevauchement, generated cols) (×2) | ★★★ | ★ |
| Partitionnement déclaratif natif (×3) | ★★★ | ★★ |
| Réplication / réplicas de lecture (×2) | ★★★ | ★★★ |
| Écosystème analytique & IA (pgvector, FDW, Citus) (×3) | ★★★ | ★ |
| Sharding horizontal (×2) | ★★ (Citus) | ★★ |
| Familiarité équipe / stack de cours (×1) | ★★ | ★★★ |
| **Score pondéré** | **≈ 45** | **≈ 31** |

**Décision : PostgreSQL 15+.** Il porte nativement ce dont le projet a besoin pour durer : critères structurés + JSONB de complément, `date_fin` en colonne générée, anti-chevauchement des barèmes, partitionnement des grosses tables, réplicas de lecture pour le site, et **pgvector** pour le matching IA (Phase 4). MariaDB resterait viable mais nous ferait réimplémenter en applicatif ce que PostgreSQL garantit en base.

---

## 2. Dimensionnement — les 3V

**Volume.** À maturité (national + international), hypothèse ≈ **5 000 mandats/semaine** → ~260 000 mandats/an, ~4 versions de demande chacun. La table qui explose est **`presentation`** : si une recherche brasse ~500 biens retenus, on atteint **~130 M présentations/an**. Le référentiel **`bien`** se compte en **millions** de lignes actives (annonces multi-sources, renouvelées en continu).

**Vélocité.** Ingestion d'annonces **plusieurs fois par jour** dans les zones tendues, sélections quotidiennes poussées aux clients → pics d'écriture soutenus sur `bien` et `presentation`, et besoin de **purge/archivage** réguliers.

**Variété.** Structuré (critères, montants), semi-structuré (**JSONB** pour critères libres rares), texte (avis chasseur), **binaire** (audio/vidéo des avis → **stockage objet type S3**, seule l'URL en base), **géospatial** (secteurs, futur PostGIS), et **vecteurs** (embeddings bien/demande pour le matching, pgvector).

---

## 3. Séparer le transactionnel (OLTP) de l'analytique (OLAP)

Faire tourner le pilotage (performance chasseurs, taux de conversion, délais) sur la base de production la ralentirait. On sépare :

- **OLTP** (`match_immo`, normalisé) : le métier au quotidien, écritures fréquentes, requêtes courtes et indexées.
- **OLAP** (entrepôt en **schéma étoile**) : requêtes d'agrégation pour le décisionnel, rafraîchi par ETL.

### Schéma étoile (OLAP)

```mermaid
erDiagram
    DIM_TEMPS      ||--o{ FACT_VENTE : ""
    DIM_CHASSEUR   ||--o{ FACT_VENTE : ""
    DIM_CLIENT     ||--o{ FACT_VENTE : ""
    DIM_SECTEUR    ||--o{ FACT_VENTE : ""
    DIM_TYPE_BIEN  ||--o{ FACT_VENTE : ""
    DIM_TEMPS      ||--o{ FACT_ACTIVITE_MANDAT : ""
    DIM_CHASSEUR   ||--o{ FACT_ACTIVITE_MANDAT : ""
    DIM_SECTEUR    ||--o{ FACT_ACTIVITE_MANDAT : ""

    FACT_VENTE {
        bigint sk_vente PK
        int    fk_temps FK
        int    fk_chasseur FK
        int    fk_client FK
        int    fk_secteur FK
        int    fk_type_bien FK
        numeric montant_vente
        numeric honoraires_total
        numeric remuneration_chasseur
        numeric delai_signature_semaines
        int    nb_visites_avant_achat
        int    nb_biens_presentes
    }
    FACT_ACTIVITE_MANDAT {
        bigint sk_mandat PK
        int    fk_temps FK
        int    fk_chasseur FK
        int    fk_secteur FK
        int    duree_jours
        int    nb_versions
        int    nb_presentations
        int    nb_visites
        bool   abouti
        bool   renouvele
    }
    DIM_CHASSEUR {
        int    sk_chasseur PK
        bigint id_chasseur_src
        string nom_complet
        int    anciennete_mois
        date   valide_de
        date   valide_a
        bool   courant
    }
```

- **`FACT_VENTE`** (grain = un acte authentique) : le cœur du chiffre d'affaires et de la performance.
- **`FACT_ACTIVITE_MANDAT`** (grain = un mandat clos) : mesure l'efficacité (durée, nb de présentations/visites, aboutissement, renouvellement).
- **`DIM_CHASSEUR`** en **SCD type 2** (historise ancienneté et barème : `valide_de/valide_a/courant`) pour analyser la performance « telle qu'elle était » à la date de la vente.

---

## 4. Stratégie de montée en charge (OLTP)

**Indexation.** Index déjà posés sur les FK et les patterns fréquents (voir `migration.sql`). À compléter par `EXPLAIN (ANALYZE, BUFFERS)` avant/après (livrable « note d'indexation ») ; index partiels (ex. mandats non clos), et **BRIN** sur `bien.date_detection` (données append-only, index très léger).

**Partitionnement déclaratif** des tables volumineuses, par plage de dates (mensuelle) — accélère les requêtes récentes et rend la purge instantanée (`DROP PARTITION`) :

```sql
-- Exemple : partitionner les présentations par mois
CREATE TABLE presentation (
    ...same columns...,
    date_presentation DATE NOT NULL
) PARTITION BY RANGE (date_presentation);

CREATE TABLE presentation_2026_08 PARTITION OF presentation
    FOR VALUES FROM ('2026-08-01') TO ('2026-09-01');
-- création des partitions automatisée (pg_partman) ; idem pour `bien`.
```

**Réplication.** *Streaming replication* : 1 primaire (écritures) + N **réplicas de lecture** pour absorber le trafic du site et des tableaux de bord. Bascule automatique (Patroni) pour la haute disponibilité.

**Sharding (international).** Quand un seul cluster ne suffit plus, partition **horizontale par géographie** (pays/grande région) via **Citus** ou routage applicatif sur `secteur`. Aligne naturellement la donnée sur la souveraineté (données FR en France, etc. — lien note souveraineté).

**Ordre d'activation (ne pas tout faire d'emblée).** Index → réplicas de lecture → partitionnement → sharding. On n'ajoute chaque étage que lorsqu'une métrique le justifie (coût vs bénéfice tracé en ADR).

---

## 5. Alimentation OLTP → OLAP (ETL)

1. **Extraction incrémentale** : on ne relit que le nouveau/modifié via `date_modification` (et, à terme, CDC logique par slot de réplication).
2. **Staging** : chargement brut dans un schéma tampon, contrôles **qualité** (complétude, cohérence des montants, dédoublonnage des biens) et **pseudonymisation** des données personnelles avant l'entrepôt (lien RGPD/souveraineté).
3. **Transformation** : calcul des mesures (délai en semaines, nb visites avant achat), résolution des dimensions, gestion **SCD2** de `DIM_CHASSEUR`.
4. **Chargement** : insertion dans les faits/dimensions.
5. **Fréquence** : batch **nocturne J+1** pour le décisionnel (suffisant, et sobre — lien éco-conception). Aucun outil imposé : un jeu de scripts SQL/Python ordonnancés fait l'affaire.

---

## 6. Continuité, reprise, sauvegardes (PCA/PRA)

- **PCA** (continuité) : réplicas + bascule automatique → pas d'interruption si le primaire tombe.
- **PRA** (reprise) : **PITR** (*Point-In-Time Recovery*) via archivage WAL + sauvegardes de base (pgBackRest). Objectifs à acter : **RPO** (perte max acceptable) et **RTO** (délai de remise en service).
- **Sauvegardes multi-fréquences** (cas d'école imposé) — à arbitrer sous l'angle empreinte (note éco-conception) :

| Fréquence | Type | Rétention proposée | Justification |
| --- | --- | --- | --- |
| Minute | WAL (PITR) | 7 jours | Reprise fine sans exploser le stockage |
| Heure | incrémentale | 7 jours | Compromis coût/sécurité |
| 12 h | incrémentale | 30 jours | Historique moyen terme |
| 24 h | complète | 90 j → archive froide | Conformité, sinistre majeur |

> La sauvegarde « à la minute » sur des mois coûterait cher pour une valeur faible : on garde le PITR court et on bascule vite en archive froide compressée. C'est l'arbitrage éco à défendre à l'oral.

---

## 7. Ce que ça prépare pour l'IA (Phase 4)

Critères structurés + `bien`/`presentation` indexés et partitionnés = **matière propre et requêtable** pour construire les *features* du matching bien/demande. `pgvector` stockera les embeddings ; l'entrepôt OLAP fournira les historiques d'entraînement. L'accès de l'IA se fera en **lecture seule sur données pseudonymisées** (note souveraineté/sécurité).

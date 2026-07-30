# 🗂️ MCD cible — Refonte du SI « Chasse immobilière »

> Modèle Conceptuel de Données remplaçant le schéma hérité (3 tables) et corrigeant ses défauts, tout en couvrant l'ensemble du métier réel (mandats, demandes, biens, visites, offres, actes, honoraires, barèmes, rémunération, performance). Phase 2 · Bloc **BC05**.
> **Date de référence :** 25/07/2026. **Statut :** proposé (à valider en revue de groupe — jalon J3).

---

## 1. Ce que le nouveau MCD corrige

| # | Défaut du schéma hérité (annoté par le consultant) | Correction dans le MCD cible |
| --- | --- | --- |
| 1 | **Rôles mélangés** : clients et chasseurs dans `utilisateurs`, colonnes NULL par conception (`budget_max`, `taux_commission`) | Supertype **PERSONNE** (identité commune) spécialisé en **CLIENT** et **CHASSEUR** : chaque attribut ne vit que là où il a un sens, plus aucun NULL structurel |
| 2 | **Critères en texte libre** (`description_recherche TEXT`) : infiltrables, inexploitables pour l'IA | **DEMANDE_VERSION** à critères **structurés** (budget, surface, pièces, type, DPE…) + associations vers **SECTEUR** et **CARACTERISTIQUE** (multivalués) |
| 3 | **Mandat de 6 mois non matérialisé** : ni date de signature exploitée, ni `date_fin`, ni mode de signature | **MANDAT** avec `date_signature`, `date_fin` (= signature + 6 mois), `mode_signature`, et auto-référence `mandat_precedent` pour les **renouvellements** |
| 4 | **`client_id`/`chasseur_id` pointent tous deux vers `utilisateurs`** : rien ne garantit qu'un client soit un client (→ mandat #13 : `client_id=3` = la chasseuse Inès) | `MANDAT.id_client` référence **CLIENT** et `MANDAT.id_chasseur` référence **CHASSEUR** : l'incohérence devient **structurellement impossible** |
| 5 | `secteurs` : code postal non contrôlé, pas d'unicité `(ville, quartier)` | **SECTEUR** avec contrainte d'unicité et format de code postal (au MLD/MPD) |
| 6 | Statut `actif` mensonger (des mandats « actifs » ont dépassé 6 mois) | `statut` dérivable de `date_fin` : au-delà de `date_fin` sans achat → `expire` (règle appliquée, non plus saisie à la main) |
| 7 | Tout le métier absent (biens, visites, offres, honoraires, performance…) | Entités ajoutées : BIEN, PRESENTATION, VISITE, COMMENTAIRE, OFFRE, ACTE_AUTHENTIQUE, HONORAIRES, BAREME_COMMISSION, REMUNERATION, FACTURE, PERFORMANCE_SNAPSHOT |

---

## 2. Le schéma (MCD)

```mermaid
erDiagram
    PERSONNE ||--o| CLIENT : "est un"
    PERSONNE ||--o| CHASSEUR : "est un"
    PERSONNE ||--o{ COMMENTAIRE : "rédige"
    PERSONNE ||--o{ DEMANDE_VERSION : "modifie"

    CLIENT   ||--o{ MANDAT : "signe"
    CHASSEUR ||--o{ MANDAT : "exécute"
    CHASSEUR ||--o{ BAREME_COMMISSION : "a pour barème"
    CHASSEUR ||--o{ REMUNERATION : "perçoit"
    CHASSEUR ||--o{ PERFORMANCE_SNAPSHOT : "est mesuré par"
    CHASSEUR }o--o| SECTEUR : "rattaché à"

    MANDAT   ||--|{ DEMANDE_VERSION : "historise"
    MANDAT   ||--o| MANDAT : "renouvelle"

    DEMANDE_VERSION }o--o{ SECTEUR : "cible"
    DEMANDE_VERSION }o--o{ CARACTERISTIQUE : "souhaite"
    DEMANDE_VERSION ||--o{ PRESENTATION : "donne lieu à"
    TYPE_BIEN ||--o{ DEMANDE_VERSION : "vise"

    SECTEUR   ||--o{ BIEN : "situe"
    TYPE_BIEN ||--o{ BIEN : "classe"
    BIEN      }o--o{ CARACTERISTIQUE : "possède"
    BIEN      ||--o{ PRESENTATION : "concerne"

    PRESENTATION ||--o{ VISITE : "peut donner lieu à"
    PRESENTATION ||--o{ COMMENTAIRE : "porte"
    PRESENTATION ||--o{ OFFRE : "aboutit à"

    OFFRE ||--o| ACTE_AUTHENTIQUE : "se concrétise en"
    ACTE_AUTHENTIQUE ||--|| HONORAIRES : "génère"
    ACTE_AUTHENTIQUE ||--o{ REMUNERATION : "sert de base à"
    REMUNERATION ||--o| FACTURE : "justifiée par"

    PERSONNE {
        int id_personne PK
        string nom
        string prenom
        string email UK
        string telephone
        date date_creation
    }
    CLIENT {
        int id_client PK_FK
    }
    CHASSEUR {
        int id_chasseur PK_FK
        date date_embauche
        int secteur_base_id FK
        bool actif
    }
    SECTEUR {
        int id_secteur PK
        string ville
        string quartier
        string code_postal
    }
    MANDAT {
        int id_mandat PK
        int id_client FK
        int id_chasseur FK
        bool exclusif
        string mode_signature
        date date_signature
        date date_fin
        string statut
        int id_mandat_precedent FK
    }
    DEMANDE_VERSION {
        int id_version PK
        int id_mandat FK
        int no_version
        datetime date_modification
        int id_auteur FK
        string motif
        int id_type_bien FK
        decimal budget_max
        int surface_min
        int nb_pieces_min
        int nb_chambres_min
        string dpe_max
        bool est_courante
    }
    TYPE_BIEN {
        int id_type PK
        string libelle
    }
    CARACTERISTIQUE {
        int id_carac PK
        string libelle
    }
    BIEN {
        int id_bien PK
        int id_secteur FK
        int id_type_bien FK
        string adresse
        int surface
        int nb_pieces
        int nb_chambres
        decimal prix_annonce
        string dpe
        string source
        date date_detection
    }
    PRESENTATION {
        int id_presentation PK
        int id_version FK
        int id_bien FK
        date date_presentation
        string statut
        int priorite_client
    }
    VISITE {
        int id_visite PK
        int id_presentation FK
        datetime date_visite
        string compte_rendu
    }
    COMMENTAIRE {
        int id_commentaire PK
        int id_presentation FK
        int id_auteur FK
        datetime date_commentaire
        string texte
        string piece_jointe_url
        string type
    }
    OFFRE {
        int id_offre PK
        int id_presentation FK
        decimal montant
        date date_offre
        string statut
    }
    ACTE_AUTHENTIQUE {
        int id_acte PK
        int id_offre FK
        date date_signature
        decimal montant_vente
        string notaire
    }
    HONORAIRES {
        int id_honoraires PK
        int id_acte FK
        decimal montant_fixe
        decimal taux_pourcentage
        decimal montant_total
        date date_encaissement
    }
    BAREME_COMMISSION {
        int id_bareme PK
        int id_chasseur FK
        date date_debut_validite
        date date_fin_validite
        decimal montant_min
        decimal montant_max
        decimal taux
    }
    REMUNERATION {
        int id_remuneration PK
        int id_acte FK
        int id_chasseur FK
        decimal montant
        string statut
        date date_paiement
    }
    FACTURE {
        int id_facture PK
        int id_remuneration FK
        string numero
        date date_emission
        string statut
    }
    PERFORMANCE_SNAPSHOT {
        int id_snapshot PK
        int id_chasseur FK
        date date_calcul
        decimal delai_moyen_semaines
        int nb_ventes
        int nb_mandats
        int nb_visites_avant_achat
        decimal score
    }
```

> Les associations **n,n** (`DEMANDE_VERSION—SECTEUR`, `DEMANDE_VERSION—CARACTERISTIQUE`, `BIEN—CARACTERISTIQUE`) deviendront des **tables pivot** au MLD.

---

## 3. Entités et rôle métier

**Identité & rôles**
- **PERSONNE** — identité commune (nom, prénom, email unique, téléphone). Supertype qui élimine les colonnes NULL.
- **CLIENT** — spécialisation « acquéreur ». Le budget n'est pas ici : il appartient à la *demande* (il évolue).
- **CHASSEUR** — spécialisation « professionnel » : date d'embauche (→ ancienneté), secteur de rattachement, actif ou non.

**Mandat & demande**
- **MANDAT** — le contrat de recherche 6 mois : client, chasseur, exclusivité, mode et date de signature, `date_fin`, statut, et lien vers le mandat renouvelé.
- **DEMANDE_VERSION** — chaque état successif de la recherche (critères structurés), daté, avec auteur et motif. On **n'écrase jamais** : une nouvelle version par changement. `est_courante` repère l'active.
- **TYPE_BIEN**, **CARACTERISTIQUE** — référentiels (appartement/maison/loft… ; balcon/terrasse/parking/vue mer…).
- **SECTEUR** — zones de chasse (ville, quartier, code postal).

**Recherche & suivi**
- **BIEN** — un bien détecté (secteur, type, surface, pièces, prix, DPE, source, date).
- **PRESENTATION** — un bien proposé dans le cadre d'une version de demande (statut, priorité donnée par le client). C'est le pivot du parcours.
- **VISITE** — visite réalisée sur une présentation (date, compte-rendu).
- **COMMENTAIRE** — avis/commentaire sur une présentation, rédigé par une **PERSONNE** (client ou chasseur), avec pièce jointe audio/vidéo possible.

**Transaction & argent**
- **OFFRE** — offre d'achat (montant, statut transmise/acceptée/refusée).
- **ACTE_AUTHENTIQUE** — signature notariée (date, montant de vente, notaire).
- **HONORAIRES** — ce que l'entreprise encaisse (fixe + pourcentage).
- **BAREME_COMMISSION** — la part du chasseur, **par tranches de montant**, **variable dans le temps** et **par chasseur** (bornes de validité + bornes de tranche + taux).
- **REMUNERATION** — le paiement dû au chasseur pour un acte (statut à_vérifier → vérifiée → programmée → payée).
- **FACTURE** — la facture du chasseur (numéro, statut conforme).
- **PERFORMANCE_SNAPSHOT** — photo datée des indicateurs (délai moyen en semaines, nb ventes, nb mandats, nb visites avant achat, score). Recalculée à chaque événement.

---

## 4. Cardinalités clés et justification métier

| Association | Cardinalités | Justification |
| --- | --- | --- |
| CLIENT **signe** MANDAT | (0,n) — (1,1) | Un mandat appartient à exactement un client ; un client peut avoir plusieurs mandats (ou aucun avant sa 1ʳᵉ demande). |
| CHASSEUR **exécute** MANDAT | (0,n) — (1,1) | Un mandat a un seul chasseur ; un chasseur en gère plusieurs. |
| MANDAT **historise** DEMANDE_VERSION | (1,1) — (1,n) | Un mandat a **au moins une** version (l'initiale) et en accumule à chaque changement. |
| MANDAT **renouvelle** MANDAT | (0,1) — (0,1) | Un mandat peut prolonger un mandat précédent (renouvellement des 6 mois). |
| DEMANDE_VERSION **cible** SECTEUR | (0,n) — (0,n) | Une demande peut viser plusieurs secteurs ; un secteur concerne plusieurs demandes → table pivot. |
| DEMANDE_VERSION **souhaite** CARACTERISTIQUE | (0,n) — (0,n) | Critères multivalués (balcon, parking…), avec niveau d'exigence → table pivot. |
| BIEN **concerne** PRESENTATION / DEMANDE_VERSION **donne lieu à** PRESENTATION | (1,1) chacun côté PRESENTATION | Une présentation = un bien proposé pour une version de demande précise. |
| PRESENTATION **aboutit à** OFFRE | (1,1) — (0,n) | Une offre porte sur un bien présenté ; on peut en refaire plusieurs (négociation). |
| OFFRE **se concrétise en** ACTE | (1,1) — (0,1) | Une offre acceptée donne au plus un acte authentique. |
| ACTE **génère** HONORAIRES | (1,1) — (1,1) | Un acte donne exactement des honoraires à l'entreprise. |
| CHASSEUR **a pour barème** BAREME_COMMISSION | (1,1) — (0,n) | Barèmes multiples par chasseur (tranches + périodes de validité). |

---

## 5. Choix débattus (à acter en ADR)

1. **Supertype PERSONNE vs deux tables indépendantes.** → *ADR-004*
   Options : (a) CLIENT et CHASSEUR totalement séparés ; (b) supertype PERSONNE + spécialisations. Retenu : **(b)**, car il satisfait « scinder utilisateurs » *et* permet à un COMMENTAIRE d'avoir pour auteur indifféremment un client ou un chasseur, sans FK polymorphe ni colonnes NULL. Inconvénient accepté : une jointure de plus pour lire l'identité.

2. **Critères structurés vs JSON.** → *ADR-005*
   Options : (a) colonnes typées + tables pivot ; (b) champ JSON. Retenu : **(a)**, indispensable pour filtrer, indexer et alimenter le matching IA (Phase 4). Le JSON pourra compléter pour des critères libres rares.

3. **Auteur d'un commentaire.** Résolu par le supertype PERSONNE (auteur = une personne). Le champ `type` distingue avis-chasseur / commentaire-client pour la lecture.

4. **Statut du mandat dérivé de `date_fin`.** Le statut n'est plus saisi librement : un mandat dont `date_fin < date de référence` et sans acte devient `expire`. À implémenter par règle/déclencheur ou vue.

5. **PERFORMANCE_SNAPSHOT en OLTP ou OLAP ?** Gardé en OLTP pour l'affichage temps réel au chasseur (recalcul à chaque événement) ; les analyses agrégées relèveront de l'OLAP (Phase 3).

---

## 6. Suite

- Dériver le **MLD** (tables + PK/FK, tables pivot pour les n,n) puis le **MPD** (`migration.sql`, SGBD à trancher en ADR-002).
- Alimenter le **journal de décisions** avec ADR-004 et ADR-005.
- Vérifier le MCD en **revue de groupe** (jalon J3) : chaque cardinalité doit être défendable à l'oral.

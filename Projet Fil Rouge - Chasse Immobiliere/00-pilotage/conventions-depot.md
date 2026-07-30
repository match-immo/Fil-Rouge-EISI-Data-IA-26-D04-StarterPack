# 🗂️ Organisation du dépôt & conventions Git

> Comment on range le dépôt de groupe (`match-immo`) et comment on travaille ensemble sans se marcher dessus. À mettre en place dès S1. Réf. ADR-001.

## Structure de dossiers proposée

```
match-immo/
├── README.md                      ← présentation du projet + sommaire des livrables
├── fixtures/                      ← l'existant fourni — NE PAS MODIFIER
├── documents utiles/              ← fiches & modèles fournis — NE PAS MODIFIER les originaux
├── 00-pilotage/
│   ├── note-de-cadrage.md
│   ├── raci.md
│   ├── journal-de-decisions.md
│   └── planning.md
├── 01-audit/
│   ├── cartographie-si-herite.md (+ schéma)
│   ├── registre-anomalies.md
│   └── swot.md
├── 02-modele-cible/
│   ├── mcd-mld.md (+ schémas)
│   ├── migration.sql
│   └── cahier-des-charges-technique.md
├── 03-croissance/
│   ├── dossier-architecture.md (+ matrice de décision)
│   ├── olap-schema-alimentation.md
│   ├── dimensionnement-3v.md
│   └── pca-pra-migration.md
├── 04-backend-ia/
│   ├── conception-applicative.md (+ maquettes)
│   ├── plan-de-tests.md
│   ├── programme-ia.md
│   └── matching-features.md
├── notes-transverses/
│   ├── rgpd.md
│   ├── eco-conception.md
│   ├── accessibilite-psh.md
│   └── souverainete-securite-ia.md
└── soutenance/                    ← supports individuels
```

## Règles d'or (rappel du dépôt)

- **`fixtures/` et les originaux de `documents utiles/` sont intouchables.** On duplique les modèles dans nos dossiers, on ne remplit jamais l'original.
- On **garde des traces de tout** : chaque atelier a un compte-rendu, chaque schéma de tableau blanc est photographié et retranscrit, chaque choix a son ADR.

## Conventions Git

**Branches** — une branche par livrable :
```
phase1/registre-anomalies
phase2/mcd-cible
notes/rgpd
```
`main` reste toujours stable et présentable.

**Commits** — format court et explicite (type: sujet) :
```
audit: ajoute le registre d'anomalies (rôles mélangés, date_fin absente)
modele: première version du MCD cible (clients/chasseurs séparés)
docs: complète la note de cadrage (périmètre)
fix: corrige la cardinalité mandat-demande dans le MLD
```
Types courants : `audit`, `modele`, `sql`, `archi`, `ia`, `docs`, `fix`, `chore`.

**Pull Requests** — obligatoires vers `main`, relues par **au moins un autre équipier** avant merge. La description de PR résume *quoi* et *pourquoi* (matière pour le Dossier Professionnel).

**Rythme** — chacun `pull` avant de commencer, `push` en fin de session ; on ne laisse pas traîner une branche non mergée plus de quelques jours.

## Rituels d'équipe

- **Synchro hebdo (30-45 min)** : chaque équipier explique aux autres ce qu'il a produit → garantit que chacun peut défendre l'ensemble.
- **Revue de groupe obligatoire** avant chaque jalon (surtout J3, le MCD cible).
- **Journal de décisions** mis à jour à chaud après chaque choix structurant.

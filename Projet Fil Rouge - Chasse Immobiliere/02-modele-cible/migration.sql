-- ============================================================
-- migration.sql — SI cible « Chasse immobilière » (match-immo)
-- SGBD : PostgreSQL 15+   (voir ADR-002)
-- MPD dérivé du MCD cible (voir 05-MCD-CIBLE.md) et du MLD.
--
-- Propriétés :
--   * REJOUABLE      : DROP SCHEMA ... CASCADE en tête
--   * TRANSACTIONNEL : tout est encadré par BEGIN / COMMIT
--   * INTÈGRE        : clés, CHECK, UNIQUE, EXCLUDE, colonnes générées
--   * SCALABLE-READY : index ciblés + points de partitionnement documentés
--
-- ⚠️ Ce script crée la STRUCTURE cible. La reprise des données de
--    l'ancien schéma (Fil_Rouge_Depart) fait l'objet du plan de
--    migration (voir dossier d'architecture) — elle n'est pas ici.
-- ============================================================

\set ON_ERROR_STOP on
BEGIN;

-- ------------------------------------------------------------
-- 0. Schéma & extensions
-- ------------------------------------------------------------
DROP SCHEMA IF EXISTS match_immo CASCADE;
CREATE SCHEMA match_immo;
SET search_path TO match_immo, public;

CREATE EXTENSION IF NOT EXISTS citext;      -- email insensible à la casse
CREATE EXTENSION IF NOT EXISTS btree_gist;  -- contraintes EXCLUDE (barèmes)
-- CREATE EXTENSION IF NOT EXISTS vector;    -- (Phase 4) embeddings matching IA

-- ------------------------------------------------------------
-- 1. Types énumérés (petits ensembles stables)
-- ------------------------------------------------------------
CREATE TYPE mandat_mode_signature AS ENUM ('presentiel', 'en_ligne');
CREATE TYPE mandat_statut         AS ENUM ('actif', 'suspendu', 'termine', 'expire');
CREATE TYPE presentation_statut   AS ENUM ('proposee', 'ecartee', 'a_visiter', 'retenue');
CREATE TYPE offre_statut          AS ENUM ('transmise', 'acceptee', 'refusee', 'retiree');
CREATE TYPE remuneration_statut   AS ENUM ('a_verifier', 'verifiee', 'programmee', 'payee');
CREATE TYPE facture_statut        AS ENUM ('soumise', 'conforme', 'rejetee');
CREATE TYPE commentaire_type      AS ENUM ('avis_chasseur', 'commentaire_client');
CREATE TYPE exigence_niveau       AS ENUM ('indispensable', 'souhaite');

-- ------------------------------------------------------------
-- 2. Identité : supertype PERSONNE + spécialisations (ADR-004)
-- ------------------------------------------------------------
CREATE TABLE personne (
    id_personne   BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nom           VARCHAR(80)  NOT NULL,
    prenom        VARCHAR(80)  NOT NULL,
    email         CITEXT       NOT NULL UNIQUE
                  CHECK (email ~ '^[^@\s]+@[^@\s]+\.[^@\s]+$'),
    telephone     VARCHAR(20)
                  CHECK (telephone IS NULL OR telephone ~ '^[0-9+ ().-]{6,20}$'),
    date_creation DATE NOT NULL DEFAULT CURRENT_DATE
);
COMMENT ON TABLE personne IS 'Identité commune. Aucune colonne NULL par conception (cf. ADR-004).';

CREATE TABLE client (
    id_client BIGINT PRIMARY KEY
              REFERENCES personne(id_personne) ON DELETE CASCADE
);

CREATE TABLE secteur (
    id_secteur  INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    ville       VARCHAR(80) NOT NULL,
    quartier    VARCHAR(80),
    code_postal VARCHAR(5) NOT NULL CHECK (code_postal ~ '^[0-9]{5}$'),
    -- unicité (ville,quartier) — NULL de quartier neutralisé pour la contrainte
    CONSTRAINT uq_secteur UNIQUE NULLS NOT DISTINCT (ville, quartier)
);

CREATE TABLE chasseur (
    id_chasseur     BIGINT PRIMARY KEY
                    REFERENCES personne(id_personne) ON DELETE CASCADE,
    date_embauche   DATE NOT NULL,
    secteur_base_id INT REFERENCES secteur(id_secteur),
    actif           BOOLEAN NOT NULL DEFAULT TRUE
);

-- ------------------------------------------------------------
-- 3. Référentiels
-- ------------------------------------------------------------
CREATE TABLE type_bien (
    id_type INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    libelle VARCHAR(40) NOT NULL UNIQUE
);

CREATE TABLE caracteristique (
    id_carac INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    libelle  VARCHAR(60) NOT NULL UNIQUE
);

-- ------------------------------------------------------------
-- 4. Mandats (6 mois matérialisés, renouvellement)
-- ------------------------------------------------------------
CREATE TABLE mandat (
    id_mandat           BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id_client           BIGINT NOT NULL REFERENCES client(id_client),
    id_chasseur         BIGINT NOT NULL REFERENCES chasseur(id_chasseur),
    exclusif            BOOLEAN NOT NULL DEFAULT FALSE,
    mode_signature      mandat_mode_signature NOT NULL,
    date_signature      DATE NOT NULL,
    -- validité 6 mois matérialisée et non modifiable à la main
    date_fin            DATE GENERATED ALWAYS AS
                        ((date_signature + INTERVAL '6 months')::date) STORED,
    statut              mandat_statut NOT NULL DEFAULT 'actif',
    id_mandat_precedent BIGINT REFERENCES mandat(id_mandat),
    CHECK (id_mandat_precedent IS NULL OR id_mandat_precedent <> id_mandat)
);
COMMENT ON COLUMN mandat.date_fin IS 'Calculée = date_signature + 6 mois (ADR : plus de statut actif mensonger).';

-- ------------------------------------------------------------
-- 5. Demande historisée (critères structurés — ADR-005)
-- ------------------------------------------------------------
CREATE TABLE demande_version (
    id_version       BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id_mandat        BIGINT NOT NULL REFERENCES mandat(id_mandat) ON DELETE CASCADE,
    no_version       INT NOT NULL,
    date_modification TIMESTAMPTZ NOT NULL DEFAULT now(),
    id_auteur        BIGINT NOT NULL REFERENCES personne(id_personne),
    motif            VARCHAR(255),
    id_type_bien     INT REFERENCES type_bien(id_type),
    budget_max       NUMERIC(12,2) CHECK (budget_max IS NULL OR budget_max > 0),
    surface_min      INT CHECK (surface_min IS NULL OR surface_min > 0),
    nb_pieces_min    INT CHECK (nb_pieces_min IS NULL OR nb_pieces_min >= 0),
    nb_chambres_min  INT CHECK (nb_chambres_min IS NULL OR nb_chambres_min >= 0),
    dpe_max          CHAR(1) CHECK (dpe_max IS NULL OR dpe_max IN ('A','B','C','D','E','F','G')),
    est_courante     BOOLEAN NOT NULL DEFAULT TRUE,
    UNIQUE (id_mandat, no_version)
);
-- une seule version "courante" par mandat
CREATE UNIQUE INDEX uq_demande_courante
    ON demande_version (id_mandat) WHERE est_courante;

-- secteurs ciblés par une version de demande (n,n)
CREATE TABLE demande_secteur (
    id_version BIGINT NOT NULL REFERENCES demande_version(id_version) ON DELETE CASCADE,
    id_secteur INT    NOT NULL REFERENCES secteur(id_secteur),
    PRIMARY KEY (id_version, id_secteur)
);

-- caractéristiques souhaitées par une version de demande (n,n) + niveau d'exigence
CREATE TABLE demande_caracteristique (
    id_version BIGINT NOT NULL REFERENCES demande_version(id_version) ON DELETE CASCADE,
    id_carac   INT    NOT NULL REFERENCES caracteristique(id_carac),
    exigence   exigence_niveau NOT NULL DEFAULT 'souhaite',
    PRIMARY KEY (id_version, id_carac)
);

-- ------------------------------------------------------------
-- 6. Biens & caractéristiques
-- ------------------------------------------------------------
CREATE TABLE bien (
    id_bien       BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id_secteur    INT REFERENCES secteur(id_secteur),
    id_type_bien  INT REFERENCES type_bien(id_type),
    adresse       VARCHAR(255),
    surface       INT CHECK (surface IS NULL OR surface > 0),
    nb_pieces     INT CHECK (nb_pieces IS NULL OR nb_pieces >= 0),
    nb_chambres   INT CHECK (nb_chambres IS NULL OR nb_chambres >= 0),
    prix_annonce  NUMERIC(12,2) CHECK (prix_annonce IS NULL OR prix_annonce >= 0),
    dpe           CHAR(1) CHECK (dpe IS NULL OR dpe IN ('A','B','C','D','E','F','G')),
    source        VARCHAR(80),
    date_detection DATE NOT NULL DEFAULT CURRENT_DATE
);

CREATE TABLE bien_caracteristique (
    id_bien  BIGINT NOT NULL REFERENCES bien(id_bien) ON DELETE CASCADE,
    id_carac INT    NOT NULL REFERENCES caracteristique(id_carac),
    PRIMARY KEY (id_bien, id_carac)
);

-- ------------------------------------------------------------
-- 7. Parcours : présentation → visite / commentaire / offre
-- ------------------------------------------------------------
CREATE TABLE presentation (
    id_presentation  BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id_version       BIGINT NOT NULL REFERENCES demande_version(id_version),
    id_bien          BIGINT NOT NULL REFERENCES bien(id_bien),
    date_presentation DATE NOT NULL DEFAULT CURRENT_DATE,
    statut           presentation_statut NOT NULL DEFAULT 'proposee',
    priorite_client  SMALLINT CHECK (priorite_client IS NULL OR priorite_client BETWEEN 0 AND 10),
    UNIQUE (id_version, id_bien)   -- un bien présenté une fois par version
);

CREATE TABLE visite (
    id_visite       BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id_presentation BIGINT NOT NULL REFERENCES presentation(id_presentation) ON DELETE CASCADE,
    date_visite     TIMESTAMPTZ NOT NULL,
    compte_rendu    TEXT
);

CREATE TABLE commentaire (
    id_commentaire   BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id_presentation  BIGINT NOT NULL REFERENCES presentation(id_presentation) ON DELETE CASCADE,
    id_auteur        BIGINT NOT NULL REFERENCES personne(id_personne),
    date_commentaire TIMESTAMPTZ NOT NULL DEFAULT now(),
    texte            TEXT,
    piece_jointe_url VARCHAR(500),
    type             commentaire_type NOT NULL
);

CREATE TABLE offre (
    id_offre        BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id_presentation BIGINT NOT NULL REFERENCES presentation(id_presentation),
    montant         NUMERIC(12,2) NOT NULL CHECK (montant > 0),
    date_offre      DATE NOT NULL DEFAULT CURRENT_DATE,
    statut          offre_statut NOT NULL DEFAULT 'transmise'
);

-- ------------------------------------------------------------
-- 8. Transaction : acte, honoraires, barème, rémunération, facture
-- ------------------------------------------------------------
CREATE TABLE acte_authentique (
    id_acte        BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id_offre       BIGINT NOT NULL UNIQUE REFERENCES offre(id_offre),
    date_signature DATE NOT NULL,
    montant_vente  NUMERIC(12,2) NOT NULL CHECK (montant_vente > 0),
    notaire        VARCHAR(150)
);

CREATE TABLE honoraires (
    id_honoraires   BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id_acte         BIGINT NOT NULL UNIQUE REFERENCES acte_authentique(id_acte) ON DELETE CASCADE,
    montant_fixe    NUMERIC(10,2) NOT NULL CHECK (montant_fixe >= 0),
    taux_pourcentage NUMERIC(5,2) NOT NULL CHECK (taux_pourcentage >= 0 AND taux_pourcentage <= 100),
    montant_total   NUMERIC(12,2) NOT NULL CHECK (montant_total >= 0),
    date_encaissement DATE
);

-- barème par tranches, variable dans le temps ET par chasseur
CREATE TABLE bareme_commission (
    id_bareme          BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id_chasseur        BIGINT NOT NULL REFERENCES chasseur(id_chasseur),
    date_debut_validite DATE NOT NULL,
    date_fin_validite   DATE NOT NULL,
    montant_min        NUMERIC(12,2) NOT NULL CHECK (montant_min >= 0),
    montant_max        NUMERIC(12,2) NOT NULL,
    taux               NUMERIC(5,2) NOT NULL CHECK (taux >= 0 AND taux <= 100),
    CHECK (date_fin_validite >= date_debut_validite),
    CHECK (montant_max > montant_min),
    -- pas deux barèmes qui se chevauchent (même chasseur, même période, même tranche)
    EXCLUDE USING gist (
        id_chasseur WITH =,
        daterange(date_debut_validite, date_fin_validite, '[]') WITH &&,
        numrange(montant_min, montant_max, '[)') WITH &&
    )
);

CREATE TABLE remuneration (
    id_remuneration BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id_acte         BIGINT NOT NULL REFERENCES acte_authentique(id_acte),
    id_chasseur     BIGINT NOT NULL REFERENCES chasseur(id_chasseur),
    montant         NUMERIC(12,2) NOT NULL CHECK (montant >= 0),
    statut          remuneration_statut NOT NULL DEFAULT 'a_verifier',
    date_paiement   DATE,
    UNIQUE (id_acte, id_chasseur)
);

CREATE TABLE facture (
    id_facture      BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id_remuneration BIGINT NOT NULL UNIQUE REFERENCES remuneration(id_remuneration) ON DELETE CASCADE,
    numero          VARCHAR(40) NOT NULL UNIQUE,
    date_emission   DATE NOT NULL DEFAULT CURRENT_DATE,
    statut          facture_statut NOT NULL DEFAULT 'soumise'
);

-- ------------------------------------------------------------
-- 9. Performance chasseur (snapshot daté, recalculé)
-- ------------------------------------------------------------
CREATE TABLE performance_snapshot (
    id_snapshot            BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id_chasseur            BIGINT NOT NULL REFERENCES chasseur(id_chasseur),
    date_calcul            DATE NOT NULL DEFAULT CURRENT_DATE,
    delai_moyen_semaines   NUMERIC(6,1),
    nb_ventes              INT NOT NULL DEFAULT 0,
    nb_mandats             INT NOT NULL DEFAULT 0,
    nb_visites_avant_achat INT,
    score                  NUMERIC(6,2),
    UNIQUE (id_chasseur, date_calcul)
);

-- ------------------------------------------------------------
-- 10. Index de performance (patterns de requête fréquents)
-- ------------------------------------------------------------
CREATE INDEX idx_mandat_client        ON mandat(id_client);
CREATE INDEX idx_mandat_chasseur      ON mandat(id_chasseur);
CREATE INDEX idx_mandat_statut_fin    ON mandat(statut, date_fin);
CREATE INDEX idx_dv_mandat            ON demande_version(id_mandat);
CREATE INDEX idx_bien_secteur         ON bien(id_secteur);
CREATE INDEX idx_bien_type            ON bien(id_type_bien);
CREATE INDEX idx_bien_prix            ON bien(prix_annonce);
CREATE INDEX idx_bien_detection       ON bien(date_detection);
CREATE INDEX idx_presentation_bien    ON presentation(id_bien);
CREATE INDEX idx_presentation_version ON presentation(id_version);
CREATE INDEX idx_offre_presentation   ON offre(id_presentation);
CREATE INDEX idx_remu_chasseur        ON remuneration(id_chasseur);
CREATE INDEX idx_bareme_chasseur      ON bareme_commission(id_chasseur);

-- ------------------------------------------------------------
-- 11. Vue métier : statut réel d'un mandat au regard des 6 mois
-- ------------------------------------------------------------
CREATE VIEW v_mandat_expiration AS
SELECT m.id_mandat, m.id_client, m.id_chasseur,
       m.date_signature, m.date_fin, m.statut,
       CASE
         WHEN m.statut IN ('termine','suspendu') THEN m.statut::text
         WHEN m.date_fin < CURRENT_DATE            THEN 'expire_reel'
         ELSE 'en_cours'
       END AS statut_effectif
FROM mandat m;

-- ------------------------------------------------------------
-- 12. Seed minimal des référentiels
-- ------------------------------------------------------------
INSERT INTO type_bien (libelle) VALUES
 ('Studio'),('T2'),('T3'),('T4'),('T5'),('Maison'),('Villa'),('Loft'),('Appartement');

INSERT INTO caracteristique (libelle) VALUES
 ('balcon'),('terrasse'),('jardin'),('parking'),('garage'),('ascenseur'),
 ('vue mer'),('piscine'),('cave'),('lumineux'),('calme'),('proche tram'),
 ('charme ancien'),('poutres'),('travaux OK'),('dernier etage'),('standing');

COMMIT;

-- ============================================================
-- Contrôles rapides post-création
-- ============================================================
-- SELECT table_name FROM information_schema.tables WHERE table_schema='match_immo' ORDER BY 1;
-- SELECT * FROM match_immo.type_bien;

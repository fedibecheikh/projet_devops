-- Initialisation minimale de la base AbsenceManager pour l'environnement Compose.
-- Le schéma métier complet (Supabase/PostgreSQL) se trouve dans supabase/schema.sql.

CREATE TABLE IF NOT EXISTS healthcheck (
  id serial PRIMARY KEY,
  created_at timestamptz NOT NULL DEFAULT now()
);

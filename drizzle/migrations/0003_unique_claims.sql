-- One-claim Uniques: a Unique can be defeated and claimed by exactly one Operator or party in the whole game.
-- The primary key on unique_id is the lock: the first INSERT wins, every later one fails with 23505 (src/routes/api/unique-claims.ts).
-- Written and read only through the server route with the service role, so the claimer's user id never reaches a client.
CREATE TABLE public.unique_claims (
  unique_id text PRIMARY KEY,
  user_id uuid NOT NULL,
  callsign text NOT NULL,
  party jsonb NOT NULL DEFAULT '[]'::jsonb,
  claimed_at timestamptz NOT NULL DEFAULT now()
);
ALTER TABLE public.unique_claims ENABLE ROW LEVEL SECURITY;
GRANT ALL ON public.unique_claims TO service_role;
-- no policy for anon or authenticated: nothing but the service role can read or write the table

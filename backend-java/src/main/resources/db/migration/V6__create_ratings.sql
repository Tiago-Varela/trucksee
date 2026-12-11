-- Fase 5: Calificaciones Bilaterales Empresa <-> Chofer

CREATE TABLE ratings (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    trip_id UUID NOT NULL REFERENCES trips(id) ON DELETE CASCADE,
    reviewer_user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    reviewed_user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    reviewer_role VARCHAR(32) NOT NULL CHECK (reviewer_role IN ('COMPANY', 'DRIVER')),
    score SMALLINT NOT NULL CHECK (score BETWEEN 1 AND 5),
    comment TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT uq_ratings_trip_reviewer UNIQUE (trip_id, reviewer_user_id)
);

CREATE INDEX idx_ratings_trip_id ON ratings (trip_id);
CREATE INDEX idx_ratings_reviewed_user_id ON ratings (reviewed_user_id);

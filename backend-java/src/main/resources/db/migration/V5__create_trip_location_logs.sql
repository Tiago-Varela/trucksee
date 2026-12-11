-- Fase 4: Historial de Telemetría GPS de Viajes con PostGIS

CREATE TABLE trip_location_logs (
    id BIGSERIAL PRIMARY KEY,
    trip_id UUID NOT NULL REFERENCES trips(id) ON DELETE CASCADE,
    location GEOGRAPHY(Point, 4326) NOT NULL,
    speed_kmh NUMERIC(6, 2) CHECK (speed_kmh IS NULL OR speed_kmh >= 0),
    recorded_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_trip_location_logs_trip_recorded
    ON trip_location_logs (trip_id, recorded_at);

CREATE INDEX idx_trip_location_logs_location_gist
    ON trip_location_logs USING GIST (location);

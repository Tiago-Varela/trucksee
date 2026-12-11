-- Fase 2: Flota de Camiones y Publicación de Cargas con PostGIS

CREATE TABLE trucks (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    driver_id UUID NOT NULL REFERENCES drivers(id) ON DELETE CASCADE,
    plate_number VARCHAR(32) NOT NULL UNIQUE,
    brand VARCHAR(100) NOT NULL,
    model VARCHAR(100) NOT NULL,
    year INTEGER NOT NULL CHECK (year BETWEEN 1970 AND 2100),
    cargo_type VARCHAR(32) NOT NULL CHECK (
        cargo_type IN ('GENERAL', 'REFRIGERATED', 'FLATBED', 'BULK', 'HAZMAT', 'LIQUID')
    ),
    max_weight_kg NUMERIC(10, 2) NOT NULL CHECK (max_weight_kg > 0),
    max_volume_m3 NUMERIC(10, 2) CHECK (max_volume_m3 IS NULL OR max_volume_m3 > 0),
    is_active BOOLEAN NOT NULL DEFAULT FALSE,
    verified BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_trucks_driver_id ON trucks (driver_id);
CREATE INDEX idx_trucks_cargo_type ON trucks (cargo_type);
CREATE UNIQUE INDEX uq_trucks_one_active_per_driver
    ON trucks (driver_id)
    WHERE is_active = TRUE;

CREATE TABLE loads (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    title VARCHAR(200) NOT NULL,
    description TEXT,
    required_cargo_type VARCHAR(32) NOT NULL CHECK (
        required_cargo_type IN ('GENERAL', 'REFRIGERATED', 'FLATBED', 'BULK', 'HAZMAT', 'LIQUID')
    ),
    weight_kg NUMERIC(10, 2) NOT NULL CHECK (weight_kg > 0),
    volume_m3 NUMERIC(10, 2) CHECK (volume_m3 IS NULL OR volume_m3 > 0),
    origin_address VARCHAR(300) NOT NULL,
    origin_location GEOGRAPHY(Point, 4326) NOT NULL,
    destination_address VARCHAR(300) NOT NULL,
    destination_location GEOGRAPHY(Point, 4326) NOT NULL,
    pickup_window_start TIMESTAMPTZ NOT NULL,
    pickup_window_end TIMESTAMPTZ NOT NULL,
    offered_price NUMERIC(12, 2) NOT NULL CHECK (offered_price > 0),
    currency VARCHAR(3) NOT NULL DEFAULT 'ARS',
    status VARCHAR(32) NOT NULL DEFAULT 'PUBLISHED' CHECK (
        status IN ('PUBLISHED', 'MATCHING', 'ASSIGNED', 'IN_TRANSIT', 'DELIVERED', 'CANCELLED')
    ),
    version BIGINT NOT NULL DEFAULT 0,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT chk_loads_pickup_window CHECK (pickup_window_end > pickup_window_start)
);

CREATE INDEX idx_loads_company_id ON loads (company_id);
CREATE INDEX idx_loads_status ON loads (status);
CREATE INDEX idx_loads_required_cargo_type ON loads (required_cargo_type);
CREATE INDEX idx_loads_origin_location_gist ON loads USING GIST (origin_location);
CREATE INDEX idx_loads_destination_location_gist ON loads USING GIST (destination_location);

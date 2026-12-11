-- Fase 3: Tabla de Viajes/Ofertas con índice único parcial anti doble asignación

CREATE TABLE trips (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    load_id UUID NOT NULL REFERENCES loads(id) ON DELETE CASCADE,
    driver_id UUID NOT NULL REFERENCES drivers(id) ON DELETE CASCADE,
    truck_id UUID NOT NULL REFERENCES trucks(id) ON DELETE RESTRICT,
    agreed_price NUMERIC(12, 2) NOT NULL CHECK (agreed_price > 0),
    status VARCHAR(32) NOT NULL CHECK (
        status IN (
            'OFFERED',
            'ACCEPTED',
            'EN_ROUTE_TO_PICKUP',
            'AT_PICKUP',
            'IN_TRANSIT',
            'AT_DROPOFF',
            'COMPLETED',
            'REJECTED',
            'CANCELLED'
        )
    ),
    offer_expires_at TIMESTAMPTZ,
    accepted_at TIMESTAMPTZ,
    started_at TIMESTAMPTZ,
    completed_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_trips_load_id ON trips (load_id);
CREATE INDEX idx_trips_driver_id ON trips (driver_id);
CREATE INDEX idx_trips_status ON trips (status);

-- Garantiza a nivel de base de datos que una carga no pueda tener más de una asignación/oferta activa a la vez
CREATE UNIQUE INDEX uq_trips_one_active_per_load
    ON trips (load_id)
    WHERE status IN ('OFFERED', 'ACCEPTED', 'EN_ROUTE_TO_PICKUP', 'AT_PICKUP', 'IN_TRANSIT', 'AT_DROPOFF');

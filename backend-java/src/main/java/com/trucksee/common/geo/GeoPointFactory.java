package com.trucksee.common.geo;

import org.locationtech.jts.geom.Coordinate;
import org.locationtech.jts.geom.GeometryFactory;
import org.locationtech.jts.geom.Point;
import org.locationtech.jts.geom.PrecisionModel;

/**
 * Fábrica centralizada para crear puntos PostGIS (SRID 4326 / WGS84).
 * Encapsula la convención (X = longitud, Y = latitud) para evitar inversiones.
 */
public final class GeoPointFactory {

    public static final int WGS84_SRID = 4326;
    private static final GeometryFactory GEOMETRY_FACTORY =
            new GeometryFactory(new PrecisionModel(), WGS84_SRID);

    private GeoPointFactory() {
    }

    public static Point createPoint(double latitude, double longitude) {
        if (latitude < -90.0 || latitude > 90.0) {
            throw new IllegalArgumentException("La latitud debe estar entre -90 y 90 grados");
        }
        if (longitude < -180.0 || longitude > 180.0) {
            throw new IllegalArgumentException("La longitud debe estar entre -180 y 180 grados");
        }
        Point point = GEOMETRY_FACTORY.createPoint(new Coordinate(longitude, latitude));
        point.setSRID(WGS84_SRID);
        return point;
    }
}

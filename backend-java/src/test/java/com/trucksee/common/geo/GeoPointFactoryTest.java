package com.trucksee.common.geo;

import org.junit.jupiter.api.Test;
import org.locationtech.jts.geom.Point;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

class GeoPointFactoryTest {

    @Test
    void createPointSetsSrid4326AndLongitudeAsXLatitudeAsY() {
        double lat = -34.603722;
        double lng = -58.381592;

        Point point = GeoPointFactory.createPoint(lat, lng);

        assertThat(point.getSRID()).isEqualTo(4326);
        assertThat(point.getX()).isEqualTo(lng);
        assertThat(point.getY()).isEqualTo(lat);
    }

    @Test
    void createPointRejectsOutOfRangeCoordinates() {
        assertThatThrownBy(() -> GeoPointFactory.createPoint(95.0, -58.0))
                .isInstanceOf(IllegalArgumentException.class);
        assertThatThrownBy(() -> GeoPointFactory.createPoint(-34.0, 190.0))
                .isInstanceOf(IllegalArgumentException.class);
    }
}

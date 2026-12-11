package com.trucksee.matching.repository;

import java.util.UUID;

public interface OpenOfferLoadProjection {
    UUID getLoadId();
    Double getDistanceMeters();
}

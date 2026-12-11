package com.trucksee.trip.domain;

import java.util.Set;

public enum TripStatus {
    OFFERED,
    ACCEPTED,
    EN_ROUTE_TO_PICKUP,
    AT_PICKUP,
    IN_TRANSIT,
    AT_DROPOFF,
    COMPLETED,
    REJECTED,
    CANCELLED;

    public static final Set<TripStatus> ACTIVE_STATUSES = Set.of(
            OFFERED,
            ACCEPTED,
            EN_ROUTE_TO_PICKUP,
            AT_PICKUP,
            IN_TRANSIT,
            AT_DROPOFF
    );

    public static final Set<TripStatus> IN_PROGRESS_STATUSES = Set.of(
            ACCEPTED,
            EN_ROUTE_TO_PICKUP,
            AT_PICKUP,
            IN_TRANSIT,
            AT_DROPOFF
    );

    public boolean isActive() {
        return ACTIVE_STATUSES.contains(this);
    }

    public boolean isInProgress() {
        return IN_PROGRESS_STATUSES.contains(this);
    }

    public TripStatus nextLifecycleStatus() {
        return switch (this) {
            case ACCEPTED -> EN_ROUTE_TO_PICKUP;
            case EN_ROUTE_TO_PICKUP -> AT_PICKUP;
            case AT_PICKUP -> IN_TRANSIT;
            case IN_TRANSIT -> AT_DROPOFF;
            case AT_DROPOFF -> COMPLETED;
            default -> null;
        };
    }

    public boolean canTransitionTo(TripStatus target) {
        TripStatus expected = nextLifecycleStatus();
        return expected != null && expected == target;
    }
}

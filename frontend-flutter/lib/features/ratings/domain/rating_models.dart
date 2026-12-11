class RatingItem {
  const RatingItem({
    required this.id,
    required this.tripId,
    required this.reviewerRole,
    required this.score,
    this.comment,
    required this.createdAt,
  });

  factory RatingItem.fromJson(Map<String, dynamic> json) {
    return RatingItem(
      id: json['id'].toString(),
      tripId: json['tripId'].toString(),
      reviewerRole: json['reviewerRole']?.toString() ?? '',
      score: (json['score'] as num).toInt(),
      comment: json['comment']?.toString(),
      createdAt: DateTime.parse(json['createdAt'].toString()),
    );
  }

  final String id;
  final String tripId;
  final String reviewerRole;
  final int score;
  final String? comment;
  final DateTime createdAt;
}

class TripRatingsSummary {
  const TripRatingsSummary({
    required this.tripId,
    required this.canRate,
    required this.alreadyRated,
    required this.ratings,
  });

  factory TripRatingsSummary.fromJson(Map<String, dynamic> json) {
    final list = json['ratings'] as List<dynamic>? ?? const [];
    return TripRatingsSummary(
      tripId: json['tripId'].toString(),
      canRate: json['canRate'] == true,
      alreadyRated: json['alreadyRated'] == true,
      ratings: list
          .whereType<Map<String, dynamic>>()
          .map(RatingItem.fromJson)
          .toList(),
    );
  }

  final String tripId;
  final bool canRate;
  final bool alreadyRated;
  final List<RatingItem> ratings;
}

class TripHistoryItem {
  const TripHistoryItem({
    required this.tripId,
    required this.loadId,
    required this.loadTitle,
    required this.companyName,
    required this.driverName,
    required this.truckPlate,
    required this.originAddress,
    required this.destinationAddress,
    required this.agreedPrice,
    required this.currency,
    required this.status,
    this.completedAt,
    required this.canRate,
    this.myGivenScore,
    this.receivedScore,
    this.receivedComment,
  });

  factory TripHistoryItem.fromJson(Map<String, dynamic> json) {
    return TripHistoryItem(
      tripId: json['tripId'].toString(),
      loadId: json['loadId'].toString(),
      loadTitle: json['loadTitle']?.toString() ?? '',
      companyName: json['companyName']?.toString() ?? '',
      driverName: json['driverName']?.toString() ?? '',
      truckPlate: json['truckPlate']?.toString() ?? '',
      originAddress: json['originAddress']?.toString() ?? '',
      destinationAddress: json['destinationAddress']?.toString() ?? '',
      agreedPrice: (json['agreedPrice'] as num?)?.toDouble() ?? 0.0,
      currency: json['currency']?.toString() ?? 'ARS',
      status: json['status']?.toString() ?? 'COMPLETED',
      completedAt: json['completedAt'] != null
          ? DateTime.tryParse(json['completedAt'].toString())
          : null,
      canRate: json['canRate'] == true,
      myGivenScore: (json['myGivenScore'] as num?)?.toInt(),
      receivedScore: (json['receivedScore'] as num?)?.toInt(),
      receivedComment: json['receivedComment']?.toString(),
    );
  }

  final String tripId;
  final String loadId;
  final String loadTitle;
  final String companyName;
  final String driverName;
  final String truckPlate;
  final String originAddress;
  final String destinationAddress;
  final double agreedPrice;
  final String currency;
  final String status;
  final DateTime? completedAt;
  final bool canRate;
  final int? myGivenScore;
  final int? receivedScore;
  final String? receivedComment;
}

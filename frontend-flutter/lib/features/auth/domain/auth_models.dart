import 'package:truck_see/core/models/logistics_types.dart';

enum UserRole {
  company,
  driver,
  admin;

  static UserRole fromApi(String raw) {
    return switch (raw.toUpperCase()) {
      'COMPANY' => UserRole.company,
      'DRIVER' => UserRole.driver,
      'ADMIN' => UserRole.admin,
      _ => throw FormatException('Rol desconocido: $raw'),
    };
  }

  String toApi() => name.toUpperCase();

  String get displayLabel => switch (this) {
        UserRole.company => 'Empresa',
        UserRole.driver => 'Camionero',
        UserRole.admin => 'Administrador',
      };
}

class CompanyProfile {
  const CompanyProfile({
    required this.id,
    required this.businessName,
    required this.taxId,
    this.billingAddress,
    required this.verified,
    required this.ratingAvg,
    required this.ratingCount,
  });

  factory CompanyProfile.fromJson(Map<String, dynamic> json) {
    return CompanyProfile(
      id: json['id'].toString(),
      businessName: json['businessName']?.toString() ?? '',
      taxId: json['taxId']?.toString() ?? '',
      billingAddress: json['billingAddress']?.toString(),
      verified: json['verified'] == true,
      ratingAvg: (json['ratingAvg'] as num?)?.toDouble() ?? 0.0,
      ratingCount: (json['ratingCount'] as num?)?.toInt() ?? 0,
    );
  }

  final String id;
  final String businessName;
  final String taxId;
  final String? billingAddress;
  final bool verified;
  final double ratingAvg;
  final int ratingCount;
}

class DriverProfile {
  const DriverProfile({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.licenseNumber,
    this.licenseExpiry,
    required this.availabilityStatus,
    this.currentLocation,
    this.lastLocationUpdatedAt,
    required this.ratingAvg,
    required this.ratingCount,
    required this.verified,
  });

  factory DriverProfile.fromJson(Map<String, dynamic> json) {
    return DriverProfile(
      id: json['id'].toString(),
      firstName: json['firstName']?.toString() ?? '',
      lastName: json['lastName']?.toString() ?? '',
      licenseNumber: json['licenseNumber']?.toString() ?? '',
      licenseExpiry: json['licenseExpiry']?.toString(),
      availabilityStatus: json['availabilityStatus']?.toString() ?? 'OFFLINE',
      currentLocation: json['currentLocation'] is Map<String, dynamic>
          ? GeoCoordinates.fromJson(
              json['currentLocation'] as Map<String, dynamic>,
            )
          : null,
      lastLocationUpdatedAt: json['lastLocationUpdatedAt'] != null
          ? DateTime.tryParse(json['lastLocationUpdatedAt'].toString())
          : null,
      ratingAvg: (json['ratingAvg'] as num?)?.toDouble() ?? 0.0,
      ratingCount: (json['ratingCount'] as num?)?.toInt() ?? 0,
      verified: json['verified'] == true,
    );
  }

  final String id;
  final String firstName;
  final String lastName;
  final String licenseNumber;
  final String? licenseExpiry;
  final String availabilityStatus;
  final GeoCoordinates? currentLocation;
  final DateTime? lastLocationUpdatedAt;
  final double ratingAvg;
  final int ratingCount;
  final bool verified;

  String get fullName => '$firstName $lastName'.trim();
}

class AuthUser {
  const AuthUser({
    required this.id,
    required this.email,
    required this.role,
    this.phone,
    this.companyProfile,
    this.driverProfile,
  });

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      id: json['id'].toString(),
      email: json['email']?.toString() ?? '',
      role: UserRole.fromApi(json['role'].toString()),
      phone: json['phone']?.toString(),
      companyProfile: json['companyProfile'] is Map<String, dynamic>
          ? CompanyProfile.fromJson(
              json['companyProfile'] as Map<String, dynamic>,
            )
          : null,
      driverProfile: json['driverProfile'] is Map<String, dynamic>
          ? DriverProfile.fromJson(
              json['driverProfile'] as Map<String, dynamic>,
            )
          : null,
    );
  }

  final String id;
  final String email;
  final UserRole role;
  final String? phone;
  final CompanyProfile? companyProfile;
  final DriverProfile? driverProfile;

  String get displayName {
    if (role == UserRole.company && companyProfile != null) {
      return companyProfile!.businessName;
    }
    if (role == UserRole.driver && driverProfile != null) {
      return driverProfile!.fullName;
    }
    return email;
  }
}

class AuthSession {
  const AuthSession({
    required this.accessToken,
    required this.refreshToken,
    required this.user,
  });

  factory AuthSession.fromJson(Map<String, dynamic> json) {
    return AuthSession(
      accessToken: json['accessToken'].toString(),
      refreshToken: json['refreshToken'].toString(),
      user: AuthUser.fromJson(json['user'] as Map<String, dynamic>),
    );
  }

  final String accessToken;
  final String refreshToken;
  final AuthUser user;
}

class RegisterPayload {
  const RegisterPayload({
    required this.email,
    required this.password,
    required this.role,
    this.phone,
    this.businessName,
    this.taxId,
    this.billingAddress,
    this.firstName,
    this.lastName,
    this.licenseNumber,
  });

  final String email;
  final String password;
  final UserRole role;
  final String? phone;
  final String? businessName;
  final String? taxId;
  final String? billingAddress;
  final String? firstName;
  final String? lastName;
  final String? licenseNumber;

  Map<String, dynamic> toJson() {
    return {
      'email': email.trim(),
      'password': password,
      'role': role.toApi(),
      if (phone != null && phone!.trim().isNotEmpty) 'phone': phone!.trim(),
      if (role == UserRole.company) ...{
        'businessName': businessName?.trim(),
        'taxId': taxId?.trim(),
        if (billingAddress != null && billingAddress!.trim().isNotEmpty)
          'billingAddress': billingAddress!.trim(),
      },
      if (role == UserRole.driver) ...{
        'firstName': firstName?.trim(),
        'lastName': lastName?.trim(),
        'licenseNumber': licenseNumber?.trim(),
      },
    };
  }
}

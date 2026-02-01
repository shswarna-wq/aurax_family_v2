class UserModel {
  final String uid;
  final String nickname;
  final String role; // Parent or Child
  final String specificRole; // Amma, Thaththa, Putha
  final String familyCode;

  // 🔥 Live Status
  final bool isOnline;
  final double latitude;
  final double longitude;
  final int batteryLevel;
  final String activity; // Walking, Sleeping, Car
  final String currentMood; // Happy, Tired, Sick (New Feature)
  final bool isSafe; // "I am Safe" button status

  // ❤️ Gamification & Love
  final int lovePoints; // අගය කිරීම්

  // ⚙️ Tech Specs
  final bool isAnonymous; // Google Link කරලද?
  final DateTime lastUpdate;

  UserModel({
    required this.uid,
    required this.nickname,
    required this.role,
    required this.specificRole,
    required this.familyCode,
    this.isOnline = false,
    this.latitude = 0.0,
    this.longitude = 0.0,
    this.batteryLevel = 100,
    this.activity = 'Rest',
    this.currentMood = 'Normal',
    this.isSafe = true,
    this.lovePoints = 0,
    this.isAnonymous = true,
    required this.lastUpdate,
  });

  // Data යවද්දී (To Firestore)
  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'nickname': nickname,
      'role': role,
      'specificRole': specificRole,
      'familyCode': familyCode,
      'isOnline': isOnline,
      'latitude': latitude,
      'longitude': longitude,
      'batteryLevel': batteryLevel,
      'activity': activity,
      'currentMood': currentMood,
      'isSafe': isSafe,
      'lovePoints': lovePoints,
      'isAnonymous': isAnonymous,
      'lastUpdate': lastUpdate,
    };
  }

  // Data ගද්දී (From Firestore)
  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      uid: map['uid'] ?? '',
      nickname: map['nickname'] ?? '',
      role: map['role'] ?? 'Member',
      specificRole: map['specificRole'] ?? '',
      familyCode: map['familyCode'] ?? '',
      isOnline: map['isOnline'] ?? false,
      latitude: (map['latitude'] ?? 0.0).toDouble(),
      longitude: (map['longitude'] ?? 0.0).toDouble(),
      batteryLevel: map['batteryLevel'] ?? 100,
      activity: map['activity'] ?? 'Rest',
      currentMood: map['currentMood'] ?? 'Normal',
      isSafe: map['isSafe'] ?? true,
      lovePoints: map['lovePoints'] ?? 0,
      isAnonymous: map['isAnonymous'] ?? true,
      lastUpdate: (map['lastUpdate'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}

class LocalUser {
  final String uid;
  final String email;
  final String fullName;
  final String gender;
  final String age;

  const LocalUser({
    required this.uid,
    required this.email,
    required this.fullName,
    required this.gender,
    required this.age,
  });

  Map<String, dynamic> toJson() {
    return {
      'uid': uid,
      'email': email,
      'fullName': fullName,
      'gender': gender,
      'age': age,
    };
  }

  factory LocalUser.fromJson(Map<String, dynamic> json) {
    return LocalUser(
      uid: (json['uid'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      fullName: (json['fullName'] ?? '').toString(),
      gender: (json['gender'] ?? '').toString(),
      age: (json['age'] ?? '').toString(),
    );
  }
}


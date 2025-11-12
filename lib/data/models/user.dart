class User {
  final int id;
  final String username;
  final String email;
  final String? profilePhoto;

  User({
    required this.id,
    required this.username,
    required this.email,
    this.profilePhoto,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'],
      username: json['name'], // Sesuaikan dengan kolom di backend (name atau username)
      email: json['email'],
      profilePhoto: json['profile_photo'],
    );
  }
}
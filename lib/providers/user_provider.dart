import 'package:flutter/material.dart';
import '../data/models/user.dart';

class UserProvider with ChangeNotifier {
  User? _user;

  User? get user => _user;

  void setUser(User user) {
    _user = user;
    notifyListeners();
  }

  void updateUsername(String newUsername) {
    if (_user != null) {
      _user = User(
        id: _user!.id,
        username: newUsername,
        email: _user!.email,
        profilePhoto: _user!.profilePhoto,
      );
      notifyListeners();
    }
  }

  void updateProfilePhoto(String newPhotoUrl) {
    if (_user != null) {
      _user = User(
        id: _user!.id,
        username: _user!.username,
        email: _user!.email,
        profilePhoto: newPhotoUrl,
      );
      notifyListeners();
    }
  }

  void clearUser() {
    _user = null;
    notifyListeners();
  }
}
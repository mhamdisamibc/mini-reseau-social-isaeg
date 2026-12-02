import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/errors.dart';
import '../models/app_user.dart';
import '../models/friend_request.dart';
import '../repositories/friends_repository.dart';

class FriendsProvider extends ChangeNotifier {
  final FriendsRepository _friendsRepository;

  StreamSubscription<List<String>>? _friendsSub;
  StreamSubscription<List<FriendRequest>>? _incomingSub;
  StreamSubscription<List<FriendRequest>>? _outgoingSub;

  String? _activeUserId;
  String _searchQuery = '';
  List<String> _friendIds = const [];
  List<AppUser> _friends = const [];
  List<AppUser> _discoverableUsers = const [];
  List<FriendRequest> _incomingRequests = const [];
  List<FriendRequest> _outgoingRequests = const [];
  bool _isLoading = false;
  String? _errorMessage;

  FriendsProvider({FriendsRepository? friendsRepository})
      : _friendsRepository = friendsRepository ?? FriendsRepository();

  String get searchQuery => _searchQuery;
  List<String> get friendIds => _friendIds;
  List<AppUser> get friends => _friends;
  List<AppUser> get discoverableUsers => _discoverableUsers;
  List<FriendRequest> get incomingRequests => _incomingRequests;
  List<FriendRequest> get outgoingRequests => _outgoingRequests;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  List<AppUser> get filteredDiscoverableUsers {
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) return _discoverableUsers;

    return _discoverableUsers.where((user) {
      final name = user.nom.toLowerCase();
      final email = user.email.toLowerCase();
      final bio = user.bio.toLowerCase();
      return name.contains(query) ||
          email.contains(query) ||
          bio.contains(query);
    }).toList();
  }

  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    notifyListeners();
  }

  void bindUser(String? userId) {
    if (_activeUserId == userId) return;
    _activeUserId = userId;
    _searchQuery = '';

    _friendsSub?.cancel();
    _incomingSub?.cancel();
    _outgoingSub?.cancel();

    if (userId == null || userId.isEmpty) {
      _friendIds = const [];
      _friends = const [];
      _discoverableUsers = const [];
      _incomingRequests = const [];
      _outgoingRequests = const [];
      notifyListeners();
      return;
    }

    _friendsSub = _friendsRepository.watchFriendIds(userId).listen((ids) async {
      _friendIds = ids;
      try {
        _friends = await _friendsRepository.getFriendsProfiles(ids);
      } catch (_) {
        // Keep previous friends list on transient read error
      }
      notifyListeners();
    });

    _incomingSub =
        _friendsRepository.watchIncomingRequests(userId).listen((requests) {
          _incomingRequests = requests;
          notifyListeners();
        });

    _outgoingSub =
        _friendsRepository.watchOutgoingRequests(userId).listen((requests) {
          _outgoingRequests = requests;
          notifyListeners();
        });

    refreshDiscoverableUsers();
  }

  Future<void> refreshDiscoverableUsers() async {
    final uid = _activeUserId;
    if (uid == null || uid.isEmpty) return;

    _isLoading = true;
    notifyListeners();
    try {
      _discoverableUsers = await _friendsRepository.getDiscoverableUsers(uid);
      _errorMessage = null;
    } on AppException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Impossible de charger la liste des membres.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> sendRequest(String targetUserId) async {
    final uid = _activeUserId;
    if (uid == null || uid.isEmpty) return false;

    _isLoading = true;
    notifyListeners();
    try {
      await _friendsRepository.sendFriendRequest(
        demandeurId: uid,
        receveurId: targetUserId,
      );
      _errorMessage = null;
      return true;
    } on AppException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = 'Erreur lors de l\'envoi de la demande.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> acceptRequest(FriendRequest request) async {
    _isLoading = true;
    notifyListeners();
    try {
      await _friendsRepository.acceptFriendRequest(request);
      _errorMessage = null;
      return true;
    } on AppException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = 'Erreur lors de l\'acceptation de la demande.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> declineRequest(String requestId) async {
    _isLoading = true;
    notifyListeners();
    try {
      await _friendsRepository.declineFriendRequest(requestId);
      _errorMessage = null;
      return true;
    } on AppException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = 'Erreur lors du refus de la demande.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _friendsSub?.cancel();
    _incomingSub?.cancel();
    _outgoingSub?.cancel();
    super.dispose();
  }
}
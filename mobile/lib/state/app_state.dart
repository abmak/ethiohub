import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/api.dart';
import '../core/models.dart';

class AppState extends ChangeNotifier {
  static const _tokenKey = 'ethiohub_token';

  UserProfile? me;
  AppCounts counts = const AppCounts();
  bool booting = true;
  bool busy = false;
  String? error;

  List<Post> feed = [];
  List<Post> explore = [];
  List<Post> savedPosts = [];
  List<StoryGroup> stories = [];
  List<EventItem> events = [];
  List<EventItem> featuredEvents = [];
  List<EventItem> myEvents = [];
  List<Community> communities = [];
  List<UserProfile> discover = [];
  List<NotificationItem> notifications = [];
  List<Conversation> conversations = [];
  int unreadNotifications = 0;
  int unreadMessages = 0;

  bool get isLoggedIn => me != null;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_tokenKey);
    if (token != null && token.isNotEmpty) {
      Api.instance.token = token;
      try {
        final data = await Api.instance.get('/auth/me') as Map<String, dynamic>;
        me = UserProfile.fromJson(Map<String, dynamic>.from(data['user'] as Map));
        counts = AppCounts.fromJson(Map<String, dynamic>.from(data['counts'] as Map? ?? {}));
      } catch (_) {
        await prefs.remove(_tokenKey);
        Api.instance.token = null;
      }
    }
    booting = false;
    notifyListeners();
    if (me != null) await loadHome();
  }

  Future<void> login(String identifier, String password) async {
    busy = true;
    error = null;
    notifyListeners();
    try {
      final data = await Api.instance.post('/auth/login',
          body: {'identifier': identifier.trim(), 'password': password}) as Map<String, dynamic>;
      await _applySession(data);
      await loadHome();
    } on ApiException catch (e) {
      error = e.message;
      rethrow;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> register({
    required String fullName,
    required String username,
    required String email,
    required String password,
  }) async {
    busy = true;
    error = null;
    notifyListeners();
    try {
      final data = await Api.instance.post('/auth/register', body: {
        'fullName': fullName.trim(),
        'username': username.trim(),
        'email': email.trim(),
        'password': password,
      }) as Map<String, dynamic>;
      await _applySession(data);
      await loadHome();
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> _applySession(Map<String, dynamic> data) async {
    final token = data['token'] as String;
    Api.instance.token = token;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
    me = UserProfile.fromJson(Map<String, dynamic>.from(data['user'] as Map));
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    Api.instance.token = null;
    me = null;
    feed = [];
    stories = [];
    events = [];
    myEvents = [];
    communities = [];
    discover = [];
    notifications = [];
    conversations = [];
    notifyListeners();
  }

  Future<void> refreshMe() async {
    try {
      final data = await Api.instance.get('/auth/me') as Map<String, dynamic>;
      me = UserProfile.fromJson(Map<String, dynamic>.from(data['user'] as Map));
      counts = AppCounts.fromJson(Map<String, dynamic>.from(data['counts'] as Map? ?? {}));
      notifyListeners();
    } catch (_) {}
  }

  Future<void> loadHome() async {
    await Future.wait([loadFeed(), loadStories(), loadNotifications(), loadConversations()]);
  }

  Future<void> loadFeed() async {
    try {
      final data = await Api.instance.get('/posts/feed') as Map<String, dynamic>;
      feed = (data['posts'] as List).map((e) => Post.fromJson(Map<String, dynamic>.from(e as Map))).toList();
      notifyListeners();
    } catch (e) {
      error = e.toString();
    }
  }

  Future<void> loadStories() async {
    try {
      final data = await Api.instance.get('/stories') as Map<String, dynamic>;
      stories = (data['stories'] as List).map((e) => StoryGroup.fromJson(Map<String, dynamic>.from(e as Map))).toList();
      notifyListeners();
    } catch (_) {}
  }

  Future<void> loadExplore({String? q}) async {
    try {
      final data = await Api.instance.get('/posts/explore', query: q == null ? null : {'q': q}) as Map<String, dynamic>;
      explore = (data['posts'] as List).map((e) => Post.fromJson(Map<String, dynamic>.from(e as Map))).toList();
      notifyListeners();
    } catch (e) {
      error = e.toString();
    }
  }

  Future<void> loadSaved() async {
    final data = await Api.instance.get('/posts/saved') as Map<String, dynamic>;
    savedPosts = (data['posts'] as List).map((e) => Post.fromJson(Map<String, dynamic>.from(e as Map))).toList();
    notifyListeners();
  }

  Future<void> toggleLike(Post post) async {
    final data = await Api.instance.post('/posts/${post.id}/like') as Map<String, dynamic>;
    final liked = data['liked'] as bool? ?? !post.liked;
    _updatePost(post.id, (p) => p.copyWith(liked: liked, likeCount: p.likeCount + (liked ? 1 : -1)));
  }

  Future<void> toggleBookmark(Post post) async {
    final data = await Api.instance.post('/posts/${post.id}/bookmark') as Map<String, dynamic>;
    final mark = data['bookmarked'] as bool? ?? !post.bookmarked;
    _updatePost(post.id, (p) => p.copyWith(bookmarked: mark));
  }

  void _updatePost(String id, Post Function(Post) update) {
    feed = feed.map((p) => p.id == id ? update(p) : p).toList();
    explore = explore.map((p) => p.id == id ? update(p) : p).toList();
    savedPosts = savedPosts.map((p) => p.id == id ? update(p) : p).toList();
    notifyListeners();
  }

  Future<void> createPost({
    required String body,
    List<MediaItem> media = const [],
    String? location,
    String? eventId,
    String visibility = 'public',
  }) async {
    await Api.instance.post('/posts', body: {
      'body': body,
      'media': media.map((m) => m.toJson()).toList(),
      'location': location,
      'eventId': eventId,
      'visibility': visibility,
    });
    await loadFeed();
    await awardRefresh();
  }

  Future<void> createStory(String mediaUrl, {String caption = ''}) async {
    await Api.instance.post('/stories', body: {'mediaUrl': mediaUrl, 'caption': caption});
    await loadStories();
  }

  Future<void> awardRefresh() async {
    await refreshMe();
  }

  Future<List<CommentItem>> loadComments(String postId) async {
    final data = await Api.instance.get('/posts/$postId/comments') as Map<String, dynamic>;
    return (data['comments'] as List).map((e) => CommentItem.fromJson(Map<String, dynamic>.from(e as Map))).toList();
  }

  Future<CommentItem> addComment(String postId, String body) async {
    final data = await Api.instance.post('/posts/$postId/comments', body: {'body': body}) as Map<String, dynamic>;
    _updatePost(postId, (p) => p.copyWith(commentCount: p.commentCount + 1));
    return CommentItem.fromJson(Map<String, dynamic>.from(data['comment'] as Map));
  }

  Future<void> loadEvents({String? kind, String? category, String? q, String? when, String? city}) async {
    final data = await Api.instance.get('/events', query: {
      'limit': '40',
      if (kind != null) 'kind': kind,
      if (category != null) 'category': category,
      if (q != null && q.isNotEmpty) 'q': q,
      if (when != null) 'when': when,
      if (city != null) 'city': city,
    }) as Map<String, dynamic>;
    events = (data['events'] as List).map((e) => EventItem.fromJson(Map<String, dynamic>.from(e as Map))).toList();
    featuredEvents = events.where((e) => e.isFeatured).toList();
    notifyListeners();
  }

  Future<void> loadMyEvents() async {
    final data = await Api.instance.get('/events/my') as Map<String, dynamic>;
    myEvents = (data['events'] as List).map((e) => EventItem.fromJson(Map<String, dynamic>.from(e as Map))).toList();
    notifyListeners();
  }

  Future<Map<String, dynamic>> loadEventDetail(String id) async {
    return await Api.instance.get('/events/$id') as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> registerForEvent(String id, {String status = 'attending', String? ticketTypeId}) async {
    final data = await Api.instance
        .post('/events/$id/register', body: {'status': status, 'ticketTypeId': ticketTypeId}) as Map<String, dynamic>;
    await loadEvents();
    await loadMyEvents();
    return Map<String, dynamic>.from(data['registration'] as Map);
  }

  Future<void> cancelRegistration(String id) async {
    await Api.instance.delete('/events/$id/register');
    await loadMyEvents();
  }

  Future<void> createEvent(Map<String, dynamic> payload) async {
    await Api.instance.post('/events', body: payload);
    await loadEvents(kind: payload['kind'] as String?);
    await loadMyEvents();
  }

  Future<bool> followUser(String userId) async {
    final data = await Api.instance.post('/users/$userId/follow') as Map<String, dynamic>;
    final following = data['following'] as bool? ?? false;
    discover = discover.map((u) {
      if (u.id != userId) return u;
      final next = u.followers + (following ? 1 : -1);
      return u.copyWith(isFollowing: following, followers: next < 0 ? 0 : next);
    }).toList();
    notifyListeners();
    await refreshMe();
    return following;
  }

  Future<void> loadDiscover() async {
    final data = await Api.instance.get('/users/discover') as Map<String, dynamic>;
    discover = (data['users'] as List).map((e) => UserProfile.fromJson(Map<String, dynamic>.from(e as Map))).toList();
    notifyListeners();
  }

  Future<void> sendConnectionRequest(String userId) async {
    await Api.instance.post('/users/connections/$userId');
  }

  Future<List<Map<String, dynamic>>> loadConnectionRequests() async {
    final data = await Api.instance.get('/users/connections/pending') as Map<String, dynamic>;
    return (data['requests'] as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  Future<void> respondToConnection(String requestId, bool accept) async {
    await Api.instance.post('/users/connections/$requestId/${accept ? 'accept' : 'reject'}');
  }

  Future<Map<String, dynamic>> loadProfile(String username) async {
    return await Api.instance.get('/users/$username') as Map<String, dynamic>;
  }

  Future<void> loadCommunities({String? q}) async {
    final data = await Api.instance.get('/communities', query: q == null ? null : {'q': q}) as Map<String, dynamic>;
    communities = (data['communities'] as List).map((e) => Community.fromJson(Map<String, dynamic>.from(e as Map))).toList();
    notifyListeners();
  }

  Future<bool> joinCommunity(String id) async {
    final data = await Api.instance.post('/communities/$id/join') as Map<String, dynamic>;
    final joined = data['joined'] as bool? ?? false;
    await loadCommunities();
    return joined;
  }

  Future<Map<String, dynamic>> loadCommunityDetail(String slug) async {
    return await Api.instance.get('/communities/$slug') as Map<String, dynamic>;
  }

  Future<void> createCommunity(String name, String description) async {
    await Api.instance.post('/communities', body: {'name': name, 'description': description});
    await loadCommunities();
  }

  Future<void> createCommunityPost(String communityId, String body) async {
    await Api.instance.post('/communities/$communityId/posts', body: {'body': body});
  }

  Future<void> loadNotifications() async {
    try {
      final data = await Api.instance.get('/notifications') as Map<String, dynamic>;
      notifications = (data['notifications'] as List)
          .map((e) => NotificationItem.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      unreadNotifications = (data['unreadCount'] as num?)?.toInt() ?? 0;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> markAllNotificationsRead() async {
    await Api.instance.post('/notifications/read-all');
    notifications = notifications.map((n) => NotificationItem(
          id: n.id, type: n.type, body: n.body, isRead: true, createdAt: n.createdAt,
          actorName: n.actorName, actorAvatar: n.actorAvatar, entityType: n.entityType, entityId: n.entityId,
        )).toList();
    unreadNotifications = 0;
    notifyListeners();
  }

  Future<void> loadConversations() async {
    try {
      final data = await Api.instance.get('/messages/conversations') as Map<String, dynamic>;
      conversations = (data['conversations'] as List)
          .map((e) => Conversation.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      unreadMessages = conversations.fold(0, (sum, c) => sum + c.unread);
      notifyListeners();
    } catch (_) {}
  }

  Future<List<Message>> loadMessages(String conversationId) async {
    final data = await Api.instance.get('/messages/conversations/$conversationId/messages') as Map<String, dynamic>;
    return (data['messages'] as List).map((e) => Message.fromJson(Map<String, dynamic>.from(e as Map))).toList();
  }

  Future<Message> sendMessage(String conversationId, String body) async {
    final data = await Api.instance
        .post('/messages/conversations/$conversationId/messages', body: {'body': body}) as Map<String, dynamic>;
    return Message.fromJson(Map<String, dynamic>.from(data['message'] as Map));
  }

  Future<String> startConversation(String userId) async {
    final data = await Api.instance
        .post('/messages/conversations', body: {'participantIds': [userId], 'type': 'direct'}) as Map<String, dynamic>;
    return data['conversationId'] as String;
  }

  Future<List<UserProfile>> searchUsers(String q) async {
    final data = await Api.instance.get('/users/search', query: {'q': q}) as Map<String, dynamic>;
    return (data['users'] as List).map((e) => UserProfile.fromJson(Map<String, dynamic>.from(e as Map))).toList();
  }

  Future<void> updateProfile(Map<String, dynamic> fields) async {
    await Api.instance.patch('/auth/me', body: fields);
    await refreshMe();
  }
}

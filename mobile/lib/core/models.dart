class MediaItem {
  final String url;
  final String type;
  const MediaItem({required this.url, this.type = 'image'});

  factory MediaItem.fromJson(Map<String, dynamic> json) =>
      MediaItem(url: json['url'] as String? ?? '', type: json['type'] as String? ?? 'image');
  Map<String, dynamic> toJson() => {'url': url, 'type': type};
}

class MiniUser {
  final String id;
  final String username;
  final String fullName;
  final String? avatarUrl;
  final bool isVerified;

  const MiniUser({
    required this.id,
    required this.username,
    required this.fullName,
    this.avatarUrl,
    this.isVerified = false,
  });

  factory MiniUser.fromJson(Map<String, dynamic> json) => MiniUser(
        id: json['id'] as String? ?? '',
        username: json['username'] as String? ?? '',
        fullName: json['fullName'] as String? ?? json['full_name'] as String? ?? '',
        avatarUrl: json['avatarUrl'] as String? ?? json['avatar_url'] as String?,
        isVerified: json['isVerified'] as bool? ?? json['is_verified'] as bool? ?? false,
      );
}

class UserProfile {
  final String id;
  final String username;
  final String fullName;
  final String bio;
  final String? avatarUrl;
  final String? coverUrl;
  final String? location;
  final String? profession;
  final List<String> interests;
  final String accountType;
  final bool isVerified;
  final int points;
  final int followers;
  final int following;
  final int postCount;
  final bool isFollowing;
  final bool isPrivate;
  final List<Map<String, dynamic>> badges;

  const UserProfile({
    required this.id,
    required this.username,
    required this.fullName,
    this.bio = '',
    this.avatarUrl,
    this.coverUrl,
    this.location,
    this.profession,
    this.interests = const [],
    this.accountType = 'personal',
    this.isVerified = false,
    this.points = 0,
    this.followers = 0,
    this.following = 0,
    this.postCount = 0,
    this.isFollowing = false,
    this.isPrivate = false,
    this.badges = const [],
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
        id: json['id'] as String? ?? '',
        username: json['username'] as String? ?? '',
        fullName: json['fullName'] as String? ?? '',
        bio: json['bio'] as String? ?? '',
        avatarUrl: json['avatarUrl'] as String?,
        coverUrl: json['coverUrl'] as String?,
        location: json['location'] as String?,
        profession: json['profession'] as String?,
        interests: (json['interests'] as List?)?.map((e) => e.toString()).toList() ?? const [],
        accountType: json['accountType'] as String? ?? 'personal',
        isVerified: json['isVerified'] as bool? ?? false,
        points: (json['points'] as num?)?.toInt() ?? 0,
        followers: (json['followers'] as num?)?.toInt() ?? 0,
        following: (json['following'] as num?)?.toInt() ?? 0,
        postCount: (json['postCount'] as num?)?.toInt() ?? 0,
        isFollowing: json['isFollowing'] as bool? ?? false,
        isPrivate: json['isPrivate'] as bool? ?? false,
        badges: (json['badges'] as List?)?.cast<Map<String, dynamic>>() ?? const [],
      );

  UserProfile copyWith({bool? isFollowing, int? followers}) => UserProfile(
        id: id,
        username: username,
        fullName: fullName,
        bio: bio,
        avatarUrl: avatarUrl,
        coverUrl: coverUrl,
        location: location,
        profession: profession,
        interests: interests,
        accountType: accountType,
        isVerified: isVerified,
        points: points,
        followers: followers ?? this.followers,
        following: following,
        postCount: postCount,
        isFollowing: isFollowing ?? this.isFollowing,
        isPrivate: isPrivate,
        badges: badges,
      );
}

class Post {
  final String id;
  final String body;
  final List<MediaItem> media;
  final String? location;
  final List<String> hashtags;
  final DateTime createdAt;
  final MiniUser author;
  final int likeCount;
  final int commentCount;
  final bool liked;
  final bool bookmarked;
  final String? eventTitle;
  final String? eventId;

  Post({
    required this.id,
    required this.body,
    this.media = const [],
    this.location,
    this.hashtags = const [],
    required this.createdAt,
    required this.author,
    this.likeCount = 0,
    this.commentCount = 0,
    this.liked = false,
    this.bookmarked = false,
    this.eventTitle,
    this.eventId,
  });

  factory Post.fromJson(Map<String, dynamic> json) => Post(
        id: json['id'] as String? ?? '',
        body: json['body'] as String? ?? '',
        media: (json['media'] as List? ?? [])
            .map((e) => MediaItem.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        location: json['location'] as String?,
        hashtags: (json['hashtags'] as List?)?.map((e) => e.toString()).toList() ?? const [],
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '')?.toLocal() ?? DateTime.now(),
        author: MiniUser.fromJson(Map<String, dynamic>.from(json['author'] as Map? ?? {})),
        likeCount: (json['likeCount'] as num?)?.toInt() ?? 0,
        commentCount: (json['commentCount'] as num?)?.toInt() ?? 0,
        liked: json['liked'] as bool? ?? false,
        bookmarked: json['bookmarked'] as bool? ?? false,
        eventTitle: json['eventTitle'] as String?,
        eventId: json['eventId'] as String?,
      );

  Post copyWith({int? likeCount, bool? liked, int? commentCount, bool? bookmarked}) => Post(
        id: id,
        body: body,
        media: media,
        location: location,
        hashtags: hashtags,
        createdAt: createdAt,
        author: author,
        likeCount: likeCount ?? this.likeCount,
        commentCount: commentCount ?? this.commentCount,
        liked: liked ?? this.liked,
        bookmarked: bookmarked ?? this.bookmarked,
        eventTitle: eventTitle,
        eventId: eventId,
      );
}

class CommentItem {
  final String id;
  final String body;
  final DateTime createdAt;
  final MiniUser author;
  const CommentItem({required this.id, required this.body, required this.createdAt, required this.author});

  factory CommentItem.fromJson(Map<String, dynamic> json) => CommentItem(
        id: json['id'] as String? ?? '',
        body: json['body'] as String? ?? '',
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '')?.toLocal() ?? DateTime.now(),
        author: MiniUser.fromJson(Map<String, dynamic>.from(json['author'] as Map? ?? {})),
      );
}

class StoryItem {
  final String id;
  final String mediaUrl;
  final String caption;
  const StoryItem({required this.id, required this.mediaUrl, this.caption = ''});

  factory StoryItem.fromJson(Map<String, dynamic> json) => StoryItem(
        id: json['id'] as String? ?? '',
        mediaUrl: json['mediaUrl'] as String? ?? '',
        caption: json['caption'] as String? ?? '',
      );
}

class StoryGroup {
  final String userId;
  final String username;
  final String? avatarUrl;
  final bool seen;
  final List<StoryItem> stories;
  const StoryGroup({
    required this.userId,
    required this.username,
    this.avatarUrl,
    this.seen = false,
    this.stories = const [],
  });

  factory StoryGroup.fromJson(Map<String, dynamic> json) => StoryGroup(
        userId: json['userId'] as String? ?? '',
        username: json['username'] as String? ?? '',
        avatarUrl: json['avatarUrl'] as String?,
        seen: json['seen'] as bool? ?? false,
        stories: (json['stories'] as List? ?? [])
            .map((e) => StoryItem.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );
}

class EventItem {
  final String id;
  final String kind;
  final String title;
  final String description;
  final String? coverUrl;
  final String category;
  final DateTime startsAt;
  final String? venueName;
  final String? address;
  final String? city;
  final double? lat;
  final double? lng;
  final bool isPaid;
  final double price;
  final String currency;
  final int? capacity;
  final int attendeeCount;
  final int interestedCount;
  final double? rating;
  final int reviewCount;
  final String? myStatus;
  final bool isFeatured;
  final bool requiresApproval;
  final String? ticketCode;
  final MiniUser? organizer;

  const EventItem({
    required this.id,
    required this.title,
    this.kind = 'event',
    this.description = '',
    this.coverUrl,
    this.category = 'social',
    required this.startsAt,
    this.venueName,
    this.address,
    this.city,
    this.lat,
    this.lng,
    this.isPaid = false,
    this.price = 0,
    this.currency = 'ETB',
    this.capacity,
    this.attendeeCount = 0,
    this.interestedCount = 0,
    this.rating,
    this.reviewCount = 0,
    this.myStatus,
    this.isFeatured = false,
    this.requiresApproval = false,
    this.ticketCode,
    this.organizer,
  });

  factory EventItem.fromJson(Map<String, dynamic> json) => EventItem(
        id: json['id'] as String? ?? '',
        title: json['title'] as String? ?? '',
        kind: json['kind'] as String? ?? 'event',
        description: json['description'] as String? ?? '',
        coverUrl: json['coverUrl'] as String?,
        category: json['category'] as String? ?? 'social',
        startsAt: DateTime.tryParse(json['startsAt'] as String? ?? '')?.toLocal() ?? DateTime.now(),
        venueName: json['venueName'] as String?,
        address: json['address'] as String?,
        city: json['city'] as String?,
        lat: (json['lat'] as num?)?.toDouble(),
        lng: (json['lng'] as num?)?.toDouble(),
        isPaid: json['isPaid'] as bool? ?? false,
        price: (json['price'] as num?)?.toDouble() ?? 0,
        currency: json['currency'] as String? ?? 'ETB',
        capacity: (json['capacity'] as num?)?.toInt(),
        attendeeCount: (json['attendeeCount'] as num?)?.toInt() ?? 0,
        interestedCount: (json['interestedCount'] as num?)?.toInt() ?? 0,
        rating: (json['rating'] as num?)?.toDouble(),
        reviewCount: (json['reviewCount'] as num?)?.toInt() ?? 0,
        myStatus: json['myStatus'] as String?,
        isFeatured: json['isFeatured'] as bool? ?? false,
        requiresApproval: json['requiresApproval'] as bool? ?? false,
        ticketCode: json['ticketCode'] as String?,
        organizer: json['organizer'] == null
            ? null
            : MiniUser.fromJson(Map<String, dynamic>.from(json['organizer'] as Map)),
      );
}

class Community {
  final String id;
  final String name;
  final String slug;
  final String description;
  final String? coverUrl;
  final String category;
  final int memberCount;
  final bool isMember;

  const Community({
    required this.id,
    required this.name,
    this.slug = '',
    this.description = '',
    this.coverUrl,
    this.category = 'general',
    this.memberCount = 0,
    this.isMember = false,
  });

  factory Community.fromJson(Map<String, dynamic> json) => Community(
        id: json['id'] as String? ?? '',
        name: json['name'] as String? ?? '',
        slug: json['slug'] as String? ?? '',
        description: json['description'] as String? ?? '',
        coverUrl: json['coverUrl'] as String?,
        category: json['category'] as String? ?? 'general',
        memberCount: (json['memberCount'] as num?)?.toInt() ?? 0,
        isMember: json['isMember'] as bool? ?? false,
      );
}

class Conversation {
  final String id;
  final String type;
  final String? title;
  final int unread;
  final String lastMessage;
  final DateTime? lastAt;
  final List<MiniUser> members;

  const Conversation({
    required this.id,
    this.type = 'direct',
    this.title,
    this.unread = 0,
    this.lastMessage = '',
    this.lastAt,
    this.members = const [],
  });

  factory Conversation.fromJson(Map<String, dynamic> json) {
    final members = (json['members'] as List? ?? [])
        .map((e) => MiniUser.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    final last = json['last_message'] as Map?;
    return Conversation(
      id: json['id'] as String? ?? '',
      type: json['type'] as String? ?? 'direct',
      title: json['title'] as String?,
      unread: (json['unread'] as num?)?.toInt() ?? 0,
      lastMessage: last?['body'] as String? ?? '',
      lastAt: DateTime.tryParse(last?['created_at'] as String? ?? '')?.toLocal(),
      members: members,
    );
  }

  String get displayName {
    if (title != null && title!.trim().isNotEmpty) return title!;
    if (members.isEmpty) return 'Conversation';
    return members.map((m) => '@${m.username}').join(', ');
  }

  MiniUser? get otherMember => members.isEmpty ? null : members.first;
}

class Message {
  final String id;
  final String body;
  final String senderId;
  final DateTime createdAt;
  final List<MediaItem> media;
  final String? senderName;
  final String? senderAvatar;

  const Message({
    required this.id,
    required this.body,
    required this.senderId,
    required this.createdAt,
    this.media = const [],
    this.senderName,
    this.senderAvatar,
  });

  factory Message.fromJson(Map<String, dynamic> json) => Message(
        id: json['id'] as String? ?? '',
        body: json['body'] as String? ?? '',
        senderId: json['sender_id'] as String? ?? '',
        createdAt: DateTime.tryParse(json['created_at'] as String? ?? '')?.toLocal() ?? DateTime.now(),
        media: (json['media'] as List? ?? [])
            .map((e) => MediaItem.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        senderName: json['full_name'] as String?,
        senderAvatar: json['avatar_url'] as String?,
      );
}

class NotificationItem {
  final String id;
  final String type;
  final String body;
  final bool isRead;
  final DateTime createdAt;
  final String? actorName;
  final String? actorAvatar;
  final String? entityType;
  final String? entityId;

  const NotificationItem({
    required this.id,
    required this.type,
    required this.body,
    this.isRead = false,
    required this.createdAt,
    this.actorName,
    this.actorAvatar,
    this.entityType,
    this.entityId,
  });

  factory NotificationItem.fromJson(Map<String, dynamic> json) => NotificationItem(
        id: json['id'] as String? ?? '',
        type: json['type'] as String? ?? 'activity',
        body: json['body'] as String? ?? '',
        isRead: json['is_read'] as bool? ?? false,
        createdAt: DateTime.tryParse(json['created_at'] as String? ?? '')?.toLocal() ?? DateTime.now(),
        actorName: json['actor_name'] as String?,
        actorAvatar: json['actor_avatar'] as String?,
        entityType: json['entity_type'] as String?,
        entityId: json['entity_id'] as String?,
      );
}

class AppCounts {
  final int followers;
  final int following;
  final int posts;
  final int events;
  final int pendingConnections;
  const AppCounts({this.followers = 0, this.following = 0, this.posts = 0, this.events = 0, this.pendingConnections = 0});

  factory AppCounts.fromJson(Map<String, dynamic> json) => AppCounts(
        followers: (json['followers'] as num?)?.toInt() ?? 0,
        following: (json['following'] as num?)?.toInt() ?? 0,
        posts: (json['posts'] as num?)?.toInt() ?? 0,
        events: (json['events'] as num?)?.toInt() ?? 0,
        pendingConnections: (json['pending_connections'] as num?)?.toInt() ?? 0,
      );
}

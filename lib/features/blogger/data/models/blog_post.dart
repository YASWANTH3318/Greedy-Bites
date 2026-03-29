class BlogPost {
  final String? id;
  final String authorId;
  final String title;
  final String content;
  final String type; // 'post' or 'reel'
  final String status; // 'draft' or 'published'
  final String? imageUrl;
  final List<String> mediaUrls; // Multiple photos/videos
  final int views;
  final int likes;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  // Restaurant association
  final String? restaurantId;
  final String? restaurantName;

  // Author info (joined from profiles)
  final String? authorName;
  final String? authorAvatar;

  // Collaboration
  final bool isCollaboration; // Promoted content with restaurant

  BlogPost({
    this.id,
    required this.authorId,
    required this.title,
    required this.content,
    required this.type,
    this.status = 'draft',
    this.imageUrl,
    this.mediaUrls = const [],
    this.views = 0,
    this.likes = 0,
    this.createdAt,
    this.updatedAt,
    this.restaurantId,
    this.restaurantName,
    this.authorName,
    this.authorAvatar,
    this.isCollaboration = false,
  });

  factory BlogPost.fromJson(Map<String, dynamic> json) {
    // Parse media_urls
    List<String> parseMediaUrls(dynamic value) {
      if (value == null) return [];
      if (value is List) return value.map((e) => e.toString()).toList();
      if (value is String) {
        if (value.isEmpty || value == '[]') return [];
        return value
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList();
      }
      return [];
    }

    // Handle joined restaurant data
    String? restName;
    if (json['restaurants'] != null && json['restaurants'] is Map) {
      restName = json['restaurants']['name'] as String?;
    }

    // Handle joined author data
    String? authorName;
    if (json['profiles'] != null && json['profiles'] is Map) {
      authorName = json['profiles']['display_name'] as String?;
    }

    return BlogPost(
      id: json['id'] as String?,
      authorId: json['author_id'] as String,
      title: json['title'] as String,
      content: (json['content'] as String?) ?? '',
      type: (json['type'] as String?) ?? 'post',
      status: (json['status'] as String?) ?? 'draft',
      imageUrl: json['image_url'] as String?,
      mediaUrls: parseMediaUrls(json['media_urls']),
      views: (json['views'] as int?) ?? 0,
      likes: (json['likes'] as int?) ?? 0,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'] as String)
          : null,
      restaurantId: json['restaurant_id'] as String?,
      restaurantName: restName ?? (json['restaurant_name'] as String?),
      authorName: authorName,
      isCollaboration: (json['is_collaboration'] as bool?) ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'author_id': authorId,
      'title': title,
      'content': content,
      'type': type,
      'status': status,
      'image_url': imageUrl,
      if (mediaUrls.isNotEmpty) 'media_urls': mediaUrls.join(','),
      if (restaurantId != null) 'restaurant_id': restaurantId,
      if (restaurantName != null) 'restaurant_name': restaurantName,
      'is_collaboration': isCollaboration,
    };
  }

  bool get isPublished => status == 'published';
  bool get isDraft => status == 'draft';
  bool get isPost => type == 'post';
  bool get isReel => type == 'reel';
  bool get hasRestaurant => restaurantId != null && restaurantId!.isNotEmpty;

  String get displayAuthor =>
      authorName ?? title.split(' ').first;

  BlogPost copyWith({
    String? id,
    String? authorId,
    String? title,
    String? content,
    String? type,
    String? status,
    String? imageUrl,
    List<String>? mediaUrls,
    int? views,
    int? likes,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? restaurantId,
    String? restaurantName,
    String? authorName,
    String? authorAvatar,
    bool? isCollaboration,
  }) {
    return BlogPost(
      id: id ?? this.id,
      authorId: authorId ?? this.authorId,
      title: title ?? this.title,
      content: content ?? this.content,
      type: type ?? this.type,
      status: status ?? this.status,
      imageUrl: imageUrl ?? this.imageUrl,
      mediaUrls: mediaUrls ?? this.mediaUrls,
      views: views ?? this.views,
      likes: likes ?? this.likes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      restaurantId: restaurantId ?? this.restaurantId,
      restaurantName: restaurantName ?? this.restaurantName,
      authorName: authorName ?? this.authorName,
      authorAvatar: authorAvatar ?? this.authorAvatar,
      isCollaboration: isCollaboration ?? this.isCollaboration,
    );
  }
}

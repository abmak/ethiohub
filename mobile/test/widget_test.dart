import 'package:flutter_test/flutter_test.dart';
import 'package:ethiohub_app/core/models.dart';

void main() {
  test('EventItem parses API payload', () {
    final event = EventItem.fromJson({
      'id': 'abc',
      'title': 'Sunset Acoustic Night',
      'kind': 'event',
      'category': 'music',
      'startsAt': '2026-12-20T18:00:00.000Z',
      'isPaid': true,
      'price': 500,
      'attendeeCount': 12,
      'myStatus': 'attending',
      'requiresApproval': false,
    });

    expect(event.title, 'Sunset Acoustic Night');
    expect(event.price, 500);
    expect(event.attendeeCount, 12);
    expect(event.myStatus, 'attending');
  });

  test('Post parses media and counts', () {
    final post = Post.fromJson({
      'id': 'p1',
      'body': 'Hello #addis',
      'media': [
        {'url': 'https://example.com/a.jpg', 'type': 'image'}
      ],
      'hashtags': ['addis'],
      'createdAt': '2026-12-01T10:00:00.000Z',
      'author': {'id': 'u1', 'username': 'selam', 'fullName': 'Selam Girma'},
      'likeCount': 4,
      'commentCount': 2,
      'liked': true,
    });

    expect(post.media.single.url, 'https://example.com/a.jpg');
    expect(post.likeCount, 4);
    expect(post.liked, isTrue);
    expect(post.author.username, 'selam');
  });
}

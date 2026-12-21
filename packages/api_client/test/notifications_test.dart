import 'dart:convert';

import 'package:api_client/api_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

void main() {
  test('student notifications parse pagination and use authenticated mutations',
      () async {
    final paths = <String>[];
    final client = ApiClient(
        baseUri: Uri.parse('http://localhost:8080/api/v1/'),
        httpClient: MockClient((request) async {
          expect(request.headers['Authorization'], 'Bearer student-token');
          paths.add('${request.method} ${request.url.path}');
          if (request.url.path.endsWith('/unread-count')) {
            return _json({'unread_count': 1});
          }
          if (request.method == 'GET') {
            expect(request.url.queryParameters['locale'], 'ar');
            expect(request.url.queryParameters['limit'], '2');
            expect(request.url.queryParameters['offset'], '3');
            return _json({
              'items': [
                {
                  'id': 'n1',
                  'type': 'study_reminder',
                  'title': 'عنوان',
                  'body': 'رسالة',
                  'created_at': '2026-10-30T10:00:00Z',
                  'read_at': null
                },
              ],
              'total': 4,
              'unread_count': 1,
              'limit': 2,
              'offset': 3
            });
          }
          return http.Response('', 204);
        }))
      ..setAccessToken('student-token');
    final page =
        await client.listNotifications(locale: 'ar', limit: 2, offset: 3);
    expect(page.total, 4);
    expect(page.items.single.isUnread, isTrue);
    expect(await client.getUnreadNotificationCount(), 1);
    await client.markNotificationRead('n1');
    await client.markAllNotificationsRead();
    await client.deleteNotification('n1');
    expect(paths, contains('DELETE /api/v1/me/notifications/n1'));
    client.close();
  });

  test('admin group and campaign requests serialize schedule and audience',
      () async {
    final client = ApiClient(
        baseUri: Uri.parse('http://localhost:8080/api/v1/'),
        httpClient: MockClient((request) async {
          expect(request.headers['Authorization'], 'Bearer admin-token');
          if (request.url.path.endsWith('/notification-groups')) {
            final body = jsonDecode(request.body) as Map<String, Object?>;
            expect(body['member_ids'], ['student-1']);
            return _json({
              'id': 'group-1',
              'name': 'Class A',
              'member_ids': ['student-1'],
              'created_at': '2026-10-30T10:00:00Z'
            }, status: 201);
          }
          if (request.url.path.endsWith('/cancel')) {
            return _json(_campaign(cancelledAt: '2026-10-30T09:00:00Z'));
          }
          final body = jsonDecode(request.body) as Map<String, Object?>;
          expect(body['audience'], 'group');
          expect(body['group_id'], 'group-1');
          expect(body['scheduled_at'], '2026-11-01T10:00:00.000Z');
          return _json(_campaign(), status: 201);
        }))
      ..setAccessToken('admin-token');
    final group = await client
        .saveNotificationGroup(name: 'Class A', memberIds: ['student-1']);
    expect(group.memberIds, ['student-1']);
    final campaign = await client.createNotificationCampaign(
        type: 'admin_announcement',
        audience: 'group',
        groupId: group.id,
        titleEn: 'Exam',
        bodyEn: 'Study',
        scheduledAt: DateTime.utc(2026, 11, 1, 10));
    expect(campaign.groupId, group.id);
    expect((await client.cancelNotificationCampaign(campaign.id)).cancelledAt,
        isNotNull);
    client.close();
  });
}

Map<String, Object?> _campaign({String? cancelledAt}) => {
      'id': 'campaign-1',
      'type': 'admin_announcement',
      'audience': 'group',
      'group_id': 'group-1',
      'title_en': 'Exam',
      'title_ar': null,
      'body_en': 'Study',
      'body_ar': null,
      'scheduled_at': '2026-11-01T10:00:00Z',
      'cancelled_at': cancelledAt,
      'created_at': '2026-10-30T08:00:00Z',
    };

http.Response _json(Map<String, Object?> body, {int status = 200}) =>
    http.Response(jsonEncode(body), status,
        headers: {'content-type': 'application/json'});

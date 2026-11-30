import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:homestay_app/dung_chung/api.dart';
import 'package:homestay_app/khach/khung_ung_dung.dart';

void main() {
  testWidgets('Nhân viên vào quản trị và chuyển sang giao diện khách', (tester) async {
    final api = Api(
      client: MockClient((request) async {
        final path = request.url.path;
        final Object payload = path.endsWith('/toi')
            ? {
                'duoc_phep': true,
                'trang': ['ve-sinh'],
              }
            : path.endsWith('/so-don')
            ? {'so_don': 3}
            : path.endsWith('/ve-sinh') || path.endsWith('/phong-trong-hien-tai')
            ? []
            : {};
        return http.Response.bytes(utf8.encode(jsonEncode(payload)), 200);
      }),
    )..token = 'fixture';
    await tester.pumpWidget(
      MaterialApp(
        home: KhungUngDung(api: api, scale: 1, onScale: (_) {}),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Vệ sinh'), findsNWidgets(2));
    expect(find.text('Nhân viên'), findsNothing);
    await tester.tap(find.byTooltip('Giao diện khách'));
    await tester.pumpAndSettle();
    expect(find.text('Phòng trống hiện tại'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    api.close();
  });

  for (final width in [320.0, 390.0, 768.0, 1024.0]) {
    for (final scale in [1.0, 1.5, 2.0]) {
      testWidgets('Không tràn ở màn $width với cỡ chữ $scale', (tester) async {
        tester.view.physicalSize = Size(width, 1000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final api = Api(
          client: MockClient(
            (r) async => http.Response.bytes(
              utf8.encode(
                jsonEncode(
                  r.url.path.endsWith('trang-chu')
                      ? {
                          'hero': {
                            'tieu_de': 'Một kỳ nghỉ trọn vẹn',
                            'noi_dung': 'Không gian riêng dành cho bạn.',
                          },
                        }
                      : {
                          'phong': [
                            {'id': 'p1', 'ten_phong': 'Phòng ban công rộng', 'anh': []},
                          ],
                          'combo': [],
                          'chi_nhanh': [],
                        },
                ),
              ),
              200,
            ),
          ),
        );
        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: KhungUngDung(api: api, scale: 1, onScale: (_) {}),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.drag(find.byType(CustomScrollView), const Offset(0, -700));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Phòng').last);
        await tester.pumpAndSettle();
        expect(find.text('Sắp xếp'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        api.close();
      });
    }
  }
}

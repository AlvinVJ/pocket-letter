import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_letter_admin/letter_admin.dart';

void main() {
  test('nameToUserId strips spaces', () {
    expect(nameToUserId(' testUser '), 'testUser');
    expect(nameToUserId('Ada Lane'), 'AdaLane');
  });
}

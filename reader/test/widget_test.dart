import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_letter_reader/letter_store.dart';

void main() {
  test('nameToUserId strips spaces and punctuation', () {
    expect(nameToUserId('  testUser  '), 'testUser');
    expect(nameToUserId('Ada Lane'), 'AdaLane');
    expect(nameToUserId(''), '');
  });
}

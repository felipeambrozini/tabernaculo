import 'package:tabernaculo/dados/nuvem.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';

class _AuthFalso extends Fake implements FirebaseAuth {
  int popups = 0;
  int redirects = 0;
  AuthProvider? provedorDoPopup;

  @override
  Future<UserCredential> signInWithPopup(AuthProvider provider) async {
    popups++;
    provedorDoPopup = provider;
    return _CredencialFalsa();
  }

  @override
  Future<void> signInWithRedirect(AuthProvider provider) async {
    redirects++;
  }
}

class _CredencialFalsa extends Fake implements UserCredential {}

void main() {
  test('login na web usa popup Google e não retorno full-page', () async {
    final auth = _AuthFalso();

    await entrarNaWeb(auth, ProvedorDeEntrada.google);

    expect(auth.popups, 1);
    expect(auth.redirects, 0);
    expect(auth.provedorDoPopup, isA<GoogleAuthProvider>());
    expect(auth.provedorDoPopup?.providerId, 'google.com');
  });

  test('login na web com Apple usa o mesmo popup', () async {
    final auth = _AuthFalso();

    await entrarNaWeb(auth, ProvedorDeEntrada.apple);

    expect(auth.popups, 1);
    expect(auth.redirects, 0);
    expect(auth.provedorDoPopup, isA<AppleAuthProvider>());
    expect(auth.provedorDoPopup?.providerId, 'apple.com');
  });
}

import 'package:flutter/widgets.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/strings.dart';
import '../models/locomotive.dart';
import '../widgets/common.dart';

/// 앱 밖에 둔 안내 페이지. 영어 앱에서는 영어 페이지를 연다.
enum SitePage {
  /// 개인정보 처리방침.
  privacy,

  /// 문의. 부적절한 광고를 알리는 방법도 여기에 있다.
  support;

  String url(Lang lang) => 'https://archi142857.github.io/steam_atlas/${lang == Lang.en ? 'en/' : ''}$name/';
}

/// 링크를 바깥 앱(브라우저)으로 연다. 주소가 잘못됐거나 열 앱이 없으면 알림으로 알린다.
Future<void> openLink(BuildContext context, String url) async {
  var ok = false;
  try {
    final uri = Uri.tryParse(url);
    if (uri != null) ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    ok = false;
  }
  if (!ok && context.mounted) notify(context, Msg.linkFailed.of(context.phrasesRead.lang));
}

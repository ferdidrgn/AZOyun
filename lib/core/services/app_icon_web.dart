import 'dart:html' as html;

void updateWebIcon(int iconId) {
  final iconPath = '/icons/az-icon-$iconId.png';
  for (final link in html.document.querySelectorAll(
      'link[rel~="icon"], link[rel="apple-touch-icon"]')) {
    link.setAttribute('href', iconPath);
  }
  html.document.querySelector('link[rel="manifest"]')?.setAttribute(
        'href',
        '/manifest-$iconId.json',
      );
}

// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use

import 'dart:convert';
import 'dart:html' as html;

void openPrintPage(String htmlContent) {
  final uri = Uri.dataFromString(
    htmlContent,
    mimeType: 'text/html',
    encoding: utf8,
  );
  html.window.open(uri.toString(), '_blank');
}

void openMail(String subject, String body) {
  html.window.open('mailto:?subject=$subject&body=$body', '_self');
}
